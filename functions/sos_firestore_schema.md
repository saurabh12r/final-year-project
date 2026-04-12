# 🚨 SOS Emergency App – Firestore Schema (Final)

This document defines the **final Firestore database schema** for the SOS Emergency Application.

The system supports:

- SOS triggering  
- Batch-based nearby user matching  
- FCM notifications  
- Temporary group chat  
- SOS history tracking  
- Notification logging  
- Automatic chat expiry  

---

# 🔹 Overview

- **Frontend:** Flutter  
- **Backend:** Firebase Firestore  
- **Logic:** Firebase Cloud Functions  
- **Notifications:** Firebase Cloud Messaging (FCM)  
- **Matching Strategy:** Batch-based (3 users at a time)  
- **Chat Duration:** 6 hours (auto-locked)  

---

# 📁 Collections Overview

- users  
- sos_requests  
- sos_responses  
- sos_groups  
- sos_history  
- notification_logs  

---

# 📁 1. users

users/{userId}

{
  "name": "Saurabh",
  "phone": "+91XXXXXXXXXX",
  "email": "user@email.com",
  "fcmToken": "token",
  "isAvailable": true,
  "activeSOSId": null,
  "location": {
    "lat": 18.5204,
    "lng": 73.8567,
    "geoPoint": "GeoPoint",
    "updatedAt": "Timestamp"
  },
  "emergencyContacts": [],
  "createdAt": "Timestamp"
}

---

# 📁 2. sos_requests

sos_requests/{sosId}

{
  "senderId": "user_1",
  "status": "SEARCHING | ACTIVE | FAILED | COMPLETED",
  "lat": 18.5204,
  "lng": 73.8567,
  "candidateQueue": [],
  "currentBatchIndex": 0,
  "batchSize": 3,
  "primaryHelperId": null,
  "createdAt": "Timestamp",
  "resolvedAt": null
}

---

# 📁 3. notifications

sos_requests/{sosId}/notifications/{userId}

{
  "status": "NOTIFIED | ACCEPTED | DECLINED | TIMEOUT",
  "notifiedAt": "Timestamp",
  "respondedAt": "Timestamp",
  "batchIndex": 0
}

---

# 📁 4. sos_responses

sos_responses/{responseId}

{
  "sosId": "sos_123",
  "userId": "user_5",
  "response": "ACCEPTED | DECLINED | TIMEOUT",
  "createdAt": "Timestamp"
}

---

# 📁 5. sos_groups

sos_groups/{groupId}

{
  "sosId": "sos_123",
  "senderId": "user_1",
  "helperId": "user_5",
  "members": ["user_1", "user_5"],
  "chatEnabled": true,
  "createdAt": "Timestamp",
  "expiresAt": "Timestamp",
  "lockedAt": null
}

---

# 📁 6. messages

sos_groups/{groupId}/messages/{messageId}

{
  "senderId": "user_5",
  "message": "I am nearby",
  "createdAt": "Timestamp"
}

---

# 📁 7. sos_history

sos_history/{historyId}

{
  "sosId": "sos_123",
  "senderId": "user_1",
  "helperId": "user_5",
  "type": "SENT | RECEIVED",
  "status": "COMPLETED | FAILED",
  "senderLocation": {
    "lat": 18.5204,
    "lng": 73.8567
  },
  "helperLocation": {
    "lat": 18.5300,
    "lng": 73.8600
  },
  "requestedAt": "Timestamp",
  "acceptedAt": "Timestamp",
  "resolvedAt": "Timestamp"
}

---

# 📁 8. notification_logs

notification_logs/{logId}

{
  "sosId": "sos_123",
  "receiverId": "user_5",
  "type": "SOS_REQUEST | CHAT | UPDATE",
  "status": "SENT | DELIVERED | FAILED",
  "batchIndex": 0,
  "createdAt": "Timestamp"
}

---

# 🔁 System Flow

SOS Created → sos_requests → batch notifications → responses → sos_group → chat → history → lock

---

# ✅ Status

Production-ready, scalable, UI-aligned
