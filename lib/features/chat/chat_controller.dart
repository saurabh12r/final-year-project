import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/widgets.dart';
import 'package:get/get.dart';

import '../../core/services/app_state_service.dart';
import '../../core/services/direct_chat_service.dart';
import '../../core/services/sos_chat_service.dart'
    show SosChatService, isSosChatReadOnly, normalizedSosChatStatus;

/// Which chat surface is shown (drives message streams + chrome).
enum ChatPresentationMode {
  initializing,
  direct,
  sosGroup,
  legacyGroup,
}

class ChatController extends GetxController {
  ChatController(this._appState);

  final AppStateService _appState;

  final input = TextEditingController();
  final scrollController = ScrollController();

  // --- Reactive state (use inside Obx only) ---

  final Rx<ChatPresentationMode> presentationMode = ChatPresentationMode.initializing.obs;

  final RxBool directChatReady = false.obs;

  final RxBool sosChatCanSend = true.obs;

  final RxInt sosParticipantCount = 0.obs;

  /// SOS banner + legacy "group" chrome (not direct 1:1).
  final RxBool showSosChrome = false.obs;

  final RxBool legacyGroupChatEnabled = true.obs;

  /// Aggregated: user may send a message (UI: enable send, don't rely on non-Rx getters in Obx).
  final RxBool canSendMessage = false.obs;

  /// SOS room: `resolved` / `closed` → read-only (synced from `sos_requests` + `chats/{sosId}.status`).
  final RxBool isChatClosed = false.obs;

  /// Normalized SOS lifecycle: `active` | `resolved` | `closed` (for banner copy).
  final RxString sosChatNormalizedStatus = 'active'.obs;

  String otherUserLabel = 'Contact';

  String? _groupId;
  String? _sosChatId;
  String? _directChatId;

  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _groupSub;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _sosChatDocSub;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _sosRequestSub;
  Worker? _activeSosWorker;

  FirebaseFirestore get _db => FirebaseFirestore.instance;
  FirebaseAuth get _auth => FirebaseAuth.instance;

  /// Direct Firestore chat id (`chats/{id}`), when [presentationMode] is [ChatPresentationMode.direct].
  String? get directChatId => _directChatId;

  /// SOS room id (`chats/{sosId}`), when [presentationMode] is [ChatPresentationMode.sosGroup].
  String? get sosChatId => _sosChatId;

  /// Legacy `sos_groups` document id.
  String? get legacyGroupId => _groupId;

  Stream<QuerySnapshot<Map<String, dynamic>>> legacyGroupMessagesStream() {
    final gid = _groupId;
    if (gid == null || gid.isEmpty) {
      return const Stream.empty();
    }
    return _db
        .collection('sos_groups')
        .doc(gid)
        .collection('messages')
        .orderBy('createdAt', descending: false)
        .limit(200)
        .snapshots();
  }

  @override
  void onInit() {
    super.onInit();
    _activeSosWorker = ever<ActiveSos?>(_appState.activeSos, (_) => _updateCanSendMessage());

    final raw = Get.arguments;
    if (raw is Map) {
      final otherName = raw['otherUserName'];
      if (otherName is String && otherName.trim().isNotEmpty) {
        otherUserLabel = otherName.trim();
      }

      final existingChatId = raw['chatId'] as String?;
      final otherUid = raw['otherUserId'] as String?;
      final hasDirectArgs = (existingChatId != null && existingChatId.isNotEmpty) ||
          (otherUid != null && otherUid.isNotEmpty);

      if (hasDirectArgs) {
        showSosChrome.value = false;
        if (existingChatId != null && existingChatId.isNotEmpty) {
          _modeDirect(existingChatId);
          return;
        }
        presentationMode.value = ChatPresentationMode.direct;
        unawaited(_ensureDirectChat(otherUid!));
        return;
      }

      final legacyGid = raw['groupId'] as String?;
      if (legacyGid != null && legacyGid.isNotEmpty) {
        _modeLegacyGroup(legacyGid);
        return;
      }

      final sid = raw['sosId'] as String?;
      if (sid != null && sid.isNotEmpty) {
        _modeSosGroup(sid);
        return;
      }
    }

    directChatReady.value = true;
    presentationMode.value = ChatPresentationMode.initializing;
    _updateCanSendMessage();
  }

