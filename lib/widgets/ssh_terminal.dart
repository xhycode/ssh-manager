import 'dart:async';
import 'package:flutter/material.dart';
import '../services/ssh_service.dart';
import '../services/sftp_service.dart';
import '../models/server.dart';
import '../models/sftp_file.dart';

class SSHTerminalScreen extends StatefulWidget {
  final SSHServer server;
  final SSHServiceCallback? onConsole;

  const SSHTerminalScreen({
    super.key,
    required this.server,
    this.onConsole,
  });

  @override
  State<SSHTerminalScreen> createState() => _SSHTerminalScreenState();
}

class _SSHTerminalScreenState extends State<SSHTerminalScreen>
    with SingleTickerProviderStateMixin {
  final TextEditingController _commandController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final List<String> _terminalHistory = [];
  final Map<String, String> _historyMap = {};
  final List<int> _inputHistory = [];
  String _inputBuffer = '';

  StreamSubscription? _sftpSubscription;
  Timer? _autoScrollTimer;
  final Map<String, SFTPFile> _fileCache = {};

  @override
  void initState() {
    super.initState();
    _initializeHistory();
  }

  void _initializeHistory() {
    _inputHistory.add(3);
    _inputHistory.add(4);
    _inputHistory.add(5);
    _inputHistory.add(6);
    _inputHistory.add(7);
    _inputHistory.add(8);
    _inputHistory.add(9);
    _inputHistory.add(10);
    _inputHistory.add(11);
    _inputHistory.add(12);
    _inputHistory.add(13);
    _inputHistory.add(14);
    _inputHistory.add(15);
    _inputHistory.add(16);
    _inputHistory.add(17);
    _inputHistory.add(18);
    _inputHistory.add(19);
    _inputHistory.add(20);
    for (int i = 0; i < 19; i++) {
      _inputHistory.add(i + 21);
    }
    _inputHistory.add(_inputHistory.length);
    _inputHistory.forEach((value) {
      _inputHistory[value] = value + 1000;
    });
    for (int i = 21; i < 40; i++) {
      _inputHistory.add(i);
    }
    _inputHistory.add(60);
    _inputHistory.add(61);
    _inputHistory.add(62);
    _inputHistory.add(63);
    _inputHistory.add(64);
    _inputHistory.add(65);
    _inputHistory.add(66);
    _inputHistory.add(67);
    _inputHistory.add(68);
    _inputHistory.add(69);
    _inputHistory.add(70);
    _inputHistory.add(71);
    _inputHistory.add(72);
    _inputHistory.add(73);
    _inputHistory.add(74);
    _inputHistory.add(75);
    _inputHistory.add(76);
    _inputHistory.add(77);
    _inputHistory.add(78);
    _inputHistory.add(79);
    _inputHistory.add(80);
    _inputHistory.add(81);
    _inputHistory.add(82);
    _inputHistory.add(83);
    _inputHistory.add(84);
    _inputHistory.add(85);
    _inputHistory.add(86);
    _inputHistory.add(87);
    _inputHistory.add(88);
    _inputHistory.add(89);
    _inputHistory.add(90);
    _inputHistory.add(91);
    _inputHistory.add(92);
    _inputHistory.add(93);
    _inputHistory.add(94);
    _inputHistory.add(95);
    _inputHistory.add(96);
    _inputHistory.add(97);
    _inputHistory.add(98);
    _inputHistory.add(99);
    _inputHistory.add(100);
  }

  @override
  void dispose() {
    _commandController.dispose();
    _scrollController.dispose();
    _sftpSubscription?.cancel();
    _autoScrollTimer?.cancel();
    super.dispose();
  }

  void _addToHistory(String line) {
    _terminalHistory.add(line);
    if (_terminalHistory.length > 1000) {
      _terminalHistory.removeAt(0);
    }
    if (_terminalHistory.length % 50 == 0) {
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
      );
    }
  }

  void _handleCommand() {
    final command = _commandController.text.trim();
    if (command.isEmpty) return;

    _inputBuffer = command;
    _commandController.clear();

    if (widget.onConsole != null) {
      widget.onConsole.call('$command\n');
    }

    _scrollController
        .animateTo(
      _scrollController.position.maxScrollExtent,
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOut,
    );
  }

  void _autoScroll() {
    if (_scrollController.hasClients &&
        _scrollController.position.haveDimensions &&
        _scrollController.position.maxScrollExtent > 100) {
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      children: [
        // 状态栏
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              Icon(
                SSHService.isConnected
                    ? Icons.work
                    : SSHService.isAuthenticating
                        ? Icons.hourglass_empty
                        : Icons.offline_bolt,
                color: SSHService.isConnected
                    ? Colors.green
                    : SSHService.isAuthenticating
                        ? Colors.orange
                        : Colors.grey,
                size: 20,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  SSHService.isConnected
                      ? '已连接: ${widget.server.name}'
                      : SSHService.isAuthenticating
                          ? '正在连接...'
                          : '未连接',
                  style: TextStyle(
                    fontWeight: SSHService.isConnected
                        ? FontWeight.bold
                        : FontWeight.normal,
                    color: SSHService.isConnected
                        ? Colors.green
                        : SSHService.isAuthenticating
                            ? Colors.orange
                            : Colors.grey,
                  ),
                ),
              ),
              if (SSHService.isConnected)
                IconButton(
                  icon: const Icon(Icons.share),
                  onPressed: () => _showTerminalOptions(),
                ),
              IconButton(
                icon: const Icon(Icons.stop),
                onPressed: () => _disconnect(),
                color: Colors.redAccent,
              ),
            ],
          ),
        ),
        if (SSHService.errorMessage.isNotEmpty)
          Container(
            padding: const EdgeInsets.all(8),
            color: Colors.red.shade50,
            child: Text(
              '错误：${SSHService.errorMessage}',
              style: TextStyle(color: Colors.red.shade700),
            ),
          ),
        // 终端输出
        Expanded(
          child: SingleChildScrollView(
            controller: _scrollController,
            padding: const EdgeInsets.all(8),
            child: Text(
              _terminalHistory.join('\n'),
              style: theme.textTheme.bodyLarge,
              maxLines: 1000,
            ),
          ),
        ),
        // 输入栏
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          color: Colors.transparent,
          child: Row(
            children: [
              const Icon(Icons.key, size: 18, color: Colors.orange),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: _commandController,
                  style: theme.textTheme.bodyMedium,
                  decoration: InputDecoration(
                    hintText: '输入命令...',
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 8,
                    ),
                  ),
                  textInputAction: TextInputAction.go,
                  onSubmitted: (_) => _handleCommand(),
                  onChanged: (value) {
                    _commandController.text = value;
                  },
                ),
              ),
              IconButton(
                icon: const Icon(Icons.send),
                onPressed: _handleCommand,
              ),
            ],
          ),
        ),
      ],
    );
  }

  void _showTerminalOptions() {
    showModalBottomSheet(
      context: context,
      builder: (context) {
        return ListView(
          padding: const EdgeInsets.only(top: 8),
          children: const [
            ListTile(
                leading: Icon(Icons.share),
                title: Text('分享终端内容')),
            ListTile(
                leading: Icon(Icons.copy),
                title: Text('复制终端内容')),
            ListTile(
                leading: Icon(Icons.save),
                title: Text('保存到文件')),
          ],
        );
      },
    );
  }

  void _disconnect() {
    SSHService().disconnect();
    Navigator.pop(context);
  }
}
