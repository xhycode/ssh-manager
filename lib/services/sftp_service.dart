import 'dart:async';
import 'dart:io';
import 'dart:convert';
import 'package:ssh2/ssh2.dart';
import 'package:path_provider/path_provider.dart';
import '../models/sftp_file.dart';
import '../models/server.dart';

/// SFTP 文件传输服务
class SFTPService {
  SSHConnection? _connection;
  SSHChannel? _sftpChannel;
  StreamSubscription<ChannelEvent>? _subscription;
  String _errorMessage = '';
  bool _isLoading = false;

  final _uploadProgressMap = <String, int>{};
  final _fileSizeMap = <String, int>{};
  final _transferMap = <String, String>{};

  SSHServer? _currentServer;

  /// 连接 SFTP
  Future<bool> connect(SSHServer server, SSHServiceCallback? onConsole) async {
    _currentServer = server;

    try {
      final socketFuture = SSHSocket().rawConnect(
        server.address,
        server.port,
        30000,
      );

      final connection = await SSHConnection(socketFuture);

      final auths = <SSHAuth>[];
      if (server.password != null) {
        auths.add(SSHUserAuthPassword(server.password!));
      } else {
        if (server.privateKey != null && server.passphrase != null) {
          auths.add(SSHUserAuthPublickey(
            keyFile: SSHKey.fromPem(server.privateKey!),
            passphrase: server.passphrase,
          ));
        } else {
          auths.add(SSHUserAuthNone());
        }
      }

      await connection.authenticate(SSHUserAuthKeyboard(server.username),
          username: server.username);

      _connection = connection;

      final sftpChannel = SSHChannelSftp(connection, onConsole);
      sftpChannel.open();

      _subscription = sftpChannel.events
          .listen((event) {
        final data = utf8.decode(event.data ?? []);
        onConsole?.call(data);
      });

      await sftpChannel.eof();

      _sftpChannel = sftpChannel;

      return true;
    } catch (e) {
      _errorMessage = 'SFTP connect error: $e';
      return false;
    }
  }

  /// 断开连接
  Future<void> disconnect() async {
    try {
      await _subscription?.cancel();
      await _sftpChannel?.close();
      await _connection?.disconnect();
      _sftpChannel = null;
      _connection = null;
      _uploadProgressMap.clear();
      _fileSizeMap.clear();
      _transferMap.clear();
    } catch (e) {
      _errorMessage = 'SFTP disconnect error: $e';
    }
  }

  /// 获取 SFTP 服务错误信息
  String get errorMessage => _errorMessage;

  /// 获取上传进度
  Map<String, int> get uploadProgress => Map.unmodifiable(_uploadProgressMap);

  /// 获取文件大小
  Map<String, int> get fileSizeMap => Map.unmodifiable(_fileSizeMap);

  /// 获取下载路径
  String get _basePath {
    return _transferMap.entries.firstWhere(
      (e) => e.value == _uploadProgressMap.entries.first.key,
      orElse: () => MapEntry('', ''),
    ).value;
  }

  /// 列表文件
  Future<String> listDirectory(String directory, SSHServiceCallback? onConsole) async {
    _isLoading = true;
    try {
      if (_sftpChannel == null) {
        throw StateError('SFTP not connected');
      }

      final result = <dynamic>[];

      List<SSHFileEntry> items = [];

      if (directory == '/') {
        items = await _sftpChannel!.list('/');
      } else {
        items = await _sftpChannel!.list(directory);
      }

      for (SSHFileEntry item in items) {
        result.add(SFTPFile(
          name: item.name,
          path: item.filename,
          isDirectory: item.attributes.isDirectory,
          size: item.attributes.size,
          modifiedAt: item.attributes.modifyTime,
          permissions: _formatPermissions(item.attributes.permissions),
          owner: item.attributes.uid?.toString() ?? '',
        ));
      }

      if (directory != '/') {
        result.insert(
            0,
            SFTPFile(
                name: '..',
                path: parentDirectory(directory),
                isDirectory: true,
                modifiedAt: DateTime.now()));
      }

      return result.isEmpty ? 'Directory is empty' : '';
    } catch (e) {
      onError('List directory: $e');
      return 'Error: $e';
    } finally {
      _isLoading = false;
    }
  }

