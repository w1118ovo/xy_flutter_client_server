import 'package:flutter/material.dart';
import 'client.dart';
import 'server.dart';
import 'XyDrawer.dart';
import 'SPUtil.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SPUtil.init(); // 初始化 SharedPreferences
  runApp(const TcpCommApp());
}

class TcpCommApp extends StatelessWidget {
  const TcpCommApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'TCP 通信工具',
      theme: ThemeData(
        primarySwatch: Colors.blue,
        visualDensity: VisualDensity.adaptivePlatformDensity,
      ),
      home: const TcpCommHome(),
    );
  }
}

class TcpCommHome extends StatefulWidget {
  const TcpCommHome({super.key});

  @override
  State<TcpCommHome> createState() => _TcpCommHomeState();
}

class _TcpCommHomeState extends State<TcpCommHome> {
  int _currentIndex = 0;

  final List<Widget> _pages = [
    const EmptyPage(),
    ClientPage(client: Client()),
    ServerPage(server: Server()),
  ];

  final GlobalKey<ScaffoldState> _scaffoldStateKey = GlobalKey();
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: _scaffoldStateKey,
      appBar: AppBar(
        title: const Text('TCP 通信程序'),
        leading: IconButton(
          icon: Icon(Icons.menu),
          onPressed: () => _scaffoldStateKey.currentState?.openDrawer(),
        ),
        elevation: 2.0,
        shadowColor: const Color.fromARGB(255, 98, 201, 46),
        backgroundColor: const Color.fromARGB(255, 240, 128, 176),
        actions: [
          IconButton(
            icon: Icon(Icons.qr_code_scanner),
            tooltip: "扫一扫",
            onPressed: () {
              // print("you clicked settings");
            },
          ),
        ],
      ),
      body: _pages[_currentIndex],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) => setState(() => _currentIndex = index),
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: '首页'),
          BottomNavigationBarItem(icon: Icon(Icons.phone), label: '客户端'),
          BottomNavigationBarItem(icon: Icon(Icons.cloud), label: '服务端'),
        ],
      ),
      drawer: XyDrawer(),
    );
  }
}

class EmptyPage extends StatelessWidget {
  const EmptyPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Text(
        '这里是空的页面',
        style: TextStyle(
          fontSize: 20,
          color: Color.fromARGB(255, 187, 138, 138),
        ),
      ),
    );
  }
}

class ClientPage extends StatefulWidget {
  final Client client;

  const ClientPage({super.key, required this.client});

  @override
  ClientPageState createState() => ClientPageState();
}

class ClientPageState extends State<ClientPage> {
  final _ipController = TextEditingController(text: '10.196.75.186');
  final _portController = TextEditingController(text: '8080');
  final _messageController = TextEditingController();
  bool _isLoading = false; // 新增：加载状态

  @override
  void initState() {
    super.initState();
    widget.client.onDataChanged = () {
      if (mounted) setState(() {});
    };
  }

