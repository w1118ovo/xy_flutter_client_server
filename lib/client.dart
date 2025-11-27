import 'dart:convert';
import 'dart:io';

class Client {
  Socket? _socket;
  bool _isConnected = false;
  final List<String> _messages = [];
  Function()? onDataChanged;

  // 异步连接：等待Socket连接完成
  Future<void> connect(String ip, String port) async {
    try {
      final parsedPort = int.parse(port);
      // 等待连接成功/失败
      _socket = await Socket.connect(
        ip,
        parsedPort,
        timeout: const Duration(seconds: 5),
      );

      _isConnected = true;
      _messages.add('✅ 已连接到 $ip:$port');
      onDataChanged?.call();

      // 监听服务端消息
      _socket?.listen(
        (data) {
          _messages.add('📥 服务端: ${utf8.decode(data)}');
          onDataChanged?.call();
        },
        onError: (e) {
          _handleDisconnect('❌ 连接错误: $e');
        },
        onDone: () => _handleDisconnect('🔌 服务端已断开'),
      );
    } catch (e) {
      _messages.add('❌ 连接失败: $e');
      onDataChanged?.call();
    }
  }

  // 异步断开：等待Socket关闭完成
  Future<void> disconnect() async {
    if (_socket != null) {
      await _socket?.close(); // 等待关闭完成
      _socket?.destroy(); // 强制释放资源
    }
    _handleDisconnect('🔌 已主动断开');
  }

  void _handleDisconnect(String msg) {
    _isConnected = false;
    _socket = null;
    _messages.add(msg);
    onDataChanged?.call();
  }

  // 发送消息：同步操作（写入Socket耗时极短）
  void sendMessage(String msg) {
    if (!_isConnected || _socket == null) {
      _messages.add('⚠️ 请先连接服务端');
      onDataChanged?.call();
      return;
    }
    _socket?.write(msg);
    _messages.add('📤 客户端: $msg');
    onDataChanged?.call();
  }

  List<String> getMessages() => _messages;
  bool get isConnected => _isConnected;
}