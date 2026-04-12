import 'package:cloud_firestore/cloud_firestore.dart';

/// 1:1 chats under `chats/{chatId}/messages` — deterministic [chatId], no Cloud Functions.
class DirectChatService {
  DirectChatService._();

  static final DirectChatService instance = DirectChatService._();

  final FirebaseFirestore _db = FirebaseFirestore.instance;

  /// Deterministic id: sorted user ids joined with `_` (no duplicates for the same pair).
  String chatIdForParticipants(String userA, String userB) {
    final a = userA.trim();
    final b = userB.trim();
    if (a.isEmpty || b.isEmpty) {
      throw ArgumentError('user ids must be non-empty');
    }
    if (a == b) {
      throw ArgumentError('userA and userB must differ');
    }
    final sorted = <String>[a, b]..sort();
    return '${sorted[0]}_${sorted[1]}';
  }

  /// Creates `chats/{chatId}` if missing (merge), then returns [chatId].
  Future<String> createOrOpenChat(String user1Id, String user2Id) async {
    final chatId = chatIdForParticipants(user1Id, user2Id);
    final sorted = <String>[user1Id.trim(), user2Id.trim()]..sort();
    await _db.collection('chats').doc(chatId).set(<String, dynamic>{
      'participants': sorted,
      'createdAt': FieldValue.serverTimestamp(),
      'lastMessage': '',
      'lastTimestamp': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    return chatId;
  }

  /// Real-time messages, newest first (use with [ListView.reverse] = true).
  Stream<QuerySnapshot<Map<String, dynamic>>> messagesStream(String chatId) {
    return _db
        .collection('chats')
        .doc(chatId)
        .collection('messages')
        .orderBy('timestamp', descending: true)
        .snapshots();
  }

  /// Writes message doc and updates chat summary. Chat doc must already exist ([createOrOpenChat]).
  Future<void> sendMessage({
    required String chatId,
    required String text,
    required String senderId,
  }) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;

    final chatRef = _db.collection('chats').doc(chatId);
    final msgRef = chatRef.collection('messages').doc();

    final batch = _db.batch();
    batch.set(msgRef, <String, dynamic>{
      'text': trimmed,
      'senderId': senderId,
      'timestamp': FieldValue.serverTimestamp(),
    });
    batch.set(
      chatRef,
      <String, dynamic>{
        'lastMessage': trimmed,
        'lastTimestamp': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );
    await batch.commit();
  }
}

/// Opens or creates `chats/{chatId}` (merge) and returns the deterministic [chatId].
Future<String> createOrOpenChat(String user1Id, String user2Id) {
  return DirectChatService.instance.createOrOpenChat(user1Id, user2Id);
}
