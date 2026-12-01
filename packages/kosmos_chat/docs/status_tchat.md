# Status System (kosmos_chat)

## Overview

The status system tracks and displays real-time user presence in chat conversations, similar to WhatsApp. It uses **Firebase Realtime Database** for low-latency updates.

When a user opens a chat page, their status is set to `online`. When they leave the page or the app goes to background, it is set to `offline`. Typing and audio recording are tracked as transient statuses.

---

## Status Types

| Status | Meaning | Chat List Display | Message View Display |
|--------|---------|-------------------|----------------------|
| `offline` | User not on chat page or app in background | Nothing | "Last seen at HH:mm" |
| `online` | User is viewing the chat page | Nothing | "Online" |
| `typing` | User is typing a message | "Typing..." | "Typing..." |
| `audioRec` | User is recording a voice message | "Recording..." | "Recording..." |
| `multipleOnline` | Multiple users online (groups only) | Nothing | "X online" |

---

## Firebase Realtime Database Structure

```
tchat/
  status/
    {tchatId}/
      {userId}/
        status: "online" | "offline" | "typing" | "audioRec"
        lastUpdate: 1710925000000  (UTC milliseconds since epoch)
```

---

## Architecture

### StatusController (`lib/backend/controller/status_controller.dart`)

Static class that writes status to Firebase RTDB.

- `setStatus(tchatId, status)` - Writes the current user's status with a timestamp.
- Handles errors internally via `try/catch` (silent failure, logged with `printExcept`).
- Returns early if the user is not authenticated (null guard).

### StatusProvider (`lib/backend/provider/status.dart`)

Riverpod `ChangeNotifier` that listens to the `tchat/status` RTDB node.

- `init()` - Starts the Firebase `onValue` stream listener on the entire `tchat/status` node. Called once when the chat list page loads via `TchatListProvider.init()`.
- `getTchatingStatus(tchatId, [isGroup])` - Returns the most relevant status for a tchat, excluding the current user.
- `dispose()` - Cancels the Firebase stream subscription.

**Key design decisions:**
- The listener callback is **synchronous** (not async) to prevent race conditions between consecutive `onValue` events.
- The status list is rebuilt **atomically** on each event (new list replaces old one) rather than mutating in-place.
- The provider has **no dependency on `tchatListProvider`** — it stores all statuses from the DB and lets consumers filter by tchat ID.
- Stream errors are caught via `onError` callback and data parsing errors via `try/catch`.

### Status Priority (for display)

When multiple users have different statuses, the display priority is:

```
typing > audioRec > multipleOnline > online > offline
```

---

## Lifecycle Management

### Page Enter/Leave (`lib/frontend/widget/message_view.dart`)

The `MessageViewWidget` implements `WidgetsBindingObserver` to track both page navigation and app lifecycle:

| Event | Status Set | Trigger |
|-------|------------|---------|
| `initState` | `online` | User opens the chat page |
| `dispose` | `offline` | User navigates away from the chat page |
| `didChangeAppLifecycleState(resumed)` | `online` | App comes back to foreground |
| `didChangeAppLifecycleState(paused/inactive/detached)` | `offline` | App goes to background |

This ensures WhatsApp-like behavior: leaving the page (not the app) correctly sets the user as offline.

### Typing & Audio (`lib/frontend/widget/components/bottom_message_bar.dart`)

| Action | Status Set |
|--------|------------|
| Text field has content | `typing` |
| Text field is empty | `online` |
| Text field has content but user is blocked (1-to-1) | `offline` |
| Long press on mic button | `audioRec` |
| Release mic button | `online` |

---

## Error Handling

| Component | Strategy |
|-----------|----------|
| `StatusController.setStatus` | `try/catch` with `printExcept`, silent failure |
| `StatusProvider` stream | `onError` callback with `printExcept` |
| `StatusProvider` data parsing | `try/catch` around snapshot parsing |
| Callers (message_view, bottom_bar) | Fire-and-forget (no `await`), UI never blocked |

All status operations are designed to fail silently. A failed status update should never crash the app or block the user from sending messages.

---

## "Last Seen" Formatting

The `chatStatus(DateTime date)` function formats the last update timestamp:

- **Today**: `"Online today at 14:30"`
- **Yesterday**: `"Online yesterday at 10:00"`
- **Older**: `"Online on 15/03/2026"`

Uses i18n translation keys: `package.tchat.online-today-at`, `package.tchat.online-yesterday-at`, `package.tchat.online-at`.