  // 异步连接：带loading状态
  Future<void> _connect() async {
    if (_isLoading) return; // 防止重复点击
    setState(() => _isLoading = true);

    try {
      await widget.client.connect(_ipController.text, _portController.text);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // 异步断开：带loading状态
  Future<void> _disconnect() async {
    if (_isLoading) return;
    setState(() => _isLoading = true);

    try {
      await widget.client.disconnect();
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _sendMessage() {
    if (_messageController.text.isEmpty) return;
    widget.client.sendMessage(_messageController.text);
    _messageController.clear();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Row(
            children: [
              // 服务端IP输入框（占比略大，避免端口输入框过宽）
              Expanded(
                flex: 3, // 权重3，比端口输入框宽
                child: TextField(
                  controller: _ipController,
                  decoration: const InputDecoration(labelText: '服务端IP'),
                  enabled: !widget.client.isConnected && !_isLoading,
                ),
              ),
              const SizedBox(width: 10), // 输入框之间的间距
              // 端口输入框（占比略小）
              Expanded(
                flex: 1, // 权重1，比IP输入框窄
                child: TextField(
                  controller: _portController,
                  decoration: const InputDecoration(labelText: '端口'),
                  keyboardType: TextInputType.number,
                  enabled: !widget.client.isConnected && !_isLoading,
                ),
              ),
              const SizedBox(width: 20), // 输入框与按钮的间距
              // 连接/断开按钮（不使用Expanded，保持自身大小）
              ElevatedButton(
                onPressed: _isLoading
                    ? null
                    : (widget.client.isConnected ? _disconnect : _connect),
                // 限制按钮最小宽度，避免文字过短导致按钮过窄
                // style: ElevatedButton.styleFrom(
                //   minimumSize: const Size(100, 50), // 固定按钮大小，与输入框高度对齐
                // ),
                child: _isLoading
                    ? const CircularProgressIndicator(
                        color: Color.fromARGB(255, 218, 177, 177),
                        strokeWidth: 2,
                      )
                    : Text(widget.client.isConnected ? '断开连接' : '连接服务端'),
              ),
            ],
          ),
          const SizedBox(height: 10),
          const Text('通信记录:', style: TextStyle(fontWeight: FontWeight.bold)),
          Expanded(
            child: ListView.builder(
              itemCount: widget.client.getMessages().length,
              itemBuilder: (_, i) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Text(widget.client.getMessages()[i]),
              ),
            ),
          ),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _messageController,
                  decoration: const InputDecoration(labelText: '输入消息'),
                  enabled: widget.client.isConnected && !_isLoading,
                  onSubmitted: (value) => _sendMessage(),
                ),
              ),
              const SizedBox(width: 10),
              IconButton(
                icon: const Icon(Icons.send_rounded),
                onPressed: (widget.client.isConnected && !_isLoading)
                    ? _sendMessage
                    : null,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class ServerPage extends StatefulWidget {
  final Server server;

  const ServerPage({super.key, required this.server});

  @override
  ServerPageState createState() => ServerPageState();
}

class ServerPageState extends State<ServerPage> {
  final _portController = TextEditingController(text: '8080');
  final _messageController = TextEditingController();
  bool _isLoading = false; // 新增：加载状态

  @override
  void initState() {
    super.initState();
    widget.server.onDataChanged = () {
      if (mounted) setState(() {});
    };
  }

  // 异步启动服务：带loading状态
  Future<void> _startServer() async {
    if (_isLoading) return;
    setState(() => _isLoading = true);

    try {
      await widget.server.startServer(_portController.text);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // 异步停止服务：带loading状态
  Future<void> _stopServer() async {
    if (_isLoading) return;
    setState(() => _isLoading = true);

    try {
      await widget.server.stopServer();
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _sendMessage() {
    if (_messageController.text.isEmpty) return;
    widget.server.sendMessage(_messageController.text);
    _messageController.clear();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _portController,
                  decoration: const InputDecoration(labelText: '监听端口'),
                  keyboardType: TextInputType.number,
                  enabled: !widget.server.isRunning && !_isLoading,
                ),
              ),
              const SizedBox(width: 10),
              ElevatedButton(
                onPressed: _isLoading
                    ? null
                    : (widget.server.isRunning ? _stopServer : _startServer),
                child: _isLoading
                    ? const CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2,
                      ) // 加载指示器
                    : Text(widget.server.isRunning ? '停止服务' : '启动服务'),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Text(
              widget.server.isRunning ? '⌛ 服务端已启动' : '⏸️ 服务未运行',
              style: TextStyle(
                color: widget.server.isRunning ? Colors.green : Colors.grey,
              ),
            ),
          ),
          const SizedBox(height: 10),
          const Text('通信记录:', style: TextStyle(fontWeight: FontWeight.bold)),
          Expanded(
            child: ListView.builder(
              itemCount: widget.server.getMessages().length,
              itemBuilder: (_, i) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Text(widget.server.getMessages()[i]),
              ),
            ),
          ),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _messageController,
                  decoration: const InputDecoration(labelText: '输入消息'),
                  enabled: widget.server.isRunning && !_isLoading,
                  onSubmitted: (value) => _sendMessage(),
                ),
              ),
              const SizedBox(width: 10),
              IconButton(
                onPressed: (widget.server.isRunning && !_isLoading)
                    ? _sendMessage
                    : null,
                icon: const Icon(Icons.send_rounded),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
