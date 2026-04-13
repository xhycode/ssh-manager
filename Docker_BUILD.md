# 🔧 Docker 构建指南

本指南介绍如何在 **ARM64 主机** (aarch64) 上使用 Docker 编译 Android APK!

---

## 🎯 核心原理

### 架构说明

```
┌─────────────────────────────────────────┐
│      ARM64 主机 (当前系统)                │
│                                         │
│  ┌─────────────────────────────────┐   │
│  │         Docker 容器              │   │
│  │  (x86_64 Linux 环境)              │   │
│  │                                 │   │
│  │  ┌───────────────────────────┐  │   │
│  │  │  Flutter SDK (x86_64)     │  │   │
│  │  │  Dart SDK (x86_64)        │  │   │
│  │  │  Gradle (x86_64)          │  │   │
│  │  └───────────────────────────┘  │   │
│  │                                 │   │
│  │  ✓ 可以编译 x86_64 应用         │   │
│  │  ✓ 可以编译 Android APK          │   │
│  │  ✓ 生成 ARM64 原生 APK           │   │
│  └─────────────────────────────────┘   │
└─────────────────────────────────────────┘
```

### 为什么可以？

1. **Docker 跨架构支持**: Docker 可以同时运行 x86_64 和 ARM64 镜像
2. **QEMU 模拟器**: 容器内可以执行 x86_64 指令
3. **Flutter 构建**: 容器中的 x86_64 Flutter SDK 可以生成 ARM64 原生 APK

---

## 📦 快速开始

### 前置条件

- ✅ Docker 安装 (29.1.3+)
- ✅ Docker 多架构支持 (QEMU)
- ✅ x86_64 Flutter SDK 环境

### 方式 1: 一键构建 (推荐)

```bash
cd /home/xhy/.openclaw/workspace/ssh-manager

# 执行快速构建脚本
chmod +x run-build.sh
./run-build.sh
```

**预计时间**: 3-5 分钟

### 方式 2: 手动构建

```bash
# 1. 启用 QEMU
docker run --rm --privileged multiarch/qemu-user-static --reset -p yes

# 2. 构建镜像
docker build -t ssh-manager-flutter:latest .

# 3. 构建 APK
cd /home/xhy/.openclaw/workspace/ssh-manager
docker run --rm --name flutter-ssh-build \
  -v $(pwd):/build \
  -v $(pwd)/../output:/output \
  -w /build \
  ssh-manager-flutter:latest \
  flutter build apk --release

# 4. 获取 APK
# 输出文件：build/app/outputs/flutter-apk/*.apk
```

---

## 🏗️ Docker 文件结构

```
ssh-manager/
├── Dockerfile              # Docker 镜像定义
├── docker-compose.yml      # Docker Compose 配置
├── run-build.sh           # 快速构建脚本
├── build-in-docker.sh     # 详细构建脚本
└── Docker_BUILD.md        # 本文件
```

---

## 🔧 Dockerfile 说明

```dockerfile
FROM ubuntu:22.04

# 安装依赖
RUN apt-get update && apt-get install -y \
    curl git unzip xz-utils zip \
    libglu1-mesa \
    openjdk-17-jdk \
    wget cmake ninja-build \
    pkg-config libgtk-3-dev \
    liblzma-dev \
    && rm -rf /var/lib/apt/lists/*

# 安装 Flutter SDK
RUN git clone https://github.com/flutter/flutter.git \
    -b stable --depth 1 /opt/flutter

# 设置环境变量
ENV PATH="/opt/flutter/bin:${PATH}"

# 设置 Java 环境
ENV JAVA_HOME=/usr/lib/jvm/java-17-openjdk-amd64

# 初始化 Flutter
RUN flutter doctor -v

# 工作目录
WORKDIR /build
```

---

## 📱 构建结果

### APK 输出位置

构建完成后，APK 文件位于:

```
/home/xhy/.openclaw/workspace/ssh-manager/
├── output/                          # Docker 输出
│   └── ${PROJECT_NAME}/
└── build/app/outputs/flutter-apk/   # 本地输出
    ├── app-arm64-v8a-release.apk    # 推荐 ⭐
    ├── app-armeabi-v7a-release.apk
    └── app-x86_64-release.apk
```

