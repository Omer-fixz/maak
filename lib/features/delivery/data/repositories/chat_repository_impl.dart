import 'dart:async';
import 'package:isar_community/isar.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:maak/models/message_model.dart';
import 'package:maak/features/delivery/domain/repositories/chat_repository.dart';

class ChatRepositoryImpl implements ChatRepository {
  final Isar isar;
  final SupabaseClient supabase;
  final Connectivity connectivity;

  ChatRepositoryImpl({
    required this.isar,
    required this.supabase,
    required this.connectivity,
  });

  @override
  Future<void> sendMessage(MessageModel message) async {
    await isar.writeTxn(() async {
      await isar.messageModels.put(message);
    });

    final connectivityResult = await connectivity.checkConnectivity();
    if (connectivityResult != ConnectivityResult.none) {
      try {
        await supabase.from('messages').insert(message.toJson());
        message.isSynced = true;
        await isar.writeTxn(() async {
          await isar.messageModels.put(message);
        });
      } catch (e) {
        // Log error, message will be synced later by SyncWorker
      }
    }
  }

  @override
  Stream<List<MessageModel>> watchMessages(String userId, {String? otherUserId, String? bookingId}) {
    QueryBuilder<MessageModel, MessageModel, QAfterFilterCondition> query = isar.messageModels
        .filter()
        .group((q) => q.senderIdEqualTo(userId).or().receiverIdEqualTo(userId));

    if (otherUserId != null) {
      query = query.and().group((q) => q.senderIdEqualTo(otherUserId).or().receiverIdEqualTo(otherUserId));
    }

    if (bookingId != null) {
      query = query.and().bookingIdEqualTo(bookingId);
    }

    return query.sortByCreatedAtDesc().watch(fireImmediately: true);
  }

  @override
  Future<void> syncMessages() async {
    final unsynced = await isar.messageModels.filter().isSyncedEqualTo(false).findAll();
    
    for (var message in unsynced) {
      try {
        await supabase.from('messages').insert(message.toJson());
        message.isSynced = true;
        await isar.writeTxn(() async {
          await isar.messageModels.put(message);
        });
      } catch (e) {
        // Keep unsynced if failed
      }
    }

    // Also fetch new messages from remote
    try {
      final lastMessage = await isar.messageModels.where().sortByCreatedAtDesc().findFirst();
      var query = supabase.from('messages').select();
      
      if (lastMessage != null) {
        query = query.gt('created_at', lastMessage.createdAt.toIso8601String());
      }

      final response = await query;
      final remoteMessages = (response as List).map((json) => MessageModel.fromJson(json)).toList();

      if (remoteMessages.isNotEmpty) {
        await isar.writeTxn(() async {
          await isar.messageModels.putAll(remoteMessages);
        });
      }
    } catch (e) {
      // Log error
    }
  }
}
