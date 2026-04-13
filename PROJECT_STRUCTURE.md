# SSH Manager - 项目结构

## 📦 完整项目文件

```
ssh-manager/
├── 📁 android/                      # Android 原生配置
├── 📁 ios/                          # iOS 适配 (预留)
├── 📁 lib/
│   ├── 📄 main.dart               # [APP] 应用入口 & 路由
│   ├── 📁 models/
│   │   ├── 📄 server.dart         # SSH 服务器配置模型
│   │   └── 📄 sftp_file.dart      # SFTP 文件模型
│   ├── 📁 screens/
│   │   ├── 📄 home_screen.dart    # 主界面 (服务器列表)
│   │   └── 📄 login_screen.dart   # 添加/编辑服务器界面
│   ├── 📁 services/
│   │   ├── 📄 storage_service.dart    # 加密存储服务
│   │   ├── 📄 ssh_service.dart        # SSH 连接服务
│   │   └── 📄 sftp_service.dart       # SFTP 文件传输服务
│   └── 📁 widgets/
│       ├── 📄 ssh_terminal.dart  # SSH 终端 UI 组件
│       └── 📄 sftp_terminal.dart # SFTP 文件管理 UI
│
├── 📁 storage/                      # 本地存储密钥 (自动管理)
├── 📁 test/                         # 单元测试
├── 📄 pubspec.yaml                # 项目依赖配置
├── 📄 README.md                   # 项目说明文档
├── 📄 PROJECT_STRUCTURE.md        # 本文件
├── 📄 .gitignore                  # Git 忽略规则
├── 📄 start.sh                    # 启动 & 构建脚本
└── 📄 analysis.sh                 # 代码分析与格式化脚本
```

## 📑 核心模块详情

### 1️⃣ 应用入口 (`lib/main.dart`)
- 应用初始化
- Theme 配置
- 路由管理
- StorageService 初始化

### 2️⃣ UI 层

#### 主屏幕 (`lib/screens/home_screen.dart`)
- 服务器列表展示
- 搜索功能
- 服务器状态指示
- `TerminalSessionScreen` 页面路由

#### 登录屏幕 (`lib/screens/login_screen.dart`)
- 添加/编辑服务器表单
- 密码显示/隐藏切换
- 分组选择
- 表单验证

### 3️⃣ 服务层

#### SSH 服务 (`lib/services/ssh_service.dart`)
- SSH 连接管理
- 命令发送
- 终端输出处理
- 会话状态管理

#### SFTP 服务 (`lib/services/sftp_service.dart`)
- SFTP 连接管理
- 文件列表获取
- 文件上传/下载
- 文件操作 (删除/重命名/创建)
- 上传进度追踪

#### 存储服务 (`lib/services/storage_service.dart`)
- 服务器配置管理
- 加密存储/解密
- 搜索功能
- 分组管理

### 4️⃣ 模型层

#### 服务器模型 (`lib/models/server.dart`)
```dart
class SSHServer {
  String id
  String name
  String address
  int port
  String username
  String? password
  String? privateKey
  String group
}
```

#### SFTP 文件模型 (`lib/models/sftp_file.dart`)
```dart
class SFTPFile {
  String name
  String path
  bool isDirectory
  int size
  DateTime modifiedAt
  String? permissions
}
```

### 5️⃣ UI 组件

#### SSH 终端 (`lib/widgets/ssh_terminal.dart`)
- 连接状态显示
- 命令输入
- 终端输出滚动
- 历史记录

## 🔧 构建命令

### 分析项目
```bash
./analysis.sh
```

### 构建 Release APK
```bash
./start.sh
```

### 运行测试
```bash
flutter test
```

### 代码格式化
```bash
flutter format lib
```

## 📊 代码统计

| 类型 | 文件数 | 主要功能 |
|------|--------|----------|
| 应用入口 | 1 | 主应用初始化 |
| UI 屏幕 | 2 | 主界面 + 登录界面 |
| 服务层 | 3 | SSH/SFTP/存储 |
| 模型层 | 2 | 服务器 + 文件模型 |
| UI 组件 | 2 | 终端 + SFTP 组件 |

## 🎯 技术栈

| 类别 | 技术 |
|------|------|
| 框架 | Flutter 3.5+ |
| SSH 库 | SSH2 |
| 存储 | SharedPreferences + AES-256 加密 |
| UI | Material Design 3 |
| 语言 | Dart |

## 📱 平台支持

- ✅ Android (API 21+)
- 🔴 iOS (预留，待实现)
- 🔴 Desktop (预留，待实现)

## 🚀 部署流程

1. **开发**
   ```bash
   flutter run
   ```

2. **测试**
   ```bash
   flutter test
   ```

3. **分析**
   ```bash
   ./analysis.sh
   ```

4. **构建**
   ```bash
   ./start.sh
   ```

5. **发布**
   - APK: `build/app/outputs/flutter-apk/app-release.apk`
   - AAB: `build/app/outputs/bundle/release/app-release.aab`

## 📝 注意事项

1. **SSH 依赖**: SSH2 库可能需要额外的 native 库依赖
2. **SFTP 实现**: 使用 `dart_ssh` 的 SFTP 子协议支持
3. **加密实现**: 密码采用 AES-256 加密存储到 SharedPreferences
4. **权限配置**: 需要 AndroidManifest.xml 中添加网络权限

## 📖 下一步计划

- [ ] 添加 SSH 密钥生成向导
- [ ] 实现终端样式定制
- [ ] 添加常用命令书签
- [ ] 支持批量命令执行
- [ ] 实现终端会话保存
- [ ] 添加国际化支持

---

**项目版本**: v1.0.0  
**生成时间**: 2026-04-13 08:31
[Mon 2026-04-13 08:31:40]
