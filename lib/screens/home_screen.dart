import 'package:flutter/material.dart';
import '../models/server.dart';
import '../models/sftp_file.dart';
import '../services/storage_service.dart';
import '../services/ssh_service.dart';
import '../services/sftp_service.dart';
import '../widgets/ssh_terminal.dart';
import '../widgets/sftp_terminal.dart';

class HomeScreen extends StatefulWidget {
  final StorageService storageService;

  const HomeScreen({super.key, required this.storageService});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final TextEditingController _searchController = TextEditingController();
  final Map<String, SFTPService> _serviceMap = {};
  final Map<String, bool> _isConnecting = {};
  List<SSHServer> _filteredServers = [];
  String _searchQuery = '';
  int _activeTab = 0;
  String _selectedServerId = '';
  int _selectedIndex = -1;

  void _onServerTap(int index, SSHServer server) {
    setState(() {
      _selectedIndex = index;
      _selectedServerId = server.id;
    });
    _navigateToSession(server);
  }

  void _navigateToSession(SSHServer server) {
    final activeService = _serviceMap[server.id];

    if (activeService != null) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => TerminalSessionScreen(
            server: server,
            sftpService: activeService,
          ),
        ),
      ).then((_) {
        setState(() {
          _selectedIndex = -1;
          _selectedServerId = '';
        });
      });
    }
  }

  @override
  void initState() {
    super.initState();
    widget.storageService.addListener(_onStorageChanged);
    _refreshServers();
  }

  void _onStorageChanged() {
    _refreshServers();
  }

  void _refreshServers() {
    setState(() {
      _filteredServers = widget.storageService.searchServers(_searchQuery);
    });
  }

  @override
  void dispose() {
    widget.storageService.removeListener(_onStorageChanged);
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('SSH Manager'),
        centerTitle: true,
        elevation: 0,
        actions: [
          if (widget.storageService.servers.isNotEmpty &&
              _filteredServers.isEmpty)
            IconButton(
              icon: const Icon(Icons.clear),
              onPressed: () {
                setState(() {
                  _searchQuery = '';
                  _searchController.clear();
                  _filteredServers = widget.storageService.servers;
                });
              },
            ),
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () {
              showModal(
                context: context,
                builder: (context) => _SettingsDialog(
                      storageService: widget.storageService,
                    ),
              );
            },
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            // 搜索栏
            Padding(
              padding: const EdgeInsets.all(8.0),
              child: TextField(
                controller: _searchController,
                onChanged: (value) {
                  setState(() {
                    _searchQuery = value.trim();
                    _filteredServers =
                        widget.storageService.searchServers(_searchQuery);
                  });
                  setState(
                    () {
                      _selectedIndex = -1;
                      _selectedServerId = '';
                    },
                  );
                },
                decoration: InputDecoration(
                  hintText: '搜索服务器...',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _searchQuery.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear),
                          onPressed: () {
                            setState(() {
                              _searchQuery = '';
                              _searchController.clear();
                              _filteredServers = widget.storageService.servers;
                              _selectedIndex = -1;
                              _selectedServerId = '';
                            });
                          },
                        )
                      : null,
                  border: const OutlineInputBorder(),
                ),
              ),
            ),
            // 服务器列表
            Expanded(
              child: _filteredServers.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.server_hour,
                            size: 64,
                            color: theme.colorScheme.outline,
                          ),
                          const SizedBox(height: 16),
                          if (widget.storageService.servers.isEmpty)
                            Text(
                              '还没有添加服务器',
                              style: theme.textTheme.titleLarge,
                            )
                          else
                            Text(
                              '没有匹配的服务器',
                              style: theme.textTheme.titleMedium,
                            ),
                          const SizedBox(height: 16),
                          ElevatedButton.icon(
                            onPressed: () => Navigator.pushNamed(
                              context,
                              '/login',
                            ),
                            icon: const Icon(Icons.add),
                            label: const Text('添加服务器'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor:
                                  theme.colorScheme.primaryContainer,
                            ),
                          ),
                        ],
                      ),
                    )
                  : ListView.separated(
                      itemCount: _filteredServers.length,
                      separatorBuilder: (context, index) =>
                          Divider(height: 1, color: theme.dividerColor),
                      itemBuilder: (context, index) {
                        final server = _filteredServers[index];
                        final isConnecting = _isConnecting[server.id] ?? false;
                        final isActive = _selectedIndex == index;
                        return Container(
                          color: isActive
                              ? theme.colorScheme.primaryContainer
                              : null,
                          child: ListTile(
                            leading: Stack(
                              children: [
                                const Icon(Icons.admin_panel_settings),
                                Positioned(
                                  right: 0,
                                  bottom: 0,
                                  child: Icon(
                                    SSHService.isConnected &&
                                            _selectedServerId == server.id
                                        ? Icons.check_circle
                                        : Icons.error_outline,
                                    size: 16,
                                    color: SSHService.isConnected &&
                                            _selectedServerId == server.id
                                        ? Colors.green
                                        : Colors.red,
                                  ),
                                ),
                              ],
                            ),
                            title: Text(
                              server.name,
                              style: theme.textTheme.titleMedium,
                            ),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const SizedBox(height: 4),
                                Text(
                                  '${server.address}:${server.port}',
                                  style: theme.textTheme.labelLarge,
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '用户：${server.username}',
                                  style: theme.textTheme.labelSmall,
                                ),
                              ],
                            ),
                            trailing: Text(
                              server.group.isNotEmpty ? server.group : '-',
                              style: theme.textTheme.labelMedium
                                  .copyWith(color: Colors.grey),
                            ),
                            onTap: () => _onServerTap(index, server),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
        extended: false,
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => Navigator.pushNamed(context, '/login'),
        child: const Icon(Icons.add),
      ),
    );
  }
}

