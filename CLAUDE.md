# StreakUp (P04) — Project rules for Claude Code

Course: IUB CSE464 Section 1 — Flutter Project. Group of 3. Deadline: 30 November 2026.
App: habit tracker with daily check-ins, streak counting, a heat-map calendar and a friends leaderboard.

Follow EVERYTHING in this file. If a request would break a rule here, say so instead of doing it.
Do not add features, packages, collections or fields that are not listed here without asking first.

## Tech stack (fixed by the teacher)
- Flutter (Dart). Firebase Authentication (email + password only). Cloud Firestore.
- Packages allowed: `firebase_core`, `firebase_auth`, `cloud_firestore`, `provider`, `material_ui`.
  Ask before adding any other package. NEVER add a heat-map / calendar / chart package.
- Material import: use `import 'package:material_ui/material_ui.dart';`
  (`package:flutter/material.dart` is deprecated in this Flutter version).
- Firebase project: `streakup-eac4d`. Config is in `lib/firebase_options.dart` (generated, do not edit).
- Dev target: web. Run with `flutter run -d web-server --web-port 8080` and open http://localhost:8080.
  Android is also configured; the app must work on both.

## Architecture rules (teacher's shared rules — mandatory)
1. Passwords are handled ONLY by Firebase Auth. Never store a password or credential in Firestore.
2. State management: Provider (`ChangeNotifier`), one provider per feature area:
   - `AuthProvider`: session and profile.
   - `HabitProvider`: habits stream, create/edit/archive, today's due list.
   - `CheckInProvider`: log stream for a habit, check in or undo, streak and completion calculations.
   - `FriendProvider`: requests, friends list, leaderboard stream, cheers.
3. Widgets NEVER call Firestore or FirebaseAuth directly.
   Flow is always: Widget -> Provider -> Repository/Service class -> Firebase.
4. Real-time: at least two live Firestore streams (`snapshots()`). Every StreamSubscription must be
   cancelled on logout and in `dispose()`, and provider state must be cleared on logout.
5. Time: always write timestamps with `FieldValue.serverTimestamp()`, never the phone's clock.
   (Exception allowed by the brief: the local date key like `2026-10-10` used as the log doc ID.)
6. Navigation: bottom navigation bar with 4 sections (Today, Habits, Friends, Profile),
   plus a login/register flow guarded by auth state.
7. Security rules: we write and test Firestore security rules for our own collections
   (file `firestore.rules`).

## Folder structure
```
lib/
  main.dart                 # Firebase init, MultiProvider, AuthGate
  firebase_options.dart     # generated
  models/                   # plain Dart classes with fromDoc/toMap
  repositories/             # ONLY place that touches FirebaseAuth / FirebaseFirestore
  providers/                # ChangeNotifiers
  screens/                  # auth/, today/, habits/, friends/, profile/, home_shell.dart
  widgets/                  # heat_map_calendar.dart, progress_ring.dart, habit_card.dart ...
  utils/                    # date_utils.dart, streak_utils.dart, validators.dart
test/                       # unit tests (streak logic, date keys)
firestore.rules
```

## Firestore data model (MUST match exactly — field names and paths)
```
/users/{userId}
  name: string
  username: string            // unique, lowercase
  email: string
  createdAt: timestamp
  weeklyScore: number         // denormalized for the leaderboard
  weekKey: string             // e.g. 2026-W41, resets the score when changed
  totalCheckIns: number
  longestStreak: number

/usernames/{username}         // reserves usernames (doc ID = username)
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

/friendships/{pairId}         // sorted uidA_uidB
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
- Username uniqueness is enforced with a transaction on `/usernames`.
- The sorted pair ID makes duplicate friendships impossible.

## Features
Account
- Register and log in (name, email, password). Short unique username chosen at registration.

Today tab
- Habits due today as tappable cards with a check animation; progress ring "3 of 5 done".
- Each card shows the current streak ("7 days").

Habits tab
- Create and edit habits: name, icon, colour, schedule (every day, or chosen weekdays),
  optional daily target count (e.g. 8 glasses).
- Archive a habit (hidden but history kept) or delete it with confirmation.
- Habit detail: current streak, best streak, completion rate, heat-map calendar for the last 3 months.

Friends tab
- Search a user by username and send a friend request; accept or decline incoming requests.
- Friends list with each friend's weekly completion score.
- Weekly leaderboard (you and your friends, ranked by completed habit check-ins this week).
- Send a "cheer" (a small emoji) to a friend; the receiver sees a cheer count.

Profile tab
- Total check-ins, longest streak overall, logout.

Stretch goals (only after everything above works): daily reminder card (no push notifications),
badges for 7/30/100-day streaks, weekly summary screen.

## P04 expectations
- Streaks are calculated correctly across days off for habits with a weekday schedule
  (a skipped non-scheduled day does not break the streak).
- Check-ins are stored per habit per day (doc ID = dateKey), so one tap cannot create two check-ins
  for the same day.
- The heat-map calendar is a CUSTOM widget built by us (CustomPainter or plain widgets), not a package.
- Custom progress widgets (progress ring) built by us.

## P04 edge cases (all must be handled)
- Day boundary: a check-in at 11:59 PM vs 12:01 AM counts for the right date
  (local date key such as 2026-10-10, computed on the phone).
- User changes the phone date or time zone: do not allow checking in for future dates;
  allow only today (and optionally yesterday).
- Habit schedule edited after history exists: past streaks stay valid.
- Undo a check-in by mistake: allowed for today only; streak recalculates.
- Friend request sent twice, to oneself, or to someone who already requested you (auto-accept): handled.
- Unfriending: both sides lose access to each other's scores.
- Friend leaderboard with 0 friends: friendly empty state with a call to action.
- Habit with a numeric target: a partial count (5 of 8) is saved but does not count as done
  until the target is reached.
- Deleting a habit also removes its logs (batched delete in chunks).

## Shared edge-case checklist (teacher — every group)
- Loading, empty and error states on every screen that reads data.
- Double-tap on any button that writes data (disable the button while saving).
- Form validation: empty fields, trailing spaces (trim), invalid email, short password, over-long text.
- Poor or lost internet: show a clear message; Firestore offline cache must not crash the UI.
- A user deleted or a document missing while another screen still references it
  (show "Unknown user", never crash).
- Logging out while a stream is open (cancel listeners, clear provider state).
- Two people changing the same record at the same moment (use transactions where the brief says so:
  username reservation, check-in, friend request/auto-accept).
- Lists that grow large: paginate or limit (e.g. `limit(30)` plus "Load more").
- Users trying to read or write data that is not theirs: blocked by security rules, not only by the UI.

## How to work in this repo
- Work on ONE feature per request. Keep changes small and explain what you changed.
- After changes run `flutter analyze` and fix all errors and warnings before finishing.
- Put pure logic (date keys, streak calculation) in `lib/utils/` and cover it with unit tests in `test/`;
  run `flutter test`.
- Use clear names and short comments. Keep code readable — every group member must be able to explain it.
- Do not commit or push; the group members commit their own work.
