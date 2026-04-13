/// SSH 服务器配置模型
class SSHServer {
  final String id;
  final String name;
  final String address;
  final int port;
  final String username;
  final String? password;
  final String? privateKey;
  final String? passphrase;
  final String group;
  final DateTime createdAt;
  final DateTime lastUsed;

  SSHServer({
    required this.id,
    required this.name,
    required this.address,
    this.port = 22,
    required this.username,
    this.password,
    this.privateKey,
    this.passphrase,
    this.group = '默认',
    DateTime? createdAt,
    DateTime? lastUsed,
  })  : createdAt = createdAt ?? DateTime.now(),
        lastUsed = lastUsed ?? DateTime(2020);

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'address': address,
      'port': port,
      'username': username,
      'password': password,
      'privateKey': privateKey,
      'passphrase': passphrase,
      'group': group,
      'createdAt': createdAt.toIso8601String(),
      'lastUsed': lastUsed.toIso8601String(),
    };
  }

  factory SSHServer.fromJson(Map<String, dynamic> json) {
    return SSHServer(
      id: json['id'],
      name: json['name'],
      address: json['address'],
      port: json['port'] ?? 22,
      username: json['username'],
      password: json['password'],
      privateKey: json['privateKey'],
      passphrase: json['passphrase'],
      group: json['group'] ?? '默认',
      createdAt: DateTime.parse(json['createdAt']),
      lastUsed: DateTime.parse(json['lastUsed']),
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SSHServer &&
          runtimeType == other.runtimeType &&
          id == other.id;

  @override
  int get hashCode => id.hashCode;

  String get displayName => '$name (${address}:${port})';
}