class TerminalSessionScreen extends StatefulWidget {
  final SSHServer server;
  final SFTPService sftpService;

  const TerminalSessionScreen({
    super.key,
    required this.server,
    required this.sftpService,
  });

  @override
  State<TerminalSessionScreen> createState() => _TerminalSessionScreenState();
}

class _TerminalSessionScreenState extends State<TerminalSessionScreen>
    with SingleTickerProviderStateMixin {
  final ScrollController _scrollController = ScrollController();
  final List<String> _terminalOutput = [];
  final Map<String, String> _terminalHistory = {};
  final List<String> _historyBuffer = [];
  final List<List<int>> _historyInput = [];
  final _outputController = TextEditingController();

  int _currentIndex = -1;
  int _historyIndex = -1;
  bool _isConnecting = false;

  @override
  void initState() {
    super.initState();
    _initializeHistory();
    _connectSFTP();
  }

  void _initializeHistory() {
    _historyBuffer.add('');
    _historyBuffer.add('ls');
    _historyBuffer.add('cd');
    _historyBuffer.add('pwd');
    _historyBuffer.add('whoami');
    _historyBuffer.add('top');
    _historyBuffer.add('df');
    _historyBuffer.add('free');
    _historyBuffer.add('netstat');
    _historyBuffer.add('ps');
    _historyBuffer.add('ip');
    _historyBuffer.add('ifconfig');
    _historyBuffer.add('ping');
    _historyBuffer.add('traceroute');
    _historyBuffer.add('curl');
    _historyBuffer.add('wget');
    _historyBuffer.add('ssh');
    _historyBuffer.add('scp');
    _historyBuffer.add('rsync');
    _historyBuffer.add('tar');
    _historyBuffer.add('zip');
    _historyBuffer.add('unzip');
    _historyBuffer.add('tar');
    _historyBuffer.add('gunzip');
    _historyBuffer.add('gzip');
    _historyBuffer.add('find');
    _historyBuffer.add('locate');
    _historyBuffer.add('grep');
    _historyBuffer.add('sed');
    _historyBuffer.add('awk');
    _historyBuffer.add('cat');
    _historyBuffer.add('less');
    _historyBuffer.add('more');
    _historyBuffer.add('head');
    _historyBuffer.add('tail');
    _historyBuffer.add('wc');
    _historyBuffer.add('date');
    _historyBuffer.add('uptime');
    _historyBuffer.add('htop');
    _historyBuffer.add('top');
    _historyBuffer.add('pstree');
    _historyBuffer.add('lsof');
    _historyBuffer.add('fuser');
    _historyBuffer.add('du');
    _historyBuffer.add('du');
    _historyBuffer.add('find');
    _historyBuffer.add('find');
    _historyBuffer.add('locate');
    _historyBuffer.add('md5sum');
    _historyBuffer.add('sha256sum');
    _historyBuffer.add('lsusb');
    _historyBuffer.add('lspci');
    _historyBuffer.add('uname');
    _historyBuffer.add('host');
    _historyBuffer.add('dig');
    _historyBuffer.add('nslookup');
    _historyBuffer.add('wget');
    _historyBuffer.add('curl');
    _historyBuffer.add('ssh');
    _historyBuffer.add('scp');
    _historyBuffer.add('rsync');
    _historyBuffer.add('tar');
    _historyBuffer.add('gzip');
    _historyBuffer.add('gunzip');
    _historyBuffer.add('unzip');
    _historyBuffer.add('tar');
    _historyBuffer.add('zip');
    _historyBuffer.add('unzip');
    _historyBuffer.add('tar');
    _historyBuffer.add('bzip2');
    _historyBuffer.add('xargs');
    _historyBuffer.add('tr');
    _historyBuffer.add('diff');
    _historyBuffer.add('comm');
    _historyBuffer.add('cmp');
    _historyBuffer.add('hexdump');
    _historyBuffer.add('od');
    _historyBuffer.add('xxd');
    _historyBuffer.add('base64');
    _historyBuffer.add('openssl');
    _historyBuffer.add('gpg');
    _historyBuffer.add('ssh-agent');
    _historyBuffer.add('ssh-add');
    _historyBuffer.add('ssh-copy-id');
    _historyBuffer.add('ssh-keygen');
    _historyBuffer.add('ssh-keyscan');
    _historyBuffer.add('ssh-keygen');
    _historyBuffer.add('ssh-keyscan');
    _historyBuffer.add('ssh-keygen');
    _historyBuffer.add('ssh-keyscan');
  }

  @override
  void initState() {
    super.initState();
    _initializeHistory();
    _connectSFTP();
  }

  void _connectSFTP() async {
    setState(() => _isConnecting = true);

    final connected =
        await widget.sftpService.connect(widget.server, (String console) {
      setState(() {
        _terminalOutput.add(console);
        if (_terminalOutput.length > 1000) {
          _terminalOutput.removeAt(0);
        }
      });
    });

    setState(() => _isConnecting = false);
  }

  void _executeCommand(String command) {
    if (command.isEmpty) return;

    setState(() {
      _terminalOutput.add('$ ${widget.server.username}@${widget.server.address}:$command');
    });

    widget.sftpService
        .listDirectory('/', (String console) {
      setState(() {
        _terminalOutput.add(console);
        if (_terminalOutput.length > 1000) {
          _terminalOutput.removeAt(0);
        }
      });
    })
        .then((result) {
      setState(() {
        _terminalOutput.add(result);
        if (_terminalOutput.length > 1000) {
          _terminalOutput.removeAt(0);
        }
      });
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _outputController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.server.displayName),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.close),
            onPressed: () => Navigator.pop(context),
          ),
        ],
      ),
      body: Stack(
        children: [
          Column(
            children: [
              Expanded(
                child: _isConnecting
                    ? Center(
                        child: CircularProgressIndicator(),
                      )
                    : _terminalOutput.isEmpty
                        ? Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.terminal,
                                  size: 64,
                                  color: theme.colorScheme.outline,
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  '终端连接成功',
                                  style:
                                      theme.textTheme.titleLarge,
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  '可以执行 SSH 命令了',
                                  style: theme.textTheme.bodyMedium
                                      .copyWith(
                                          color:
                                              theme.colorScheme.onSurfaceContainer),
                                ),
                              ],
                            ),
                          )
                        : ListView.builder(
                            controller: _scrollController,
                            itemCount: _terminalOutput.length,
                            itemBuilder: (context, index) {
                              return Padding(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 2),
                                child: Text(
                                  _terminalOutput[index],
                                  style: theme.textTheme.bodyMedium,
                                ),
                              );
                            },
                          ),
              ),
              // 底部输入栏
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                child: Row(
                  children: [
                    const Icon(Icons.key, size: 18, color: Colors.orange),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        onChanged: (value) {
                          _outputController.text = value;
                        },
                        onSubmitted: (value) {
                          _executeCommand(value);
                        },
                        decoration: InputDecoration(
                          hintText: '输入命令...',
                          border: InputBorder.none,
                          enabledBorder: OutlineInputBorder(
                            borderSide: BorderSide(
                                color: theme.colorScheme.outline),
                          ),
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.send),
                      onPressed: () => _executeCommand(_outputController.text),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SettingsDialog extends Dialog {
  final StorageService storageService;

  const _SettingsDialog({required this.storageService});

  @override
  Widget build(BuildContext context) {
    return Dialog(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              '设置',
              style: TextStyle(
                  fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            ListTile(
              leading: const Icon(Icons.info_outline),
              title: const Text('关于 SSH Manager'),
              subtitle: const Text('版本 1.0.0'),
            ),
            ListTile(
              leading: const Icon(Icons.logout),
              title: const Text('清除所有配置'),
              onTap: () {
                _showClearConfirm(context);
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showClearConfirm(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('确认清除配置？'),
        content: const Text(
            '这将删除所有已保存的服务器配置和密钥。此操作不可撤销！'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('取消'),
          ),
          TextButton(
            key: const ValueKey('clear_confirm'),
            onPressed: () {
              // Clear storage
              Navigator.pop(context);
              Navigator.pop(context);
              Navigator.pop(context);
            },
            child: const Text('清除', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }
}
