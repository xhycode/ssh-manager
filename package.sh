#!/bin/bash
# SSH Manager - 项目打包脚本
# 用于将项目导出为发布包

set -e

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
OUTPUT_DIR="${PROJECT_DIR}/../ssh-manager-release"
TIMESTAMP=$(date +%Y%m%d_%H%M%S)
OUTPUT_FILE="${OUTPUT_DIR}/ssh-manager-${TIMESTAMP}.zip"

echo "======================================"
echo "  SSH Manager - 项目打包工具"
echo "======================================"
echo ""
echo "正在打包 SSH Manager 项目..."
echo "项目路径：${PROJECT_DIR}"
echo "输出路径：${OUTPUT_FILE}"
echo ""

# 创建输出目录
mkdir -p "${OUTPUT_DIR}"

# 打包项目
cd "${PROJECT_DIR}"
zip -r "${OUTPUT_FILE}" . \
  -x "*.git/*" \
  -x "*.DS_Store" \
  -x "*/*.gitignore" \
  -x "**/android/**" \
  -x "**/ios/**" \
  -x "**/build/**" \
  -x "**/.dart_tool/**" \
  -x "**/.*" \
  -x ".coverage" \
  -x "*.iml"

# 显示打包结果
echo ""
echo "✅ 打包完成!"
echo ""
echo "输出文件:"
ls -lh "${OUTPUT_FILE}"
echo ""
echo "文件内容:"
unzip -l "${OUTPUT_FILE}" | head -50
echo ""
echo "打包统计:"
unzip -l "${OUTPUT_FILE}" | tail -2
echo ""
echo "可以使用以下命令解压:"
echo "  unzip -o ${OUTPUT_FILE} -d output_dir"
