import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../../core/services/direct_chat_service.dart';
import '../../../../core/services/sos_chat_service.dart';
import '../../../../core/theme/app_theme.dart';
import '../../chat_controller.dart';
import 'chat_bubbles.dart';

/// Picks the correct real-time message surface; uses [StreamBuilder] for lists (not Obx).
/// A single [Obx] only watches [presentationMode] and [directChatReady].
class ChatMessagesArea extends StatelessWidget {
  const ChatMessagesArea({super.key, required this.controller});

  final ChatController controller;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppTheme.surfaceContainerLowest,
      child: Obx(() {
        final mode = controller.presentationMode.value;
        switch (mode) {
          case ChatPresentationMode.initializing:
            return const Center(child: CircularProgressIndicator());
          case ChatPresentationMode.direct:
            if (!controller.directChatReady.value) {
              return const Center(child: CircularProgressIndicator());
            }
            final id = controller.directChatId;
            if (id == null || id.isEmpty) {
              return _unavailable(context);
            }
            return ChatDirectMessagesBody(
              chatId: id,
              otherUserLabel: controller.otherUserLabel,
            );
          case ChatPresentationMode.sosGroup:
            final sid = controller.sosChatId;
            if (sid == null || sid.isEmpty) {
              return _unavailable(context);
            }
            return ChatSosGroupMessagesBody(sosId: sid);
          case ChatPresentationMode.legacyGroup:
            final gid = controller.legacyGroupId;
            if (gid == null || gid.isEmpty) {
              return _unavailable(context);
            }
            return ChatLegacyGroupMessagesBody(controller: controller);
        }
      }),
    );
  }

  Widget _unavailable(BuildContext context) {
    return Center(
      child: Text(
        'Chat unavailable',
        style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: AppTheme.onSurfaceVariant),
      ),
    );
  }
}

class ChatDirectMessagesBody extends StatelessWidget {
  const ChatDirectMessagesBody({
    super.key,
    required this.chatId,
    required this.otherUserLabel,
  });

  final String chatId;
  final String otherUserLabel;

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: DirectChatService.instance.messagesStream(chatId),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _error(context);
        }
        if (snapshot.connectionState == ConnectionState.waiting && !snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final docs = snapshot.data?.docs ?? [];
        if (docs.isEmpty) {
          return Center(
            child: Text(
              'No messages yet.\nSay hello!',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: AppTheme.onSurfaceVariant),
            ),
          );
        }
        return ListView.builder(
          reverse: true,
          padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
          itemCount: docs.length,
          itemBuilder: (context, index) {
            final d = docs[index];
            final data = d.data();
            final text = data['text'] as String? ?? '';
            final senderId = data['senderId'] as String? ?? '';
            final ts = data['timestamp'];
            var dt = DateTime.now();
            if (ts is Timestamp) {
              dt = ts.toDate();
            }
            final time =
                '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
            final isMine = uid != null && senderId == uid;
            if (isMine) {
              return ChatMineBubble(text: text, time: time);
            }
            return ChatOtherBubble(
              name: otherUserLabel,
              badge: 'USER',
              text: text,
              time: time,
              avatarUrl: null,
            );
          },
        );
      },
    );
  }
}

class ChatSosGroupMessagesBody extends StatefulWidget {
  const ChatSosGroupMessagesBody({super.key, required this.sosId});

  final String sosId;

  @override
  State<ChatSosGroupMessagesBody> createState() => _ChatSosGroupMessagesBodyState();
}

class _ChatSosGroupMessagesBodyState extends State<ChatSosGroupMessagesBody> {
  final ScrollController _scrollController = ScrollController();
  final Map<String, String> _nameCache = {};
  int _lastDocCount = 0;

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  Future<String> _displayNameFor(String senderId) async {
    final cached = _nameCache[senderId];
    if (cached != null) return cached;
    try {
      final snap = await FirebaseFirestore.instance.collection('users').doc(senderId).get();
      final n = snap.data()?['name'];
      final label = (n is String && n.trim().isNotEmpty) ? n.trim() : 'Member';
      if (mounted) setState(() => _nameCache[senderId] = label);
      return label;
    } catch (_) {
      return 'Member';
    }
  }