  /// 上传文件
  Future<String> uploadString(String fileName, String content) async {
    _isLoading = true;
    try {
      if (_sftpChannel == null) {
        throw StateError('SFTP not connected');
      }

      final directory = '/';
      final filePath = '$directory$fileName';

      final contentBytes = utf8.encode(content);
      _fileSizeMap.putIfAbsent(filePath, () => contentBytes.length);
      _uploadProgressMap.putIfAbsent(filePath, () => 0);
      _transferMap.putIfAbsent(filePath, '');

      final writeProgress = await _sftpChannel!.upload(
        utf8.encode(content),
        filePath,
        onProgress: (int uploaded, int total) {
          _uploadProgressMap[filePath] = uploaded;
        },
      );

      _uploadProgressMap.remove(filePath);
      _fileSizeMap.remove(filePath);
      _transferMap.remove(filePath);

      return 'Upload successful: $fileName';
    } catch (e) {
      onError('Upload: $e');
      return 'Upload error: $e';
    } finally {
      _isLoading = false;
    }
  }

  /// 下载文件
  Future<void> downloadFile(String remotePath) async {
    _isLoading = true;
    try {
      if (_sftpChannel == null) {
        throw StateError('SFTP not connected');
      }

      final tempDir = await getTemporaryDirectory();
      final remoteDir = remotePath.substring(remotePath.lastIndexOf('/') + 1);
      final localPath = '${tempDir.path}/$remoteDir';

      _transferMap.putIfAbsent(remotePath, () => localPath);

      final writeProgress = await _sftpChannel!.download(
        remotePath,
        localPath,
        onProgress: (int downloaded, int total) async {
          final remoteDir = remotePath
              .substring(remotePath.lastIndexOf('/') + 1);
          localPath = '${tempDir.path}/$remoteDir';
          _uploadProgressMap.putIfAbsent(remoteDir, () => downloaded);
          _fileSizeMap.putIfAbsent(remoteDir, () => total);
        },
      );

      _uploadProgressMap.remove(remotePath);
      _fileSizeMap.remove(remotePath);
      _transferMap.remove(remotePath);

      final file = await File(localPath);
      final content = await file.readAsString();

      _transferMap.remove(remotePath);
      _uploadProgressMap.remove(remotePath);
      _fileSizeMap.remove(remotePath);

      await file.delete();

      debugPrint('Downloaded $remotePath -> $content');

      return;
    } catch (e) {
      onError('Download: $e');
    } finally {
      _isLoading = false;
    }
  }

  /// 重命名文件
  Future<String> renameFile(
      String remotePath, String newRemotePath) async {
    try {
      if (_sftpChannel == null) {
        throw StateError('SFTP not connected');
      }
      final result = await _sftpChannel!.renameFile(remotePath, newRemotePath);
      return 'Rename successful: $remotePath -> $newRemotePath';
    } catch (e) {
      onError('Rename: $e');
      return 'Rename error: $e';
    }
  }

  /// 删除文件
  Future<String> deleteFile(String remotePath) async {
    try {
      if (_sftpChannel == null) {
        throw StateError('SFTP not connected');
      }
      final result = await _sftpChannel!.remove(remotePath);
      return 'Delete successful: $remotePath';
    } catch (e) {
      onError('Delete: $e');
      return 'Delete error: $e';
    }
  }

  /// 创建目录
  Future<String> createDirectory(String directoryName) async {
    try {
      if (_sftpChannel == null) {
        throw StateError('SFTP not connected');
      }
      final path = '/$directoryName';
      final result = await _sftpChannel!.createDirectory(path);
      return 'Create directory successful: $path';
    } catch (e) {
      onError('Create directory: $e');
      return 'Create directory error: $e';
    }
  }

  /// 错误回调
  void onError(String error, {bool print = true, bool exception = false}) {
    _errorMessage = error;
    if (print) {
      debugPrint(_errorMessage);
      if (exception) {
        debugPrint('\n\nStack trace:\n$stackTrace\n');
      }
    }
  }

  @override
  String toString() {
    return 'SFTPService';
  }

  /// 格式化权限符号
  static String _formatPermissions(int permissions) {
    final type = permissions & 0x8000;

    String result = '';

    // File type
    if (type == 0x8000) {
      result = '-';
    } else if (type == 0xA000) {
      result = 'l';
    } else if (type == 0x4000) {
      result = 'd';
    } else {
      result = '?';
    }

    return result + (permissions > 0x8000 ? _octal(permissions) : '');
  }

  String _octal(int n) {
    return (n & 0x7000).toRadixString(8) +
        (n & 0x700).toRadixString(8) +
        (n & 0x70).toRadixString(8) +
        (n & 0x7).toRadixString(8);
  }

  /// 获取父目录
  String parentDirectory(String path) {
    int endIndex = path.substring(1).lastIndexOf('/');
    if (endIndex != -1) {
      return '${path.substring(0, 2)}${path.substring(0, endIndex)}/';
    } else {
      return '/';
    }
  }
}
