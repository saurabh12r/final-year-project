# ☁️ SOS Emergency App – Cloud Functions Architecture (Final)

This document describes the **Cloud Functions architecture** for the SOS Emergency App.

It implements:
- Batch-based SOS matching
- Controlled FCM notifications
- Response handling
- Group creation (chat)
- Timeout handling
- Chat expiry

---

# 🔹 Overview

- Runtime: Firebase Cloud Functions (TypeScript)
- Trigger Types:
  - Firestore triggers
  - Scheduled functions
- Notifications: Firebase Cloud Messaging (FCM)

---

# 🧠 Core Concept

The system uses a **batch-based matching strategy**:

- Send SOS to 3 users at a time
- Wait for response (15–20 sec)
- If no response → next batch
- Stop immediately on first ACCEPT

---

# 📦 Functions Overview

- onSOSCreated
- sendSOSNotification
- onSOSResponse
- handleBatchTimeout
- onGroupCreated
- lockChatAfterExpiry

---

# 1️⃣ onSOSCreated

Trigger:
Firestore → sos_requests/{sosId} (onCreate)

Logic:
1. Get sender location
2. Fetch nearby users
3. Filter:
   - isAvailable == true
   - activeSOSId == null
4. Sort by distance
5. Select top 10 users
6. Save:
   - candidateQueue
   - batchSize = 3
   - currentBatchIndex = 0
7. Send FCM to first batch (3 users)
8. Create notification entries

---

# 2️⃣ sendSOSNotification

Reusable helper function

Purpose:
Send FCM notification to a user

Payload:
{
  "type": "SOS_REQUEST",
  "sosId": "...",
  "senderId": "...",
  "lat": "...",
  "lng": "...",
  "actions": ["ACCEPT", "DECLINE"]
}

---

# 3️⃣ onSOSResponse

Trigger:
Firestore → sos_responses/{responseId}

---

## ✅ ACCEPT FLOW

- Use Firestore transaction
- Update sos_requests:
  - status = ACTIVE
  - primaryHelperId = userId
- Create sos_group
- Add sender + helper
- STOP all further notifications

---

## ❌ DECLINE / TIMEOUT FLOW

- Update notification status
- Wait for batch completion or timeout
- Do NOT immediately send next user

---

# 4️⃣ handleBatchTimeout

Trigger:
Scheduled function (every 1 minute or shorter)

Logic:
1. Find SOS where:
   - status = SEARCHING
2. Check if current batch expired (15–20 sec)
3. If no ACCEPT:
   - Move to next batch
   - Send next batch users
4. If no users left:
   - status = FAILED

---

# 5️⃣ onGroupCreated

Trigger:
Firestore → sos_groups/{groupId}

Logic:
- Set expiresAt = createdAt + 6 hours
- Prepare chat lifecycle

---

# 6️⃣ lockChatAfterExpiry

Trigger:
Scheduled function

Logic:
1. Find expired groups
2. Set:
   - chatEnabled = false
   - lockedAt = now

---

# ⏱️ Timeout Rules

- Batch timeout: 15–20 seconds
- Response timeout: auto TIMEOUT record
- Chat expiry: 6 hours

---

# 🔐 Safety & Validation

- Only first ACCEPT is valid
- Late responses ignored
- Duplicate notifications prevented
- Only Cloud Functions update SOS state

---

# 🔁 System Flow

SOS Created
→ Batch 1 notified
→ Wait for response

If ACCEPT:
→ Create group → start chat

If no response:
→ Next batch

Repeat until:
→ ACCEPT or FAILED

---

# ⚙️ Performance Considerations

- Limit user queries (avoid full collection scan)
- Use geo-based filtering
- Avoid large arrays in documents
- Use subcollections for tracking

---

# 📊 Logging & Debugging

- Use notification_logs collection
- Add logs in each function:
  - SOS created
  - Notification sent
  - Response received
  - Batch advanced

---

# ✅ Status

This architecture is:

- Production-ready
- Scalable
- Efficient (no spam)
- Real-world aligned (Uber-like logic)
- Clean and maintainable

