#!/bin/bash
# 快速构建脚本
# 在 ARM64 主机上通过 Docker 编译 Android APK

set -e

echo "========================================"
echo "  Flutter SSH Manager - Docker 快速构建"
echo "========================================"
echo ""

cd /home/xhy/.openclaw/workspace/ssh-manager

echo "🔧 步骤 1: 清理旧容器"
docker rm -f flutter-ssh-build 2>/dev/null || true

echo ""
echo "🔧 步骤 2: 启用多架构支持"
docker run --rm --privileged multiarch/qemu-user-static --reset -p yes || true

echo ""
echo "🔨 步骤 3: 构建 Flutter 镜像"
docker build -t ssh-manager-flutter:latest .

echo ""
echo "📱 步骤 4: 构建 Android APK"
echo "预计时间：3-5 分钟..."
echo ""

docker run --rm --name flutter-ssh-build \
  -v $(pwd):/build \
  -v $(pwd)/../output:/output \
  -w /build \
  ssh-manager-flutter:latest \
  flutter build apk --release

echo ""
echo "🎉 构建完成!"
echo ""
echo "APK 文件位置："
echo "  - /home/xhy/.openclaw/workspace/ssh-manager/output/"
echo ""

if [ -d /home/xhy/.openclaw/workspace/ssh-manager/build/app/outputs/flutter-apk/ ]; then
  echo "📦 可用文件:"
  ls -lh /home/xhy/.openclaw/workspace/ssh-manager/build/app/outputs/flutter-apk/*.apk
else
  echo "⚠️  APK 可能还在构建目录中"
  ls -lh build/app/outputs/flutter-apk/*.apk 2>/dev/null || echo "检查输出位置"
fi
