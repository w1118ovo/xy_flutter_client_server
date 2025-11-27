import 'dart:convert';
import 'dart:io';
import 'package:network_info_plus/network_info_plus.dart';

class Server {
  ServerSocket? _server;
  Socket? _clientSocket;
  bool _isRunning = false;
  String? _clientIp;
  final List<String> _messages = [];
  Function()? onDataChanged;

  Future<String?> getLocalIp() async {
    return await NetworkInfo().getWifiIP();
  }

  Future<void> startServer(String port) async {
    if (_isRunning) return;
    try {
      final parsedPort = int.parse(port);
      _server = await ServerSocket.bind('0.0.0.0', parsedPort);
      _isRunning = true;

      _messages.add('🚀 服务启动，端口: $port');
      _messages.add('📌 本地IP: ${await getLocalIp()}（客户端连接此IP）');
      onDataChanged?.call();

      _server?.listen((client) {
        _clientSocket = client;
        _clientIp = client.remoteAddress.address;
        _messages.add('📱 客户端已连接: $_clientIp');
        onDataChanged?.call();

        client.listen(
          (data) {
            _messages.add('📥 客户端: ${utf8.decode(data)}');
            onDataChanged?.call();
          },
          onError: (e) {
            _handleClientDisconnect('❌ 客户端错误: $e');
          },
          onDone: () => _handleClientDisconnect('🔌 客户端断开'),
        );
      });
    } catch (e) {
      _messages.add('❌ 启动失败: $e（端口可能被占用）');
      onDataChanged?.call();
    }
  }

  // 修复点：删除多余的 await _server?.done（ServerSocket 无 done 属性）
  Future<void> stopServer() async {
    if (!_isRunning) return;

    // 先关闭客户端连接
    if (_clientSocket != null) {
      await _clientSocket?.close();
      _clientSocket?.destroy();
    }

    // 再关闭服务（仅需 await close() 即可）
    if (_server != null) {
      await _server?.close();
    }

    _isRunning = false;
    _clientIp = null;
    _messages.add('🛑 服务已停止');
    onDataChanged?.call();
  }

  void _handleClientDisconnect(String msg) {
    _clientSocket?.close();
    _clientSocket = null;
    _clientIp = null;
    _messages.add(msg);
    onDataChanged?.call();
  }

  void sendMessage(String msg) {
    if (_clientSocket == null || !_isRunning) {
      _messages.add('⚠️ 无客户端连接');
      onDataChanged?.call();
      return;
    }
    _clientSocket?.write(msg);
    _messages.add('📤 服务端: $msg');
    onDataChanged?.call();
  }

  List<String> getMessages() => _messages;
  bool get isRunning => _isRunning;
}