import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:maak/core/providers/auth_provider.dart';
import 'package:maak/features/delivery/data/repositories/delivery_providers.dart';
import 'package:maak/models/message_model.dart';
import 'package:maak/theme/app_theme.dart';

class ChatScreen extends ConsumerWidget {
  final bool isDriver;
  const ChatScreen({super.key, this.isDriver = false});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentUser = ref.watch(currentProfileProvider).value;
    if (currentUser == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final messagesStream = ref.watch(chatMessagesStreamProvider((currentUser.id, null, null)));

    return Scaffold(
      appBar: AppBar(
        title: const Text('المحادثات'),
        elevation: 1,
        backgroundColor: AppTheme.white,
      ),
      body: messagesStream.when(
        data: (messages) {
          // Group messages by other user to show a list of conversations
          final conversations = <String, MessageModel>{};
          for (var msg in messages) {
            final otherId = msg.senderId == currentUser.id ? msg.receiverId : msg.senderId;
            if (!conversations.containsKey(otherId)) {
              conversations[otherId] = msg;
            }
          }

          if (conversations.isEmpty) {
            return const Center(child: Text('لا توجد محادثات بعد'));
          }

          final sortedConversations = conversations.values.toList();

          return ListView.separated(
            padding: const EdgeInsets.symmetric(vertical: 8),
            itemCount: sortedConversations.length,
            separatorBuilder: (context, index) => const Divider(height: 1),
            itemBuilder: (context, index) {
              final lastMsg = sortedConversations[index];
              final otherId = lastMsg.senderId == currentUser.id ? lastMsg.receiverId : lastMsg.senderId;

              return ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                leading: const CircleAvatar(
                  radius: 28,
                  backgroundColor: AppTheme.accentColor,
                  child: Icon(Icons.person, color: AppTheme.white),
                ),
                title: Text(
                  'مستخدم #$otherId', // In a real app, fetch name from profiles
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
                subtitle: Padding(
                  padding: const EdgeInsets.only(top: 4.0),
                  child: Text(
                    lastMsg.content,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: AppTheme.textDark),
                  ),
                ),
                trailing: Text(
                  '${lastMsg.createdAt.hour}:${lastMsg.createdAt.minute}',
                  style: const TextStyle(color: AppTheme.textLight, fontSize: 12),
                ),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => ChatDetailScreen(
                        isDriver: isDriver,
                        recipientName: 'مستخدم #$otherId',
                        recipientId: otherId,
                        bookingId: lastMsg.bookingId,
                      ),
                    ),
                  );
                },
              );
            },
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, st) => Center(child: Text('حدث خطأ: $e')),
      ),
    );
  }
}

class ChatDetailScreen extends ConsumerStatefulWidget {
  final bool isDriver;
  final String recipientName;
  final String recipientId;
  final String? bookingId;

  const ChatDetailScreen({
    super.key,
    required this.isDriver,
    required this.recipientName,
    required this.recipientId,
    this.bookingId,
  });

  @override
  ConsumerState<ChatDetailScreen> createState() => _ChatDetailScreenState();
}

class _ChatDetailScreenState extends ConsumerState<ChatDetailScreen> {
  final TextEditingController _messageController = TextEditingController();

  final List<String> driverQuickReplies = [
    'أنا في نقطة التجمع',
    'سأصل خلال 5 دقائق',
    'هناك زحام مروري',
  ];

  final List<String> passengerQuickReplies = [
    'أنا قادم الآن',
    'أنا في الموقع تماماً',
    'انتظرني من فضلك',
  ];

  void _sendMessage(String content) async {
    final currentUser = ref.read(currentProfileProvider).value;
    if (currentUser == null) return;

    final message = MessageModel.createNew(
      senderId: currentUser.id,
      receiverId: widget.recipientId,
      content: content,
      bookingId: widget.bookingId,
    );

    await ref.read(chatRepositoryProvider).sendMessage(message);
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = ref.watch(currentProfileProvider).value;
    if (currentUser == null) return const Scaffold();

    final messagesStream = ref.watch(chatMessagesStreamProvider((currentUser.id, widget.recipientId, widget.bookingId)));
    final quickReplies = widget.isDriver ? driverQuickReplies : passengerQuickReplies;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5),
      appBar: AppBar(
        backgroundColor: AppTheme.primaryColor,
        iconTheme: const IconThemeData(color: AppTheme.white),
        title: Row(
          children: [
            const CircleAvatar(
              radius: 20,
              backgroundColor: AppTheme.accentColor,
              child: Icon(Icons.person, color: AppTheme.white),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(widget.recipientName, style: const TextStyle(color: AppTheme.white, fontSize: 16)),
                Text(widget.isDriver ? 'راكب' : 'سائق معتمد',
                    style: const TextStyle(color: AppTheme.accentColor, fontSize: 12)),
              ],
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: messagesStream.when(
              data: (messages) => ListView.builder(
                reverse: true,
                padding: const EdgeInsets.all(16),
                itemCount: messages.length,
                itemBuilder: (context, index) {
                  final msg = messages[index];
                  return ChatBubble(
                    text: msg.content,
                    isMe: msg.senderId == currentUser.id,
                    time: '${msg.createdAt.hour}:${msg.createdAt.minute}',
                  );
                },
              ),
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, st) => Center(child: Text('Error: $e')),
            ),
          ),
          // Quick Replies
          Container(
            height: 50,
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              itemCount: quickReplies.length,
              itemBuilder: (context, index) {
                return Padding(
                  padding: const EdgeInsets.only(left: 8.0),
                  child: ActionChip(
                    label: Text(
                      quickReplies[index],
                      style: const TextStyle(color: Colors.white, fontSize: 12),
                    ),
                    backgroundColor: AppTheme.primaryColor,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                    onPressed: () => _sendMessage(quickReplies[index]),
                  ),
                );
              },
            ),
          ),
          // Chat Input
          Container(
            padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
            color: Colors.transparent,
            child: Row(
              children: [
                Expanded(
                  child: Container(
                    decoration: BoxDecoration(
                      color: AppTheme.white,
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.05),
                          blurRadius: 5,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        const SizedBox(width: 12),
                        const Icon(Icons.emoji_emotions_outlined, color: Colors.grey),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                            controller: _messageController,
                            decoration: const InputDecoration(
                              hintText: 'اكتب رسالة...',
                              border: InputBorder.none,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                CircleAvatar(
                  radius: 24,
                  backgroundColor: AppTheme.primaryColor,
                  child: IconButton(
                    icon: const Icon(Icons.send, color: AppTheme.white),
                    onPressed: () {
                      if (_messageController.text.isNotEmpty) {
                        _sendMessage(_messageController.text);
                        _messageController.clear();
                      }
                    },
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class ChatBubble extends StatelessWidget {
  final String text;
  final bool isMe;
  final String time;

  const ChatBubble({
    super.key,
    required this.text,
    required this.isMe,
    required this.time,
  });

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: isMe ? const Color(0xFFDCF8C6) : AppTheme.white,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(16),
            topRight: const Radius.circular(16),
            bottomLeft: isMe ? const Radius.circular(16) : const Radius.circular(0),
            bottomRight: isMe ? const Radius.circular(0) : const Radius.circular(16),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 2,
              offset: const Offset(0, 1),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
          children: [
            Text(
              text,
              style: const TextStyle(fontSize: 16, color: AppTheme.textDark),
            ),
            const SizedBox(height: 4),
            Text(
              time,
              style: const TextStyle(fontSize: 10, color: Colors.grey),
            ),
          ],
        ),
      ),
    );
  }
}
