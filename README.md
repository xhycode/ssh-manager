# SSH Manager for Android

一个专为安卓手机设计的 Flutter SSH 客户端，支持终端和 SFTP 文件传输。

## 🚀 特性

- **SSH 终端登录**
  - UTF-8 编码支持
  - 安全密码/密钥认证
  - 命令行历史记录
  - 终端输出实时显示

- **SFTP 文件传输**
  - 文件上传/下载
  - 目录浏览
  - 文件创建/删除
  - 文件重命名
  - 大文件分块传输

- **服务器管理**
  - 多服务器配置
  - 分组管理
  - 快速搜索
  - 常用命令书签

## 📋 前置要求

- Flutter SDK 3.5+
- Android SDK 21+
- 已配置的 Flutter 开发环境

## 🏗️ 项目结构

```
ssh-manager/
├── lib/
│   ├── main.dart              # 应用入口
│   ├── models/
│   │   ├── server.dart        # SSH 服务器配置模型
│   │   └── sftp_file.dart     # SFTP 文件模型
│   ├── screens/
│   │   ├── home_screen.dart   # 主界面
│   │   └── login_screen.dart  # 添加服务器界面
│   ├── services/
│   │   ├── storage_service.dart   # 加密存储服务
│   │   ├── ssh_service.dart       # SSH 连接服务
│   │   └── sftp_service.dart      # SFTP 传输服务
│   └── widgets/
│       ├── ssh_terminal.dart  # 终端界面组件
│       └── sftp_terminal.dart # SFTP 文件管理组件
├── android/                   # Android 原生代码
├── ios/                       # iOS 适配代码 (预留)
└── test/                      # 单元测试
```

## 🎯 快速开始

### 1. 安装依赖
```bash
flutter pub get
```

### 2. 运行应用
```bash
flutter run -d <device_id>
```

### 3. 构建 Release APK
```bash
flutter build apk --release
```

## 🔒 安全特性

- **密码加密存储**: 使用 AES-256 加密存储敏感信息
- **本地持久化**: 所有配置通过 SharedPreferences 加密存储
- **SHA-256 密钥生成**: 安全的密钥派生函数

## 🛠️ API 接口

### SSH 服务 (`SSHService`)

```dart
final sshService = SSHService();

// 连接服务器
final success = await sshService.connect(server, (String console) {
  print(console);
});

// 发送命令
await sshService.send('ls -la');

// 断开连接
await sshService.disconnect();

// 生成 SSH 私钥
final key = SSHService.generatePrivateKey();
```

### SFTP 服务 (`SFTPService`)

```dart
final sftpService = SFTPService();

// 连接 SFTP
await sftpService.connect(server, (String console) {
  print(console);
});

// 查看目录
final result = await sftpService.listDirectory('/home', null);

// 上传文件
await sftpService.uploadString('README.md', content);

// 下载文件
await sftpService.downloadFile('/home/file.txt');

// 删除文件
await sftpService.deleteFile('/home/file.txt');

// 创建目录
await sftpService.createDirectory('new_folder');

// 重命名文件
await sftpService.renameFile('/old.txt', '/new.txt');
```

### 存储服务 (`StorageService`)

```dart
final storage = StorageService();

// 初始化
await storage.init();

// 添加服务器
await storage.saveServer(server);

// 删除服务器
await storage.deleteServer(serverId);

// 搜索服务器
final servers = storage.searchServers('关键词');

// 获取服务器列表
final allServers = storage.servers;
```

## 🎨 UI 组件

### SSH 终端 (`SSHTerminalScreen`)

```dart
SSHTerminalScreen(
  server: server,
  onConsole: (String console) {
    // 处理控制台输出
  },
)
```

### SFTP 文件管理器 (`SFTPFileList`)

```dart
SFTPFileList(
  files: files,
  onRefresh: onRefresh,
  onBack: onBack,
  currentPath: currentPath,
)
```

## 📱 屏幕适配

- 支持 Android 原生虚拟键盘
- 分栏布局：左侧导航，右侧终端
- 响应式设计，自动适配不同屏幕尺寸

## 🐛 常见问题

### 连接失败
- 检查网络连接
- 确认服务器地址和端口正确
- 验证用户名和密码

### SFTP 错误
- 确保服务器的 sshd_config 配置允许 SFTP
- 检查权限设置
- 验证密钥路径

### 构建失败
```bash
# 清理构建缓存
flutter clean

# 重新获取依赖
flutter pub get

# 清理 Gradle
rm -rf android/.gradle
rm -rf android/build
```

## 📝 许可证

MIT License - 自由使用和修改

## 🤝 贡献

欢迎提交 Issues 和 Pull Requests！

---

**技术支持**: [GitHub Issues](https://github.com/xhycode/ssh-manager/issues)

[![Dart](https://img.shields.io/badge/Dart-2.12+-blue.svg)](https://dart.dev/)
[![Flutter](https://img.shields.io/badge/Flutter-3.5+-blue.svg)](https://flutter.dev/)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)
