class Message {
  final String id;
  final String groupId;
  final String senderId;
  final String senderName;
  final String content;
  final String type;
  final DateTime timestamp;
  final Map<String, dynamic>? relatedId;

  Message({
    required this.id,
    required this.groupId,
    required this.senderId,
    required this.senderName,
    required this.content,
    required this.type,
    required this.timestamp,
    this.relatedId,
  });

  factory Message.fromJson(Map<String, dynamic> json) {
    final sender = json['sender'];
    final senderName = sender is Map ? sender['name'] ?? 'Unknown' : 'Unknown';
    final senderId = sender is Map ? sender['_id'] ?? '' : (sender ?? '');

    return Message(
      id: json['_id'] ?? '',
      groupId: json['group'] ?? '',
      senderId: senderId,
      senderName: senderName,
      content: json['content'] ?? '',
      type: json['type'] ?? 'text',
      timestamp: DateTime.tryParse(json['timestamp'] ?? '') ?? DateTime.now(),
      relatedId: json['relatedId'],
    );
  }
}
