# 📱 Flutter → Firestore Integration Guide (SOS App)

This document explains how to connect your Flutter app with Firestore using your SOS system.

---

# 🎯 Purpose

This guide helps you:

- Connect UI screens to Firestore
- Read/write data properly
- Use real-time updates
- Keep logic clean with GetX

---

# 🧠 Core Idea

Your app follows:

UI → Controller (GetX) → Firestore → UI updates

---

# 📦 1. Dashboard (Main Screen)

### Fetch user data

Collection:
users/{userId}

### Use:
- name
- emergencyContacts
- activeSOSId

### Example:
- Show SOS button
- Show active SOS status

---

# 🚨 2. SOS Trigger (Sender)

### Write:

Collection:
sos_requests

### Action:
Create new SOS

### Data:
- senderId
- location
- status = SEARCHING

---

# 📡 3. Listen to SOS Updates

### Stream:

Collection:
sos_requests/{sosId}

### Use:
- status
- helper assigned

👉 Update UI in real-time

---

# 👥 4. Helper Side (Incoming Alert)

### Read:

Collection:
sos_requests

### Filter:
- nearby users

---

# ✋ Accept / Reject

### Write:

Collection:
sos_responses

---

# 💬 5. Chat System

### Read:

Collection:
sos_groups/{groupId}/messages

### Write:
- send message

---

# 🔔 6. Alert Page

### Read:

Collection:
sos_history

### Show:
- list of SOS
- status

---

# 📊 7. Alert Detail

### Read:
- sos_history
- sos_groups

---

# 👤 8. Profile

### Read/Write:

Collection:
users/{userId}

---

# ⚙️ 9. Best Practices

- Use StreamBuilder for real-time updates
- Use GetX controllers
- Keep Firestore calls inside controller
- Avoid heavy logic in UI

---

# 🚀 Example Flow

User presses SOS
→ Firestore write
→ Cloud Function triggers
→ UI listens to update
→ Helper accepts
→ Chat opens

---

# ✅ What This Helps You In

- Faster development
- Clean architecture
- Easy debugging
- Real-time UI updates
- Proper separation of logic

---

# 🎯 Final

This guide ensures your Flutter app works smoothly with Firestore and matches your SOS backend.
