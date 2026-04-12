import 'dart:convert';

/// Normalized SOS data from FCM / local notification payload (supports `sos_id` + `sosId`).
class SosIncomingPayload {
  const SosIncomingPayload({
    required this.sosId,
    this.senderId,
    this.lat,
    this.lng,
    this.senderName,
  });

  final String sosId;
  final String? senderId;
  final double? lat;
  final double? lng;
  final String? senderName;

  static SosIncomingPayload? tryParse(Map<String, dynamic> raw) {
    final id = raw['sosId'] ?? raw['sos_id'];
    if (id == null) return null;
    final s = id.toString().trim();
    if (s.isEmpty) return null;

    final sid = raw['senderId'] ?? raw['sender_id'];
    return SosIncomingPayload(
      sosId: s,
      senderId: sid != null && sid.toString().isNotEmpty ? sid.toString() : null,
      lat: _parseDouble(raw['lat'] ?? raw['latitude']),
      lng: _parseDouble(raw['lng'] ?? raw['longitude']),
      senderName: _parseString(raw['sender_name'] ?? raw['senderName']),
    );
  }

  static double? _parseDouble(dynamic v) {
    if (v == null) return null;
    if (v is num) return v.toDouble();
    if (v is String) return double.tryParse(v);
    return null;
  }

  static String? _parseString(dynamic v) {
    if (v == null) return null;
    final s = v.toString().trim();
    return s.isEmpty ? null : s;
  }

  /// Arguments for [AppRoutes.alertIncoming] / [Get.toNamed].
  Map<String, dynamic> toRouteArguments() {
    final m = <String, dynamic>{'sosId': sosId};
    if (senderId != null) m['senderId'] = senderId;
    if (lat != null) m['lat'] = lat;
    if (lng != null) m['lng'] = lng;
    return m;
  }

  /// JSON for [NotificationResponse.payload] (full SOS context).
  String toPayloadJson() => jsonEncode(<String, dynamic>{
        'sosId': sosId,
        if (senderId != null) 'senderId': senderId,
        if (lat != null) 'lat': lat,
        if (lng != null) 'lng': lng,
        if (senderName != null) 'sender_name': senderName,
      });

  static SosIncomingPayload? fromPayloadJson(String? json) {
    if (json == null || json.isEmpty) return null;
    try {
      final m = jsonDecode(json);
      if (m is! Map) return null;
      return tryParse(Map<String, dynamic>.from(m));
    } catch (_) {
      return null;
    }
  }
}