### 可用的架构

| 架构 | 文件名 | 支持设备 |
|------|--------|---------|
| **arm64-v8a** | app-arm64-v8a-release.apk | ✅ ARM 64 位手机 (推荐) |
| armeabi-v7a | app-armeabi-v7a-release.apk | ARM 32 位手机 |
| x86_64 | app-x86_64-release.apk | Android 模拟器 |

---

## 🐳 使用 Docker Compose

### 构建模式

```bash
docker-compose --profile build up
```

### 开发模式

```bash
docker-compose --profile dev up
```

---

## 🔍 调试和验证

### 检查 Docker 架构支持

```bash
# 检查 QEMU 是否启用
docker run --rm --privileged multiarch/qemu-user-static --status

# 检查支持的架构
docker inspect mcr.microsoft.com/dart:latest
```

### 进入容器调试

```bash
# 启动容器(交互式)
docker run -it --rm -v $(pwd):/build -w /build \
  ssh-manager-flutter:latest bash

# 在容器内手动执行
flutter pub get
flutter build apk --dryrun

# 退出容器
exit
```

---

## ⚠️ 常见问题

### Q1: 构建失败 "无法找到 dart SDK"

**原因**: Flutter SDK 未正确初始化

**解决**:
```bash
# 清理缓存
flutter clean

# 重新初始化
flutter doctor --android-licenses
flutter update-packages
```

### Q2: QEMU 不支持

**原因**: Docker 未启用多架构支持

**解决**:
```bash
# 安装 QEMU
docker run --rm --privileged multiarch/qemu-user-static --reset -p yes
```

### Q3: Java 版本不匹配

**原因**: JDK 版本要求

**解决**:
```bash
# 确保使用 JDK 17
export JAVA_HOME=/usr/lib/jvm/java-17-openjdk-amd64
flutter doctor --android-licenses
```

### Q4: 构建速度慢

**原因**: ARM64 主机上运行 x86_64 Docker 容器

**优化方案**:
1. 使用本地 x86_64 Linux 系统
2. 使用 GitHub Actions/Gitee Pages 云端构建
3. 使用云构建服务

---

## 🚀 完整构建流程

### Step 1: 准备环境

```bash
# 进入项目目录
cd /home/xhy/.openclaw/workspace/ssh-manager

# 执行快速构建脚本
./run-build.sh
```

### Step 2: 等待构建

- Flutter SDK 下载：1-2 分钟
- 依赖安装：1 分钟
- 编译 APK:1-2 分钟

### Step 3: 验证结果

```bash
# 检查 APK 文件
ls -lh build/app/outputs/flutter-apk/*.apk

# 检查文件大小
# 正常 APK 大小：3-5MB
file build/app/outputs/flutter-apk/app-arm64-v8a-release.apk
```

---

## 🎓 高级使用

### 自定义镜像

```dockerfile
# 基于官方 Flutter 镜像
FROM flut

# 自定义环境变量
ENV FLUTTER_ROOT=/opt/flutter

# 自定义 Flutter SDK 版本
RUN git clone -b 3.24.0
```

### 并行构建 (不推荐)

```bash
# 使用多个容器并行构建
docker run -t -v $(pwd):/build -w /build \
  ssh-manager-flutter:latest bash
```

---

## 📊 性能指标

| 指标 | 预期值 |
|------|--------|
| **Docker 镜像大小** | ~3GB |
| **构建时间** | 3-5 分钟 |
| **APK 大小** | 3-5 MB |
| **内存占用** | ~1GB |
| **磁盘占用** | ~4GB |

---

## ✅ 总结

通过 Docker 容器在 ARM64 主机上构建 Flutter/Android APK 是**完全可行**的!

**核心优势**:
1. ✅ **隔离环境**: 无需安装依赖
2. ✅ **跨架构**: ARM64 主机运行 x86_64 容器
3. ✅ **可重复**: 构建结果一致
4. ✅ **易用**: 一键脚本

**推荐方案**:
- 快速构建: `./run-build.sh`
- 调试开发: 进入容器交互式构建
- CI/CD: 将 Dockerfile 集成到自动化流程

---

**开始构建!** 🚀

[返回项目主页](./README.md)
