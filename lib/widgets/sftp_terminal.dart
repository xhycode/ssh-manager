import 'package:flutter/material.dart';
import '../models/sftp_file.dart';

class SFTPFileTreeItem extends StatelessWidget {
  final SFTPFile file;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  const SFTPFileTreeItem({
    super.key,
    required this.file,
    required this.onTap,
    required this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListTile(
      leading: Icon(
        file.isDirectory ? Icons.folder : Icons.insert_drive_file,
        color: file.isDirectory ? theme.colorScheme.primary : theme.colorScheme.onSurface,
      ),
      title: Text(
        file.name,
        semanticsLabel: '${file.name}${file.isDirectory ? "文件夹" : "文件"}',
      ),
      subtitle: file.isDirectory
          ? null
          : Text(
              '${file.size > 1000000 ? '${(file.size / 1000000).toStringAsFixed(2)} MB' : '${(file.size / 1024).toStringAsFixed(2)} KB'}',
              style: theme.textTheme.bodySmall,
            ),
      onTap: onTap,
      onLongPress: onLongPress,
    );
  }
}

class SFTPFileList extends StatelessWidget {
  final List<SFTPFile> files;
  final VoidCallback onRefresh;
  final VoidCallback onBack;
  final String currentPath;
  final UploadProgress? uploadProgress;

  const SFTPFileList({
    super.key,
    required this.files,
    required this.onRefresh,
    required this.onBack,
    required this.currentPath,
    this.uploadProgress,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      children: [
        // 导航栏
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceContainerHighest,
            border: Border(
              bottom: BorderSide(color: theme.colorScheme.outline),
            ),
          ),
          child: Row(
            children: [
              IconButton(
                onPressed: onBack,
                icon: const Icon(Icons.arrow_back),
                color: theme.colorScheme.primary,
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  currentPath,
                  style: theme.textTheme.titleSmall,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              IconButton(
                onPressed: onRefresh,
                icon: const Icon(Icons.refresh),
                color: theme.colorScheme.primary,
              ),
            ],
          ),
        ),
        // 文件列表
        Expanded(
          child: files.isEmpty
              ? Center(
                  child: Text(
                    '目录为空',
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                )
              : ListView.builder(
                  itemCount: files.length,
                  itemBuilder: (context, index) {
                    final file = files[index];
                    return SFTPFileTreeItem(
                      file: file,
                      onTap: () {
                        if (file.isDirectory) {
                          onBack;
                        }
                      },
                      onLongPress: () {},
                    );
                  },
                ),
        ),
      ],
    );
  }
}
