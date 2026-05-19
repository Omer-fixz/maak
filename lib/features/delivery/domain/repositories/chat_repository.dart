import 'package:maak/models/message_model.dart';

abstract class ChatRepository {
  Future<void> sendMessage(MessageModel message);
  Stream<List<MessageModel>> watchMessages(String userId, {String? otherUserId, String? bookingId});
  Future<void> syncMessages();
}
