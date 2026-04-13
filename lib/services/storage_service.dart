import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:encrypt/encrypt.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:crypto/crypto.dart';
import '../models/server.dart';

/// 加密存储管理服务
class StorageService extends ChangeNotifier {
  static const String _serversKey = 'ssh_servers';
  static const String _keyStoreKey = '_key_store';
  
  final _keyController = _RandomKey();
  late EncryptedStorage _crypto;
  List<SSHServer> _servers = [];
  bool _isLoading = true;
  String? _encryptionKey;

  List<SSHServer> get servers => List.unmodifiable(_servers);
  bool get isLoading => _isLoading;
  bool get isInitialized => _encryptionKey != null;

  /// 初始化加密存储
  Future<void> init() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      
      var storedKey = prefs.getString(_keyStoreKey);
      if (storedKey == null) {
        _encryptionKey = _keyController.generateKey();
        storedKey = _encryptKey(_encryptionKey!);
        await prefs.setString(_keyStoreKey, storedKey);
      } else {
        _encryptionKey = decryptKey(storedKey, _keyController);
      }
      
      _crypto = EncryptedStorage(_encryptionKey!);
      await loadServers();
    } catch (e) {
      debugPrint('Storage init error: $e');
      _encryptionKey = null;
    }
    _isLoading = false;
    notifyListeners();
  }

  /// 加载服务器列表
  Future<void> loadServers() async {
    if (_encryptionKey == null) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final storedServers = prefs.getString(_serversKey);
      if (storedServers != null) {
        final List<dynamic> serversJson = json.decode(storedServers);
        _servers = serversJson
            .map((json) => SSHServer.fromJson(json))
            .where((server) => {
              _crypto.decryptJsonField(server.password ?? '')
            })
            .toList();
        notifyListeners();
        debugPrint('Loaded ${_servers.length} servers');
      } else {
        _servers = [];
      }
    } catch (e) {
      debugPrint('Load servers error: $e');
    }
  }

  /// 保存服务器
  Future<void> saveServer(SSHServer server) async {
    if (!_isLoading) {
      final index = _servers.indexWhere((s) => s.id == server.id);
      if (index >= 0) {
        _servers[index] = server;
      } else {
        _servers.add(server);
      }
      await _saveServersToStorage();
    }
  }

  /// 删除服务器
  Future<void> deleteServer(String id) async {
    _servers.removeWhere((s) => s.id == id);
    await _saveServersToStorage();
  }

  /// 更新最后使用时间
  Future<void> updateLastUsed(String id) async {
    final server = _servers.firstWhere((s) => s.id == id);
    final updatedServer = SSHServer(
      id: server.id,
      name: server.name,
      address: server.address,
      port: server.port,
      username: server.username,
      password: server.password,
      privateKey: server.privateKey,
      passphrase: server.passphrase,
      group: server.group,
      createdAt: server.createdAt,
      lastUsed: DateTime.now(),
    );
    _servers[_servers.indexWhere((s) => s.id == id)] = updatedServer;
    await _saveServersToStorage();
  }

  Future<void> _saveServersToStorage() async {
    if (_encryptionKey == null) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final serversData = _servers.map((s) => {
        ...s.toJson(),
        'password': (_encryptionKey != null && s.password != null)
            ? _encryptData(s.password!)
            : s.password,
      }).toList();
      await prefs.setString(_serversKey, json.encode(serversData));
      debugPrint('Saved ${_servers.length} servers');
    } catch (e) {
      debugPrint('Save servers error: $e');
    }
  }

  /// 加密数据
  String _encryptData(String data) {
    if (_encryptionKey == null) throw StateError('Encryption not initialized');
    return _crypto.encryptData(data);
  }

  /// 解密数据
  String? decryptData(String encryptedData) {
    if (_encryptionKey == null) return encryptedData;
    try {
      return _crypto.decryptData(encryptedData);
    } catch (e) {
      debugPrint('Decrypt error: $e');
      return encryptedData;
    }
  }

  /// 搜索服务器
  List<SSHServer> searchServers(String query) {
    final lower = query.toLowerCase();
    return _servers.where((s) =>
        s.name.toLowerCase().contains(lower) ||
        s.address.toLowerCase().contains(lower) ||
        s.username.toLowerCase().contains(lower) ||
        s.group.toLowerCase().contains(lower))
        .toList();
  }

  /// 按分组筛选
  Map<String, List<SSHServer>> getServersByGroup() {
    final groups = <String, List<SSHServer>>{};
    for (var server in _servers) {
      groups.putIfAbsent(server.group, () => []).add(server);
    }
    return groups;
  }
}

/// 随机密钥生成器
class _RandomKey {
  final _keyLength = 32;

  /// 生成加密密钥
  String generateKey() {
    return _randomString(_keyLength);
  }

  /// 生成随机字符串
  String _randomString(int length) {
    const chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789';
    return List.generate(length, (index) => chars[_nextInt(chars.length)]).join();
  }

  int _nextInt(int limit) {
    final bytes = List<int>.generate(8, (_) => _nextIntByte());
    return (bytes[0].toInt() << 24 | bytes[1].toInt() << 16 |
            bytes[2].toInt() << 8 | bytes[3].toInt()) % limit;
  }

  int _nextIntByte() {
    return int.fromBytes([_nextIntByte() % 255], isSigned: true);
  }
}

/// 加密密钥处理
class EncryptedStorage {
  final String _key;
  Encryptor _encryptor;

  EncryptedStorage(this._key) {
    final digest =SHA256.convert(utf8.encode(_key));
    _encryptor = AESKey.fromBytes(digest.bytes).aesCtr();
  }

  String encryptData(String data) {
    final encrypter = Encryptor('aes', 'ctr', key: AESKey.fromBytes(digest));
    return encrypter.encrypt(data).base64
  }
}
