import '../config/api_config.dart';
import '../models/notification.dart';
import 'api_service.dart';

class NotificationService {
  final ApiService _api = ApiService();

  Future<Map<String, dynamic>> getNotifications() async {
    final response = await _api.get(ApiConfig.notifications);

    if (response.success && response.data != null) {
      final List<NotificationModel> notifications = (response.data as List)
          .map((n) => NotificationModel.fromJson(n))
          .toList();
      return {
        'notifications': notifications,
        'unreadCount': response.fullData?['unreadCount'] ?? 0,
      };
    }

    return {'notifications': <NotificationModel>[], 'unreadCount': 0};
  }

  Future<bool> markAsRead(String id) async {
    final response = await _api.put(ApiConfig.markNotificationRead(id));
    return response.success;
  }

  Future<bool> markAllAsRead() async {
    final response = await _api.put(ApiConfig.readAllNotifications);
    return response.success;
  }
}
