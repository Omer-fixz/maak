/// Notification Model — plain Dart class (no Isar until generator is available)
class NotificationModel {
  String id;
  String userId;
  String title;
  String body;
  String? type; // 'booking', 'message', 'trip_update', etc.
  String? referenceId; // booking_id or trip_id
  bool isRead;
  DateTime? createdAt;

  NotificationModel({
    this.id = '',
    this.userId = '',
    this.title = '',
    this.body = '',
    this.type,
    this.referenceId,
    this.isRead = false,
    this.createdAt,
  });

  factory NotificationModel.fromJson(Map<String, dynamic> json) {
    return NotificationModel(
      id: json['id'] ?? '',
      userId: json['user_id'] ?? '',
      title: json['title'] ?? '',
      body: json['body'] ?? '',
      type: json['type'],
      referenceId: json['reference_id'],
      isRead: json['is_read'] ?? false,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'])
          : null,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'user_id': userId,
        'title': title,
        'body': body,
        'type': type,
        'reference_id': referenceId,
        'is_read': isRead,
        'created_at': createdAt?.toIso8601String(),
      };
}