  void _modeDirect(String chatId) {
    _directChatId = chatId;
    presentationMode.value = ChatPresentationMode.direct;
    directChatReady.value = true;
    _updateCanSendMessage();
  }

  void _modeLegacyGroup(String groupId) {
    _groupId = groupId;
    presentationMode.value = ChatPresentationMode.legacyGroup;
    showSosChrome.value = true;
    directChatReady.value = true;
    _attachGroupListener(groupId);
    _updateCanSendMessage();
  }

  void _modeSosGroup(String sosId) {
    _sosChatId = sosId;
    presentationMode.value = ChatPresentationMode.sosGroup;
    showSosChrome.value = true;
    directChatReady.value = true;
    isChatClosed.value = false;
    sosChatNormalizedStatus.value = 'active';
    _attachSosRequestStatusListener(sosId);
    _attachSosChatDocListener(sosId);
    _updateCanSendMessage();
  }

  void _attachSosRequestStatusListener(String sosId) {
    _sosRequestSub?.cancel();
    _sosRequestSub = _db.collection('sos_requests').doc(sosId).snapshots().listen(
      (snap) {
        if (!snap.exists || snap.data() == null) {
          sosChatNormalizedStatus.value = 'closed';
          isChatClosed.value = true;
          unawaited(_mergeChatStatusField(sosId, 'closed'));
          _updateCanSendMessage();
          return;
        }
        final raw = snap.data()!['status'] as String?;
        final norm = normalizedSosChatStatus(raw);
        sosChatNormalizedStatus.value = norm;
        isChatClosed.value = isSosChatReadOnly(norm);
        unawaited(_mergeChatStatusField(sosId, norm));
        _updateCanSendMessage();
      },
      onError: (Object e, StackTrace st) {
        debugPrint('sos_requests/$sosId listen (chat): $e\n$st');
      },
    );
  }

  Future<void> _mergeChatStatusField(String sosId, String normalizedStatus) async {
    try {
      await _db.collection('chats').doc(sosId).set(
            <String, dynamic>{'status': normalizedStatus},
            SetOptions(merge: true),
          );
    } catch (e, st) {
      debugPrint('merge chats/$sosId status: $e\n$st');
    }
  }

