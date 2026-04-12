import 'sos_incoming_payload.dart';

/// FCM data-only routing: require `type == sos_request` when `type` is present; otherwise accept legacy payloads with `sos_id` / `sosId`.
bool isSosFcmDataMessage(Map<String, dynamic> data) {
  final type = data['type']?.toString().trim();
  if (type != null && type.isNotEmpty && type != 'sos_request') {
    return false;
  }
  return SosIncomingPayload.tryParse(data) != null;
}
