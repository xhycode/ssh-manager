/// SFTP 文件信息
class SFTPFile {
  final String name;
  final String path;
  final bool isDirectory;
  final int size;
  final DateTime modifiedAt;
  final String? permissions;
  final String? owner;

  SFTPFile({
    required this.name,
    required this.path,
    required this.isDirectory,
    this.size = 0,
    DateTime? modifiedAt,
    this.permissions,
    this.owner,
  }) : modifiedAt = modifiedAt ?? DateTime.now();

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'path': path,
      'isDirectory': isDirectory,
      'size': size,
      'modifiedAt': modifiedAt.toIso8601String(),
      'permissions': permissions,
      'owner': owner,
    };
  }

  factory SFTPFile.fromJson(Map<String, dynamic> json) {
    return SFTPFile(
      name: json['name'],
      path: json['path'],
      isDirectory: json['isDirectory'] ?? false,
      size: json['size'] ?? 0,
      modifiedAt: DateTime.parse(json['modifiedAt']),
      permissions: json['permissions'],
      owner: json['owner'],
    );
  }

  /// 文件扩展名
  String get extension {
    if (!isDirectory) {
      return name.substring(name.lastIndexOf('.') + 1).toLowerCase();
    }
    return '';
  }

  /// 图标标识
  String get icon {
    if (isDirectory) {
      return '📁';
    }
    switch (extension) {
      case 'txt':
      case 'md':
      case 'log':
        return '📄';
      case 'png':
      case 'jpg':
      case 'jpeg':
      case 'gif':
      case 'svg':
      case 'webp':
        return '🖼️';
      case 'mp4':
      case 'avi':
      case 'mov':
      case 'mkv':
      case 'webm':
        return '🎥';
      case 'mp3':
      case 'wav':
      case 'flac':
      case 'ogg':
        return '🎵';
      case 'zip':
      case 'tar':
      case 'gz':
      case 'rar':
      case '7z':
        return '📦';
      case 'apk':
        return '📱';
      default:
        return '📝';
    }
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SFTPFile &&
          runtimeType == other.runtimeType &&
          path == other.path;

  @override
  int get hashCode => path.hashCode;
}

/// 文件上传状态
class UploadProgress {
  final String fileId;
  final int bytesUploaded;
  final int totalBytes;
  double get progress => totalBytes > 0 ? bytesUploaded / totalBytes : 0;
  String get progressText => '${(progress * 100).toStringAsFixed(1)}%';

  UploadProgress({
    required this.fileId,
    required this.bytesUploaded,
    required this.totalBytes,
  });
}
