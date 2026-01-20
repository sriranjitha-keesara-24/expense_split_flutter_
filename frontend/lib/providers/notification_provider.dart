import 'package:flutter/foundation.dart';
import '../models/notification.dart';
import '../services/notification_service.dart';

class NotificationProvider with ChangeNotifier {
  final NotificationService _notificationService = NotificationService();

  List<NotificationModel> _notifications = [];
  int _unreadCount = 0;
  bool _isLoading = false;
  String? _error;

  List<NotificationModel> get notifications => _notifications;
  int get unreadCount => _unreadCount;
  bool get isLoading => _isLoading;
  String? get error => _error;

  Future<void> loadNotifications() async {
    _isLoading = true;
    notifyListeners();

    try {
      final result = await _notificationService.getNotifications();
      _notifications = result['notifications'];
      _unreadCount = result['unreadCount'];
      _error = null;
    } catch (e) {
      _error = e.toString();
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<void> markAsRead(String id) async {
    try {
      final success = await _notificationService.markAsRead(id);
      if (success) {
        final index = _notifications.indexWhere((n) => n.id == id);
        if (index != -1 && !_notifications[index].isRead) {
          _notifications[index] = NotificationModel(
            id: _notifications[index].id,
            sender: _notifications[index].sender,
            groupName: _notifications[index].groupName,
            type: _notifications[index].type,
            title: _notifications[index].title,
            message: _notifications[index].message,
            isRead: true,
            createdAt: _notifications[index].createdAt,
            data: _notifications[index].data,
          );
          _unreadCount = _unreadCount > 0 ? _unreadCount - 1 : 0;
          notifyListeners();
        }
      }
    } catch (e) {
      _error = e.toString();
      notifyListeners();
    }
  }

  Future<void> markAllAsRead() async {
    try {
      final success = await _notificationService.markAllAsRead();
      if (success) {
        _notifications = _notifications.map((n) {
          return NotificationModel(
            id: n.id,
            sender: n.sender,
            groupName: n.groupName,
            type: n.type,
            title: n.title,
            message: n.message,
            isRead: true,
            createdAt: n.createdAt,
            data: n.data,
          );
        }).toList();
        _unreadCount = 0;
        notifyListeners();
      }
    } catch (e) {
      _error = e.toString();
      notifyListeners();
    }
  }

  void addLocalNotification({
    required String title,
    required String message,
    String? type,
    Map<String, dynamic>? data,
  }) {
    final localNotification = NotificationModel(
      id: 'local_${DateTime.now().millisecondsSinceEpoch}',
      sender: NotificationModel.fromJson({}).sender, // System/Unknown
      groupName: null,
      type: type ?? 'local',
      title: title,
      message: message,
      isRead: false,
      createdAt: DateTime.now(),
      data: data,
    );

    _notifications.insert(0, localNotification);
    _unreadCount++;
    notifyListeners();
  }
}
