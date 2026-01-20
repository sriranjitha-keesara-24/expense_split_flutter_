import 'package:flutter/foundation.dart';
import '../models/message.dart';
import '../services/api_service.dart';
import '../services/socket_service.dart';

class ChatProvider with ChangeNotifier {
  final ApiService _apiService = ApiService();
  final SocketService _socketService = SocketService();

  List<Message> _messages = [];
  bool _isLoading = false;
  String? _currentGroupId;
  String? _userId;

  List<Message> get messages => _messages;
  bool get isLoading => _isLoading;

  bool _isSocketInitialized = false;

  void initialize(String userId, String token) {
    _userId = userId;
    _socketService.connect(token);

    if (!_isSocketInitialized) {
      _setupSocketListeners();
      _isSocketInitialized = true;
    }
  }

  void _setupSocketListeners() {
    // Remove existing listener if any to be safe
    _socketService.socket?.off('receive_message');
    _socketService.socket?.off('message_deleted');

    _socketService.socket?.on('receive_message', (data) {
      if (data != null) {
        final message = Message.fromJson(data);
        if (message.groupId == _currentGroupId) {
          _messages.insert(0, message); // Add to top for reverse list view
          notifyListeners();
        }
      }
    });

    _socketService.socket?.on('message_deleted', (messageId) {
      if (messageId != null) {
        _messages.removeWhere((msg) => msg.id == messageId);
        notifyListeners();
      }
    });
  }

  Future<void> loadGroupMessages(String groupId) async {
    if (_currentGroupId == groupId && _messages.isNotEmpty) return;

    _currentGroupId = groupId;
    _isLoading = true;
    notifyListeners();

    _socketService.joinGroup(groupId);

    try {
      final response = await _apiService.get(
        '/chat/$groupId/messages?limit=50',
      );
      if (response.success && response.data != null) {
        final List<dynamic> data = response.data;
        _messages = data.map((item) => Message.fromJson(item)).toList();
      } else {
        // Handle error lightly
        print('Failed to load messages: ${response.message}');
      }
    } catch (e) {
      print('Error loading messages: $e');
    }

    _isLoading = false;
    notifyListeners();
  }

  void sendMessage(String content, {String type = 'text'}) {
    if (_currentGroupId == null || _userId == null) return;

    final data = {
      'groupId': _currentGroupId,
      'userId': _userId,
      'content': content,
      'type': type,
    };

    _socketService.sendMessage(data);
  }

  void deleteMessage(String messageId) {
    if (_currentGroupId == null || _userId == null) return;

    final data = {
      'messageId': messageId,
      'groupId': _currentGroupId,
      'userId': _userId,
    };

    _socketService.deleteMessage(data);
  }

  @override
  void dispose() {
    _socketService.disconnect();
    super.dispose();
  }
}
