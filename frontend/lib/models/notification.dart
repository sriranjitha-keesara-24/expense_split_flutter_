import 'user.dart';

class NotificationModel {
  final String id;
  final User sender;
  final String? groupName;
  final String type;
  final String title;
  final String message;
  final bool isRead;
  final DateTime createdAt;
  final Map<String, dynamic>? data;

  NotificationModel({
    required this.id,
    required this.sender,
    this.groupName,
    required this.type,
    required this.title,
    required this.message,
    required this.isRead,
    required this.createdAt,
    this.data,
  });

  factory NotificationModel.fromJson(Map<String, dynamic> json) {
    return NotificationModel(
      id: json['_id'] ?? json['id'] ?? '',
      sender: User.fromJson(
        json['sender'] is Map<String, dynamic>
            ? json['sender']
            : {'_id': json['sender'] ?? '', 'name': 'Unknown User'},
      ),
      groupName: json['group']?['name'],
      type: json['type'] ?? 'unknown',
      title: json['title'] ?? 'Notification',
      message: json['message'] ?? '',
      isRead: json['isRead'] ?? false,
      createdAt: json['createdAt'] != null
          ? DateTime.parse(json['createdAt'])
          : DateTime.now(),
      data: json['data'],
    );
  }
}
