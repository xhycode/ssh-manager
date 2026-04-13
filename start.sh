#!/bin/bash
# SSH Manager Flutter 启动脚本

set -e

DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd $DIR

echo "======================================"
echo "  SSH Manager - Flutter Android App"
echo "======================================"
echo ""

# 获取 Flutter SDK 路径
FLUTTER_CMD="${FLUTTER_SDK:-/opt/flutter/bin/flutter}"

if [ ! -x "$FLUTTER_CMD" ]; then
    echo "❌ 未找到 Flutter SDK: $FLUTTER_CMD"
    echo "请设置 FLUTTER_SDK 环境变量或使用系统 Flutter"
    exit 1
fi

echo "📦 获取依赖..."
$FLUTTER_CMD pub get

echo ""
echo "🔧 构建项目..."
$FLUTTER_CMD build apk --release

echo ""
echo "✅ 构建完成!"
echo "APK 位置：build/app/outputs/flutter-apk/app-release.apk"
echo ""
echo "安装到设备:"
echo "  $FLUTTER_CMD install"
echo ""
echo "运行应用:"
echo "  $FLUTTER_CMD run --release"
