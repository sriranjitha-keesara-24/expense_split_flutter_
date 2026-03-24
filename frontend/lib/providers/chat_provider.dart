import 'dart:async';
import 'package:flutter/foundation.dart';
import '../config/api_config.dart';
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
  bool _isInitialized = false;
  Completer<void>? _initCompleter;

  List<Message> get messages => _messages;
  bool get isLoading => _isLoading;

  Future<void> initialize(String userId, String token) async {
    // If already initialized with same user, just return
    if (_isInitialized && _userId == userId) {
      return;
    }

    _userId = userId;
    _initCompleter = Completer<void>();

    _socketService.connect(token);
    _setupSocketListeners();

    // Wait for socket to connect or timeout after 3 seconds
    final socket = _socketService.socket;
    if (socket != null && !socket.connected) {
      await Future.any([
        Future(() async {
          while (!socket.connected) {
            await Future.delayed(const Duration(milliseconds: 100));
          }
        }),
        Future.delayed(const Duration(seconds: 3)),
      ]);
    }

    _isInitialized = true;
    _initCompleter?.complete();
  }

  void _setupSocketListeners() {
    final socket = _socketService.socket;
    if (socket == null) return;

    // Remove existing listeners to be safe
    socket.off('receive_message');
    socket.off('message_deleted');
    socket.off('connect');

    socket.on('connect', (_) {
      print('Socket connected, joining group: $_currentGroupId');
      if (_currentGroupId != null) {
        _socketService.joinGroup(_currentGroupId!);
      }
    });

    socket.on('receive_message', (data) {
      if (data != null) {
        final message = Message.fromJson(data);
        if (message.groupId == _currentGroupId) {
          _messages.insert(0, message); // Add to top for reverse list view
          notifyListeners();
        }
      }
    });

    socket.on('message_deleted', (messageId) {
      if (messageId != null) {
        _messages.removeWhere((msg) => msg.id == messageId);
        notifyListeners();
      }
    });
  }

  Future<void> loadGroupMessages(String groupId) async {
    // Wait for initialization to complete if in progress
    if (_initCompleter != null && !_initCompleter!.isCompleted) {
      await _initCompleter!.future;
    }

    // If we're already loading this group, don't clear (preserving state)
    // But if it's a new group, clear old messages
    if (_currentGroupId != groupId) {
      _messages = [];
      _currentGroupId = groupId;
    }

    // Ensure we have a token before trying to fetch
    if (_apiService.token == null) {
      await _apiService.loadToken();
      if (_apiService.token == null) {
        print('Error: No auth token available for loading messages');
        return;
      }
    }

    _isLoading = true;
    notifyListeners();

    // Join the group via socket
    _socketService.joinGroup(groupId);

    try {
      final response = await _apiService.get(
        '${ApiConfig.baseUrl}/chat/$groupId/messages?limit=50',
      );

      if (response.success && response.data != null) {
        final List<dynamic> data = response.data;
        _messages = data.map((item) => Message.fromJson(item)).toList();
        print('Loaded ${_messages.length} messages for group $groupId');
      } else {
        print('Failed to load messages: ${response.message}');
        if (response.fullData != null) {
          print('Response details: ${response.fullData}');
        }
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
