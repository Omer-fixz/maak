import 'package:isar_community/isar.dart';
import 'package:ulid/ulid.dart';

part 'message_model.g.dart';

@collection
class MessageModel {
  Id localId = Isar.autoIncrement;

  @Index(unique: true, replace: true)
  late String messageId; // ULID
  
  late String senderId;
  late String receiverId;
  String? bookingId;
  late String content;
  
  @Index()
  bool isSynced = false;

  late DateTime createdAt;

  MessageModel();

  static MessageModel createNew({
    required String senderId,
    required String receiverId,
    required String content,
    String? bookingId,
  }) {
    return MessageModel()
      ..messageId = Ulid().toString()
      ..senderId = senderId
      ..receiverId = receiverId
      ..content = content
      ..bookingId = bookingId
      ..isSynced = false
      ..createdAt = DateTime.now();
  }

  Map<String, dynamic> toJson() => {
    'message_id': messageId,
    'sender_id': senderId,
    'receiver_id': receiverId,
    'booking_id': bookingId,
    'content': content,
    'created_at': createdAt.toIso8601String(),
  };

  factory MessageModel.fromJson(Map<String, dynamic> json) {
    return MessageModel()
      ..messageId = json['message_id'] ?? json['id']?.toString() ?? ''
      ..senderId = json['sender_id'] ?? ''
      ..receiverId = json['receiver_id'] ?? ''
      ..bookingId = json['booking_id']
      ..content = json['content'] ?? ''
      ..isSynced = true
      ..createdAt = DateTime.parse(json['created_at'] ?? DateTime.now().toIso8601String());
  }
}
