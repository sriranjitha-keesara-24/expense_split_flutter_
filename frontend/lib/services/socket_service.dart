import 'package:socket_io_client/socket_io_client.dart' as IO;
import '../config/api_config.dart';

class SocketService {
  static final SocketService _instance = SocketService._internal();
  factory SocketService() => _instance;
  SocketService._internal();

  IO.Socket? _socket;
  String? _currentToken;

  IO.Socket? get socket => _socket;

  void connect(String token) {
    if (_socket != null && _socket!.connected) {
      if (_currentToken == token) {
        return;
      }
      // Token changed, force disconnect to reconnect with new token
      _socket!.disconnect();
    }

    _currentToken = token;

    // Use the base URL from ApiConfig but remove the /api suffix if present
    // and ensure it points to the root where socket.io is listening
    final String baseUrl = ApiConfig.baseUrl.replaceAll('/api', '');

    _socket = IO.io(
      baseUrl,
      IO.OptionBuilder()
          .setTransports(['websocket']) // for Flutter or Dart VM
          .disableAutoConnect()
          .setExtraHeaders({'Authorization': 'Bearer $token'})
          .build(),
    );

    _socket!.connect();

    _socket!.onConnect((_) {
      print('Connected to Socket.io');
    });

    _socket!.onDisconnect((_) {
      print('Disconnected from Socket.io');
    });

    _socket!.onError((data) => print('Socket Error: $data'));
  }

  void joinGroup(String groupId) {
    if (_socket != null) {
      _socket!.emit('join_group', groupId);
    }
  }

  void sendMessage(Map<String, dynamic> data) {
    if (_socket != null) {
      _socket!.emit('send_message', data);
    }
  }

  void deleteMessage(Map<String, dynamic> data) {
    if (_socket != null) {
      _socket!.emit('delete_message', data);
    }
  }

  void disconnect() {
    if (_socket != null) {
      _socket!.disconnect();
      _socket = null;
    }
  }
}
