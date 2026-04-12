import 'package:cloud_firestore/cloud_firestore.dart';

/// Normalizes `sos_requests.status` to chat lifecycle: `active` | `resolved` | `closed`.
/// Unknown values default to [defaultUnknownToActive] when true (safer for empty/null).
String normalizedSosChatStatus(String? sosRequestStatus, {bool defaultUnknownToActive = true}) {
  final s = sosRequestStatus?.trim().toUpperCase() ?? '';
  if (s.isEmpty) return defaultUnknownToActive ? 'active' : 'closed';
  switch (s) {
    case 'SEARCHING':
    case 'ACTIVE':
      return 'active';
    case 'COMPLETED':
      return 'resolved';
    case 'FAILED':
    case 'CANCELLED':
      return 'closed';
    default:
      return defaultUnknownToActive ? 'active' : 'closed';
  }
}

bool isSosChatReadOnly(String normalizedStatus) =>
    normalizedStatus == 'resolved' || normalizedStatus == 'closed';

/// Group chat for one SOS: `chats/{sosId}` with `messages` subcollection.
/// Distinct from 1:1 [DirectChatService] chats (deterministic `user_user` ids).
class SosChatService {
  SosChatService._();

  static final SosChatService instance = SosChatService._();

  final FirebaseFirestore _db = FirebaseFirestore.instance;

  /// Creates `chats/{sosId}` if missing (merge). Call when `sos_requests/{sosId}` is created.
  Future<void> createChatForSos({
    required String sosId,
    required String senderId,
  }) async {
    await _db.collection('chats').doc(sosId).set(<String, dynamic>{
      'participants': <String>[senderId],
      'status': 'active',
      'createdAt': FieldValue.serverTimestamp(),
      'lastMessage': '',
      'lastTimestamp': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  /// Call when a helper accepts the SOS (adds them to the shared chat).
  Future<void> addParticipant({
    required String sosId,
    required String userId,
  }) async {
    await _db.collection('chats').doc(sosId).set(<String, dynamic>{
      'participants': FieldValue.arrayUnion(<String>[userId]),
    }, SetOptions(merge: true));
  }

  /// Newest first — use with [ListView.builder] `reverse: true`.
  Stream<QuerySnapshot<Map<String, dynamic>>> messagesStream(String sosId) {
    return _db
        .collection('chats')
        .doc(sosId)
        .collection('messages')
        .orderBy('timestamp', descending: true)
        .limit(200)
        .snapshots();
  }

  Future<void> sendMessage({
    required String sosId,
    required String text,
    required String senderId,
  }) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;

    final req = await _db.collection('sos_requests').doc(sosId).get();
    final norm = normalizedSosChatStatus(req.data()?['status'] as String?);
    if (isSosChatReadOnly(norm)) {
      return;
    }

    final chatRef = _db.collection('chats').doc(sosId);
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
