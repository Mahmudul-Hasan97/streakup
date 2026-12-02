# StreakUp — Habit Streak Tracker with Friends

**IUB CSE464, Section 1 — Flutter Project** · Project ID **P04**

StreakUp is a habit tracker built with Flutter and Firebase. Users check in on their daily habits,
build streaks that survive scheduled days off, review their progress on a custom heat-map calendar,
and compete with friends on a weekly leaderboard while sending each other emoji cheers.

---

## Group members

| Name | Student ID | GitHub | Main contribution |
|------|------------|--------|-------------------|
| Mahmudul Hasan | 2020709 | [@Mahmudul-Hasan97](https://github.com/Mahmudul-Hasan97) | Project setup, Firebase, authentication, navigation, profile, Firestore security rules, date/streak utilities |
| Jannatul Ferdous Suzane | 2331428 | [@JannatulFerdous24](https://github.com/JannatulFerdous24) | Habits and check-ins, Today tab, habit detail, custom heat-map and progress ring, design system and UI redesign |
| Farzina Rahman Badhan | 2220089 | [@badhanrahman](https://github.com/badhanrahman) | Friends: username search, friend requests, weekly leaderboard, cheers |

---

## Features

### Account
- Register with name, email, password and a short unique username (3–15 characters, `a-z`, `0-9`, `_`).
- Log in with email and password; an auth gate shows the login flow or the app depending on the session.
- Logout from the Profile tab.

### Today
- Habits scheduled for today shown as tappable cards with an animated check button.
- Habits with a daily target (e.g. 8 glasses) get − / + buttons and a mini progress bar (`5 / 8`).
- Each card shows the habit's current streak.
- Custom progress ring: "X of Y done" for today.
- The due list refreshes automatically when the day changes or the app returns to the foreground.

### Habits
- Create and edit habits: name, icon, colour, schedule (every day or chosen weekdays), daily target (1–100).
- Archive / unarchive a habit (hidden, history kept) — archived habits are in a collapsible section.
- Delete a habit with a confirmation dialog (its logs are deleted too).
- Habit detail: current streak, best streak, completion rate and a heat-map calendar of the last 13 weeks (91 days).

### Friends
- Search a user by exact username and send a friend request.
- Accept or decline incoming requests; cancel requests you sent.
- Friends list with each friend's weekly score; unfriend.
- Weekly leaderboard (you + friends) with a top-3 podium; ties share a rank.
- Send a cheer (emoji) to a friend; received cheers are shown with a count and the latest emojis.

### Profile
- Name, username and email.
- Total check-ins, longest streak overall and cheers received.
- Logout.

---

## Tech stack

| Area | Choice |
|------|--------|
| Language / framework | Dart, Flutter |
| UI | `material_ui` |
| State management | `provider` (`ChangeNotifier`) |
| Authentication | Firebase Authentication — email + password only |
| Database | Cloud Firestore (with offline cache) |
| Firebase project | `streakup-eac4d` |
| Platforms | Web (Chrome) and Android |

The heat-map calendar ([lib/widgets/heat_map_calendar.dart](lib/widgets/heat_map_calendar.dart)) and the
progress ring ([lib/widgets/progress_ring.dart](lib/widgets/progress_ring.dart), `CustomPainter`) are
**custom widgets** — no chart, calendar or heat-map package is used.

---

## Architecture

```
Widget  ->  Provider (ChangeNotifier)  ->  Repository  ->  Firebase (Auth / Firestore)
```

Widgets never call Firebase directly. Repositories in `lib/repositories/` are the only classes that
touch `FirebaseAuth` or `FirebaseFirestore`. Pure logic (date keys, streaks, leaderboard ranking,
validation) lives in `lib/utils/` and is unit-tested.

### Providers

| Provider | Responsibility |
|----------|----------------|
| `AuthProvider` | Auth session, live profile of the signed-in user, register / login / logout, busy and error state |
| `HabitProvider` | Live habits stream (paged), create / edit / archive / delete, active vs. archived lists, today's due list |
| `CheckInProvider` | Live today-log per due habit, live log history of the opened habit (heat map), check in / +1 / −1 / undo, streak and completion-rate stats |
| `FriendProvider` | Friendships stream (requests + friends), live friend profiles, cheers stream, send / accept / decline / unfriend, leaderboard, cheers |

`HabitProvider`, `CheckInProvider` and `FriendProvider` are registered as proxy providers that depend on
`AuthProvider`, so they restart or clear themselves whenever the signed-in user changes.

### Real-time streams (`snapshots()`)

| Repository | Stream | Firestore query |
|------------|--------|-----------------|
| `AuthRepository` | `userStream` | `/users/{uid}` |
| `HabitRepository` | `habitsStream` | `/users/{uid}/habits` ordered by `createdAt`, `limit(30)` |
| `CheckInRepository` | `logStream` | `/users/{uid}/habits/{habitId}/logs/{todayKey}` |
| `CheckInRepository` | `logsSinceStream` | logs with doc ID ≥ the heat-map start date |
| `FriendRepository` | `friendshipsStream` | `/friendships` where `userIds` array-contains me, `limit(30)` |
| `FriendRepository` | `userStream` | `/users/{friendUid}` (one per friend / requester) |
| `FriendRepository` | `cheersStream` | `/users/{uid}/cheers` newest first, `limit(30)` |

Every `StreamSubscription` is cancelled in the provider's `dispose()` and on logout / user switch,
and all provider state is cleared at the same time. `AuthProvider.logout()` cancels its profile
listener *before* signing out, so no listener fires for a user who is already gone.

### Folder structure

```
lib/
  main.dart              # Firebase init, MultiProvider, AuthGate
  firebase_options.dart  # generated by FlutterFire
  models/                # AppUser, Habit, HabitLog, Friendship, Cheer (fromDoc / toMap)
  repositories/          # auth, habit, check_in, friend — the only Firebase access
  providers/             # AuthProvider, HabitProvider, CheckInProvider, FriendProvider
  screens/               # auth/, today/, habits/, friends/, profile/, home_shell.dart
  theme/                 # app_theme.dart (light + dark)
  widgets/               # heat_map_calendar, progress_ring, habit_card, state_views, ...
  utils/                 # date_utils, streak_utils, validators, leaderboard_utils, ...
test/                    # unit tests for the utils
firestore.rules
FIRESTORE_RULES_TESTS.md
```

---

## Firestore data model

```
/users/{userId}
  name: string
  username: string            // unique, lowercase
  email: string
  createdAt: timestamp
  weeklyScore: number         // denormalized for the leaderboard
  weekKey: string             // e.g. 2026-W41 (ISO week); score resets when it changes
  totalCheckIns: number
  longestStreak: number

/usernames/{username}         // doc ID = username, reserves it
  userId: string

/users/{userId}/habits/{habitId}
  name: string
  icon: string
  colorHex: string
  scheduleDays: array<number> // 1 = Monday ... 7 = Sunday
  dailyTarget: number         // 1 for simple habits
  currentStreak: number
  bestStreak: number
  archived: bool
  createdAt: timestamp

/users/{userId}/habits/{habitId}/logs/{dateKey}   // dateKey = 2026-10-10
  count: number
  done: bool
  updatedAt: timestamp

/friendships/{pairId}         // sorted "uidA_uidB"
  userIds: array<string>
  requestedBy: string
  status: string              // pending | accepted
  createdAt: timestamp

/users/{userId}/cheers/{cheerId}
  fromUserId: string
  fromName: string
  emoji: string
  createdAt: timestamp
```

All timestamps are written with `FieldValue.serverTimestamp()`. The only value taken from the phone is
the local date key used as the log document ID. Passwords are handled only by Firebase Auth and are
never stored in Firestore.

---

## How the key requirements are handled

### Streaks and check-ins

| Requirement | How it works |
|-------------|--------------|
| **Streaks across days off** | `computeStreaks()` in [streak_utils.dart](lib/utils/streak_utils.dart) walks every day from the habit's creation to today. A done day adds 1; a missed *scheduled* day resets to 0; non-scheduled days are skipped and never break the streak. Today not done yet is ignored. |
| **Schedule edited after history exists** | A done log always counts even on a weekday that is no longer scheduled, and `bestStreak` never goes below its stored value. |
| **Stale streak after a missed day** | Once per day per habit, the stored `currentStreak` is recalculated in the background and corrected. |
| **One log per day** | Logs use the date key (`2026-10-10`) as document ID, so a habit can have only one log per day. Every change runs in a Firestore **transaction** that also updates the habit's streaks and the user's totals. |
| **Day boundary** | `dateKey()` in [date_utils.dart](lib/utils/date_utils.dart) uses the phone's **local** date, so 11:59 PM and 12:01 AM land on different days. `addDays()` uses calendar arithmetic so daylight-saving changes never skip a day. |
| **No future dates** | Check-in methods take no date — they always use today's local key. The security rules additionally reject a log whose date is later than "today" in the furthest-ahead time zone (UTC+14). |
| **Undo — today only** | Undo / −1 apply only to today's log. At count 0 the log is deleted and streaks and totals are recalculated in the same transaction. |
| **Numeric targets** | A partial count (5 of 8) is saved but `done` is only true when `count >= dailyTarget`; counts are clamped to 0…target. The rules enforce `done == (count >= dailyTarget)`. |
| **Weekly score** | `weekKey` is an ISO week key; a stored score from an older week counts as 0 on the leaderboard and is reset on the next check-in. |
| **Deleting a habit** | Logs are read from the server and deleted in **batches of 400**, then the habit document is deleted. |

### Accounts and friends

| Requirement | How it works |
|-------------|--------------|
| **Unique usernames** | Registration reserves `/usernames/{username}` and creates `/users/{uid}` in one **transaction**. If the name is taken, the new Auth account is deleted again so the email can be reused. |
| **Duplicate friendships** | The friendship document ID is the sorted pair `uidA_uidB`, so only one can exist per pair. |
| **Request sent twice** | Rejected with "request already sent". |
| **Request to yourself** | Rejected (checked by username and by uid). |
| **Already friends** | Rejected with "already friends". |
| **They already requested you** | The send-request **transaction** auto-accepts the existing request. |
| **Unfriending** | Deletes the friendship document; security rules then deny both users access to each other's profile and scores immediately. |
| **0 friends** | The leaderboard shows a friendly empty state with only you on the podium and a "Find a friend" call to action. |

### Shared checklist

| Item | How it works |
|------|--------------|
| **Loading / empty / error states** | Shared `LoadingView`, `EmptyState` and `ErrorView` widgets (with retry) on every screen that reads data. |
| **Double taps** | Providers track busy / saving flags per action or per habit; buttons are disabled while a write runs and a second call is ignored. |
| **Form validation** | [validators.dart](lib/utils/validators.dart): empty fields, trimming, email format, password length (6–128, no leading/trailing spaces), max lengths for name (50), email (100), habit name (40), daily target 1–100, at least one weekday. |
| **Offline** | Stream errors are classified as network errors and an `OfflineBanner` is shown on Today, Habits, Habit detail, Friends and Profile. Writes wait a short time for the server and are otherwise left queued in the offline cache, so spinners never hang; a later server rejection is shown as a dismissible error. |
| **Missing user / document** | Missing or unreadable profiles show **"Unknown user"**; a habit deleted on another device is handled without crashing. |
| **Concurrent edits** | Transactions for username reservation, check-ins and friend requests / auto-accept. |
| **Large lists** | Habits, friendships and cheers use `limit(30)` with a **Load more** button. |
| **Data that is not yours** | Blocked by Firestore security rules, not only by the UI (see below). |

---

## Security rules

[firestore.rules](firestore.rules) denies everything by default and allows only:

- **`/users/{userId}`** — read by the owner, an accepted friend, or the receiver of a pending request from that user. Created only together with the matching `/usernames` doc. `username`, `email` and `createdAt` can never change; counters must be non-negative. No deletes.
- **`/usernames/{username}`** — single-document `get` for signed-in users (no listing). Create once, by its owner, with a valid username; never updated or deleted.
- **`/users/{userId}/habits/**` and `logs`** — owner only. Field types, lengths and ranges are validated, `createdAt` / `updatedAt` must equal server time, log IDs must be valid date keys, future dates are rejected, and `done` must match the target.
- **`/friendships/{pairId}`** — only the two members can read; create only a sorted, pending request sent by yourself to an existing user; only the receiver can change `pending` → `accepted`; either member can delete (decline / cancel / unfriend).
- **`/users/{userId}/cheers`** — read by the owner; created only by an accepted friend in their own name; never edited or deleted.

The manual Rules Playground test checklist is in **[FIRESTORE_RULES_TESTS.md](FIRESTORE_RULES_TESTS.md)**.

---

## Getting started

**Prerequisites:** Flutter SDK (Dart `^3.14.0`), Chrome, Android Studio with an emulator, and the
Firebase CLI (only to deploy rules).

```bash
# 1. Clone and install packages
git clone <repository-url>
cd streakup
flutter pub get

# 2a. Run on Chrome
flutter run -d chrome
#     or as a web server, then open http://localhost:8080
flutter run -d web-server --web-port 8080

# 2b. Run on an Android emulator (start the emulator first)
flutter devices
flutter run -d <emulator-id>

# 3. Static analysis and unit tests
flutter analyze
flutter test

# 4. Release APK (output: build/app/outputs/flutter-apk/app-release.apk)
flutter build apk --release

# 5. Deploy the Firestore security rules
firebase deploy --only firestore:rules --project streakup-eac4d
```

The Firebase configuration (`lib/firebase_options.dart` and `android/app/google-services.json`) is
already included for project `streakup-eac4d`.

### Unit tests

`test/` covers date keys and ISO week keys, streak calculation, check-in logic (clamping, done
deltas, user stats), heat-map day states, leaderboard ranking, validators, error messages, initials,
habit formatting and the offline-safe write helper.

---

## Stretch goals (not yet done)

- Daily reminder card (in-app, no push notifications)
- Badges for 7 / 30 / 100-day streaks
- Weekly summary screen
