# SSH Manager Android 构建环境
# 使用 x86_64 Flutter SDK 在 ARM64 主机上交叉编译

# 使用 Ubuntu 22.04 作为基础镜像 (多架构支持)
FROM ubuntu:22.04

# 设置环境变量
ENV DEBIAN_FRONTEND=noninteractive

# 安装 Flutter 依赖
RUN apt-get update && apt-get install -y \
    curl \
    git \
    unzip \
    xz-utils \
    zip \
    libglu1-mesa \
    openjdk-17-jdk \
    wget \
    cmake \
    ninja-build \
    pkg-config \
    libgtk-3-dev \
    liblzma-dev \
    && rm -rf /var/lib/apt/lists/*

# 设置 Java 环境变量
ENV JAVA_HOME=/usr/lib/jvm/java-17-openjdk-amd64
ENV PATH="${PATH}:${JAVA_HOME}/bin"

# 克隆 Flutter SDK (稳定版本)
RUN git clone https://github.com/flutter/flutter.git -b stable --depth 1 --single-branch /opt/flutter

# 设置 Flutter 环境变量
ENV PATH="/opt/flutter/bin:${PATH}"

# 设置 Android SDK 环境变量 (使用 Flutter 自动下载)
ENV ANDROID_HOME=/android-sdk
ENV ANDROID_SDK_ROOT=/android-sdk
ENV PATH="${PATH}:/android-sdk/platform-tools"
ENV PATH="${PATH}:/android-sdk/cmdline-tools/latest/bin"

# 初始化 Flutter
RUN flutter doctor -v

# 暴露容器工作目录
WORKDIR /build

# 默认命令：使用 Docker 构建
ENTRYPOINT ["flutter"]
CMD ["--version"]

# 构建阶段 2：安装 Android SDK 和构建 APK
ARG BUILD_APK=true

# 复制项目文件
COPY . /build

# 设置 Android API 级别
ENV ANDROID_API_LEVEL=33
ENV ANDROID_BUILD_TOOLS_VERSION=33.0.1
ENV ANDROID_BUILD_TOOLS_PATH=/android-sdk/build-tools/33.0.1

# 构建 APK 命令
# docker run -v /path/to/project:/build -w /build my-flutter-android flutter build apk --release
CMD flutter build apk --release
