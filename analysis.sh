#!/bin/bash
# Flutter 代码分析和格式化脚本

set -e

FLUTTER_CMD="${FLUTTER_SDK:-/opt/flutter/bin/flutter}"
DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

cd $DIR

echo "======================================"
echo "  Flutter Code Analysis"
echo "======================================"
echo ""

echo "📦 获取依赖..."
$FLUTTER_CMD pub get

echo ""
echo "📝 运行分析..."
$FLUTTER_CMD analyze --no-fatal-infos --no-fatal-warnings

echo ""
echo "📏 代码格式化检查..."
RESULT=$($FLUTTER_CMD format --set-exit-if-changed lib)
if [ $? -eq 0 ]; then
    echo "✅ 代码格式符合标准"
else
    echo "❌ 格式错误，以下文件需要修复："
    $FLUTTER_CMD format lib
    exit 1
fi

echo ""
echo "🧪 运行测试..."
$FLUTTER_CMD test

echo ""
echo "🎉 全部通过！项目整洁度良好"
