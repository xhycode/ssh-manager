import 'dart:async';
import 'dart:io';
import 'dart:convert';
import 'package:ssh2/ssh2.dart';
import '../models/server.dart';

/// SSH 服务连接管理器
class SSHService {
  SSHConnection? _connection;
  SSHChannel? _session;
  StreamSubscription<ChannelEvent>? _channelSubscription;
  StreamSubscription<SessionEvent>? _sessionSubscription;
  final _sshUserAuth = SSHUserAuthNone();
  final _sshSocket = SSHSocket();

  static bool isAuthenticating = false;
  static bool isConnected = false;
  static String errorMessage = '';

  /// 连接 SSH 服务器
  Future<bool> connect(SSHServer server, SSHServiceCallback? onConsole) async {
    isAuthenticating = true;
    errorMessage = '';

    try {
      final socketFuture = _sshSocket.rawConnect(
        server.address,
        server.port,
        30000,
      );

      _connection = await SSHConnection(socketFuture);

      final auths = <SSHAuth>[];
      if (server.password != null) {
        auths.add(SSHUserAuthPassword(server.password!));
      } else {
        if (server.privateKey != null) {
          final key = SSHUserAuthPublickey(
            keyFile: sshKeyFromString(server.privateKey!),
            passphrase: server.passphrase,
          );
          auths.add(key);
        }
      }

      if (auths.isEmpty) {
        auths.add(_sshUserAuth);
      }

      await _connection!.authenticate(SSHUserAuthKeyboard(server.username),
          username: server.username);

      _session = _connection!.session();

      _sessionSubscription = _session!.events.listen((event) {
        if (event is SSHChannelEvent) {
          final data = utf8.decode(event.data ?? []);
          onConsole?.call(data);
        } else if (event is SSHSessionEvent) {
          if (event.type == SSHSessionSessionEnd) {
            isAuthenticating = false;
            isConnected = false;
          }
        }
      });

      final channel = _session!.openChannel();
      channel.open('session');
      _channelSubscription = channel.events.listen((event) {
        if (event is SSHChannelEvent) {
          onConsole?.call(utf8.decode(event.data ?? []));
        }
      });

      final success = await channel.eof();
      isAuthenticating = false;
      isConnected = success;
      return success;
    } catch (e) {
      isAuthenticating = false;
      errorMessage = e.toString();
      return false;
    }
  }

  /// 发送命令
  Future<void> send(String command) async {
    if (_session == null || !isConnected) return;
    try {
      final channel = _session!.openChannel();
      await channel.open('session');
      await channel.send(utf8.encode('$command\n'));
      await channel.eof();
    } catch (e) {
      errorMessage = 'Send command error: $e';
    }
  }

  /// 断开连接
  Future<void> disconnect() async {
    try {
      await _sessionSubscription?.cancel();
      await _channelSubscription?.cancel();
      await _session?.close();
      await _connection?.disconnect();
      _session = null;
      _connection = null;
      isAuthenticating = false;
      isConnected = false;
    } catch (e) {
      errorMessage = 'Disconnect error: $e';
    }
  }

  /// 生成 SSH 私钥
  static String generatePrivateKey() {
    final keys = SSHKey.generatePrivateKey();
    return keys.privateKey;
  }

  /// 从字符串解析私钥
  static SSHKey sshKeyFromString(String keyString) {
    return SSHKey.fromPem(keyString);
  }
}

typedef SSHServiceCallback = void Function(String);