  void _scrollToLatest() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      _scrollController.jumpTo(0);
    });
  }

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: SosChatService.instance.messagesStream(widget.sosId),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _error(context);
        }
        if (snapshot.connectionState == ConnectionState.waiting && !snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final docs = snapshot.data?.docs ?? [];
        if (docs.length != _lastDocCount) {
          _lastDocCount = docs.length;
          _scrollToLatest();
        }
        if (docs.isEmpty) {
          return Center(
            child: Text(
              'No messages yet.\nCoordinate here with everyone on this SOS.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: AppTheme.onSurfaceVariant),
            ),
          );
        }
        return ListView.builder(
          controller: _scrollController,
          reverse: true,
          padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
          itemCount: docs.length,
          itemBuilder: (context, index) {
            final d = docs[index];
            final data = d.data();
            final text = data['text'] as String? ?? '';
            final senderId = data['senderId'] as String? ?? '';
            final ts = data['timestamp'];
            var dt = DateTime.now();
            if (ts is Timestamp) {
              dt = ts.toDate();
            }
            final time =
                '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
            final isMine = uid != null && senderId == uid;
            if (isMine) {
              return ChatMineBubble(text: text, time: time);
            }
            final cached = _nameCache[senderId];
            if (cached != null) {
              return ChatOtherBubble(
                name: cached,
                badge: 'MEMBER',
                text: text,
                time: time,
                avatarUrl: null,
              );
            }
            return FutureBuilder<String>(
              key: ValueKey<String>(senderId),
              future: _displayNameFor(senderId),
              builder: (context, nameSnap) {
                final name = nameSnap.data ?? '…';
                return ChatOtherBubble(
                  name: name,
                  badge: 'MEMBER',
                  text: text,
                  time: time,
                  avatarUrl: null,
                );
              },
            );
          },
        );
      },
    );
  }
}

class ChatLegacyGroupMessagesBody extends StatefulWidget {
  const ChatLegacyGroupMessagesBody({super.key, required this.controller});

  final ChatController controller;

  @override
  State<ChatLegacyGroupMessagesBody> createState() => _ChatLegacyGroupMessagesBodyState();
}

class _ChatLegacyGroupMessagesBodyState extends State<ChatLegacyGroupMessagesBody> {
  int _lastDocCount = 0;

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: widget.controller.legacyGroupMessagesStream(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _error(context);
        }
        if (snapshot.connectionState == ConnectionState.waiting && !snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final snap = snapshot.data;
        final docs = snap?.docs ?? [];
        if (docs.length != _lastDocCount) {
          _lastDocCount = docs.length;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!widget.controller.scrollController.hasClients) return;
            widget.controller.scrollController.animateTo(
              widget.controller.scrollController.position.maxScrollExtent,
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOut,
            );
          });
        }
        if (docs.isEmpty) {
          return Center(
            child: Text(
              'No messages yet.',
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: AppTheme.onSurfaceVariant),
            ),
          );
        }
        return ListView(
          controller: widget.controller.scrollController,
          padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
          children: [
            Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                decoration: BoxDecoration(
                  color: AppTheme.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  'TODAY',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 3.2,
                        color: AppTheme.onSurfaceVariant.withValues(alpha: 0.50),
                      ),
                ),
              ),
            ),
            const SizedBox(height: 32),
            ...docs.map((d) {
              final data = d.data();
              final text = data['message'] as String? ?? '';
              final senderId = data['senderId'] as String? ?? '';
              final ts = data['createdAt'];
              var dt = DateTime.now();
              if (ts is Timestamp) {
                dt = ts.toDate();
              }
              final time =
                  '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
              final isMine = uid != null && senderId == uid;
              if (isMine) {
                return ChatMineBubble(text: text, time: time);
              }
              return ChatOtherBubble(
                name: 'Responder',
                badge: 'RESPONDER',
                text: text,
                time: time,
                avatarUrl:
                    'https://lh3.googleusercontent.com/aida-public/AB6AXuAr6nnFrrBOJ8tIZQdDeB_Z0ZOl63n9BlOX3oRo4Xg8xZxuP6DmWzyQB-Y9Tx6eWkLz8hA9I7gGYep4NwJiNbo85xCqFhYrwEZYpyLmocki8HoZqEPf7QpbyqrrfBkMgv4vpNxpUOqwkHFvTru2IzYbToeJX1FuFVKhccBgDN7jSYZwfUXnHaoUadsamVAq_76NkcuHJJ9ypdKVbmH6TjbOoaQfgaT6rArBjl9FwddeoWp0BK-krOXY0rGac-aAh-HOQBOMVjWKkaUg',
              );
            }),
          ],
        );
      },
    );
  }
}

Widget _error(BuildContext context) {
  return Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Text(
        'Could not load messages',
        style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: AppTheme.error),
        textAlign: TextAlign.center,
      ),
    ),
  );
}