  Future<void> _ensureDirectChat(String otherUserId) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) {
      Get.snackbar('Chat', 'Not signed in.');
      directChatReady.value = true;
      _updateCanSendMessage();
      return;
    }
    try {
      _directChatId = await DirectChatService.instance.createOrOpenChat(uid, otherUserId);
    } catch (e, st) {
      debugPrint('createOrOpenChat: $e\n$st');
      Get.snackbar('Chat', 'Could not open chat.');
    } finally {
      directChatReady.value = true;
      _updateCanSendMessage();
    }
  }

  void _attachSosChatDocListener(String sosId) {
    _sosChatDocSub?.cancel();
    _sosChatDocSub = _db.collection('chats').doc(sosId).snapshots().listen(
      (snap) {
        final uid = _auth.currentUser?.uid;
        if (uid == null) {
          sosChatCanSend.value = false;
          sosParticipantCount.value = 0;
          _updateCanSendMessage();
          return;
        }
        if (!snap.exists || snap.data() == null) {
          sosChatCanSend.value = false;
          sosParticipantCount.value = 0;
          _updateCanSendMessage();
          return;
        }
        final p = snap.data()!['participants'];
        if (p is List) {
          final ids = p.map((e) => e.toString()).toList();
          sosParticipantCount.value = ids.length;
          sosChatCanSend.value = ids.contains(uid);
        } else {
          sosParticipantCount.value = 0;
          sosChatCanSend.value = false;
        }
        _updateCanSendMessage();
      },
      onError: (Object e, StackTrace st) {
        debugPrint('chats/$sosId listen error: $e\n$st');
      },
    );
  }

  void _attachGroupListener(String groupId) {
    _groupSub?.cancel();
    _groupSub = _db.collection('sos_groups').doc(groupId).snapshots().listen(
      (snap) {
        if (!snap.exists || snap.data() == null) {
          legacyGroupChatEnabled.value = false;
          _updateCanSendMessage();
          return;
        }
        final enabled = snap.data()!['chatEnabled'];
        legacyGroupChatEnabled.value = enabled == true;
        _updateCanSendMessage();
      },
      onError: (Object e, StackTrace st) {
        debugPrint('sos_groups/$groupId listen error: $e\n$st');
      },
    );
  }

  /// Legacy list scroll sync (StreamBuilder does not use [messages] obs).
  void _updateCanSendMessage() {
    switch (presentationMode.value) {
      case ChatPresentationMode.initializing:
        canSendMessage.value = false;
        return;
      case ChatPresentationMode.direct:
        final id = _directChatId;
        canSendMessage.value =
            directChatReady.value && id != null && id.isNotEmpty;
        return;
      case ChatPresentationMode.sosGroup:
        final sid = _sosChatId;
        canSendMessage.value = sid != null &&
            sid.isNotEmpty &&
            sosChatCanSend.value &&
            !isChatClosed.value;
        return;
      case ChatPresentationMode.legacyGroup:
        final completed = _appState.activeSos.value?.isCompleted == true;
        canSendMessage.value = !completed && legacyGroupChatEnabled.value;
        return;
    }
  }

  void _scrollToEnd() {
    if (!scrollController.hasClients) return;
    scrollController.animateTo(
      scrollController.position.maxScrollExtent,
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOut,
    );
  }

  @override
  void onClose() {
    _groupSub?.cancel();
    _sosChatDocSub?.cancel();
    _sosRequestSub?.cancel();
    _activeSosWorker?.dispose();
    input.dispose();
    scrollController.dispose();
    super.onClose();
  }

  Future<void> send() async {
    final text = input.text.trim();
    if (text.isEmpty) return;

    final uid = _auth.currentUser?.uid;
    if (uid == null) return;

    if (!canSendMessage.value) {
      Get.snackbar('Chat', 'Messaging is not available.');
      return;
    }

    if (presentationMode.value == ChatPresentationMode.sosGroup && isChatClosed.value) {
      Get.snackbar('Chat', 'This chat is read-only.');
      return;
    }

    switch (presentationMode.value) {
      case ChatPresentationMode.direct:
        final cid = _directChatId;
        if (cid == null || cid.isEmpty) return;
        try {
          await DirectChatService.instance.sendMessage(
            chatId: cid,
            text: text,
            senderId: uid,
          );
          input.clear();
        } catch (e, st) {
          debugPrint('send direct message failed: $e\n$st');
          Get.snackbar('Chat', 'Could not send message.');
        }
        return;
      case ChatPresentationMode.sosGroup:
        final sid = _sosChatId;
        if (sid == null || sid.isEmpty) return;
        try {
          await SosChatService.instance.sendMessage(sosId: sid, text: text, senderId: uid);
          input.clear();
        } catch (e, st) {
          debugPrint('send SOS chat message failed: $e\n$st');
          Get.snackbar('Chat', 'Could not send message.');
        }
        return;
      case ChatPresentationMode.legacyGroup:
        final gid = _groupId;
        if (gid == null || gid.isEmpty) return;
        try {
          await _db.collection('sos_groups').doc(gid).collection('messages').add(<String, dynamic>{
            'senderId': uid,
            'message': text,
            'createdAt': FieldValue.serverTimestamp(),
          });
          input.clear();
          Future<void>.delayed(const Duration(milliseconds: 10), _scrollToEnd);
        } catch (e, st) {
          debugPrint('send message failed: $e\n$st');
          Get.snackbar('Chat', 'Could not send message.');
        }
        return;
      case ChatPresentationMode.initializing:
        return;
    }
  }
}
