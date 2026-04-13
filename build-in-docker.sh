#!/bin/bash
# Flutter SSH Manager - Docker 构建脚本
# 在 ARM64 主机上使用 Docker 容器编译 Android APK

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
OUTPUT_DIR="${SCRIPT_DIR}/../output"
CONTAINER_NAME="flutter-ssh-build"
IMAGE_NAME="ssh-manager-flutter"

echo "======  Flutter SSH Manager Docker 构建 ======"
echo "项目路径：${SCRIPT_DIR}"
echo "输出目录：${OUTPUT_DIR}"
echo ""

# 创建输出目录
mkdir -p "${OUTPUT_DIR}"

# 清理旧容器
docker rm -f "${CONTAINER_NAME}" 2>/dev/null || true

# 1. 启用 QEMU 多架构支持 (如果未启用)
echo "🔧 检查 QEMU 支持..."
docker run --rm --privileged multiarch/qemu-user-static --reset -p yes || true

# 2. 构建 Flutter 镜像
echo ""
echo "🔨 构建 Flutter 镜像..."
cd "${SCRIPT_DIR}"
docker build -t "${IMAGE_NAME}" -f Dockerfile .

# 3. 构建 APK
echo ""
echo "📱 开始构建 Android APK..."
echo "这一步可能需要 3-5 分钟..."

docker run --rm --name "${CONTAINER_NAME}" \
  -v "${SCRIPT_DIR}:/build" \
  -v "${OUTPUT_DIR}:/output" \
  -w /build \
  "${IMAGE_NAME}" \
  sh -c "flutter pub get && flutter build apk --release"

# 4. 处理构建结果
echo ""
echo "✅ 构建完成！"
echo ""

# 检查是否成功构建
if ls ${OUTPUT_DIR}/ssh-manager/build/*.apk 2>/dev/null; then
  echo "🎉 APK 文件已生成到：${OUTPUT_DIR}/ssh-manager/"
  ls -lh ${OUTPUT_DIR}/ssh-manager/*.apk
else
  echo "⚠️  APK 文件可能还在内部路径"
  echo "检查：/build/app/outputs/flutter-apk/"
fi

echo ""
echo "构建结果:"
tree ${OUTPUT_DIR} 2>/dev/null || ls -R ${OUTPUT_DIR}
