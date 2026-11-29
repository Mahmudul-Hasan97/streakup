# Firestore rules — manual test checklist (Rules Playground)

How to run: Firebase Console → project `streakup-eac4d` → Firestore Database → **Rules** tab →
paste/publish `firestore.rules` (or deploy with
`firebase deploy --only firestore:rules --project streakup-eac4d`) → open **Rules Playground**.

For each row: pick the operation, enter the path, tick **Authenticated** and set the
**Firebase UID** (and the **document data** for writes), then click **Run**.

## Test setup (create these docs once in the Data tab)

Use three test UIDs. They must be sorted alphabetically in this order: `aaa` < `bbb` < `ccc`.

| Doc | Data |
|-----|------|
| `/users/aaa` | name `Alice`, username `alice`, email `a@x.com`, weekKey `2026-W48`, weeklyScore 0, totalCheckIns 0, longestStreak 0, createdAt (timestamp) |
| `/users/bbb` | same fields, name `Bob`, username `bob` |
| `/users/ccc` | same fields, name `Carol`, username `carol` |
| `/usernames/alice` | userId `aaa` |
| `/friendships/aaa_bbb` | userIds `["aaa","bbb"]`, requestedBy `aaa`, status `accepted`, createdAt (timestamp) |
| `/friendships/bbb_ccc` | userIds `["bbb","ccc"]`, requestedBy `ccc`, status `pending`, createdAt (timestamp) |
| `/users/aaa/habits/h1` | name `Water`, icon `water`, colorHex `#2196F3`, scheduleDays `[1,2,3,4,5,6,7]`, dailyTarget 8, currentStreak 0, bestStreak 0, archived false, createdAt (timestamp) |

In the Playground, type `request.time` for timestamp fields when you build write data
(or use the "server timestamp" type where available).

## 1. Users

| # | Auth UID | Operation | Path | Expected |
|---|----------|-----------|------|----------|
| U1 | (not signed in) | get | `/users/aaa` | ❌ Deny |
| U2 | `aaa` | get | `/users/aaa` | ✅ Allow (owner) |
| U3 | `bbb` | get | `/users/aaa` | ✅ Allow (accepted friend) |
| U4 | `bbb` | get | `/users/ccc` | ✅ Allow (receiver of a pending request sees who sent it) |
| U4b | `ccc` | get | `/users/bbb` | ❌ Deny (sender of a pending request can't read the receiver yet) |
| U4c | Accept: `bbb` updates `/friendships/bbb_ccc` status → `accepted`, then `ccc` | get | `/users/bbb` | ✅ Allow (now accepted friends). **Set status back to `pending` afterwards.** |
| U5 | `ccc` | get | `/users/aaa` | ❌ Deny (no friendship) |
| U6 | `aaa` | update | `/users/aaa`: change `weeklyScore` to 3 | ✅ Allow |
| U7 | `aaa` | update | `/users/aaa`: change `username` to `bob` | ❌ Deny (username is locked) |
| U8 | `aaa` | update | `/users/aaa`: set `weeklyScore` to -1 | ❌ Deny |
| U9 | `aaa` | update | `/users/aaa`: add field `password` | ❌ Deny (unknown field) |
| U10 | `bbb` | update | `/users/aaa` (any change) | ❌ Deny (not owner) |
| U11 | `aaa` | delete | `/users/aaa` | ❌ Deny |
| U12 | Unfriend: delete `/friendships/aaa_bbb`, then `bbb` | get | `/users/aaa` | ❌ Deny (access revoked). **Re-create the friendship afterwards.** |

## 2. Usernames

| # | Auth UID | Operation | Path / data | Expected |
|---|----------|-----------|-------------|----------|
| N1 | (not signed in) | get | `/usernames/alice` | ❌ Deny |
| N2 | `ccc` | get | `/usernames/alice` | ✅ Allow |
| N3 | `ccc` | get | `/usernames/nobody` (missing) | ✅ Allow (availability check) |
| N4 | `ccc` | create | `/usernames/zed` with `{userId: "aaa"}` | ❌ Deny (not own uid) |
| N5 | `ccc` | create | `/usernames/zed` with `{userId: "ccc"}` (profile says `carol`) | ❌ Deny (profile username must match) |
| N6 | `aaa` | update | `/usernames/alice` | ❌ Deny |
| N7 | `aaa` | delete | `/usernames/alice` | ❌ Deny |

The happy-path create (profile and username together in one transaction) can't be run in the
Playground, which tests one write at a time. Test it by **registering a new account in the app**.
It must succeed, and registering again with the same username must show "username taken".

## 3. Habits and logs

| # | Auth UID | Operation | Path / data | Expected |
|---|----------|-----------|-------------|----------|
| H1 | `aaa` | get | `/users/aaa/habits/h1` | ✅ Allow |
| H2 | `bbb` | get | `/users/aaa/habits/h1` | ❌ Deny (friends see only profile/scores) |
| H3 | `aaa` | create | `/users/aaa/habits/h2` valid data, createdAt = `request.time` | ✅ Allow |
| H4 | `aaa` | create | same but `scheduleDays: [0, 8]` | ❌ Deny |
| H5 | `aaa` | create | same but `dailyTarget: 0` | ❌ Deny |
| H6 | `aaa` | create | same but name of 41+ chars | ❌ Deny |
| H7 | `aaa` | update | `/users/aaa/habits/h1`: change `createdAt` | ❌ Deny |
| H8 | `bbb` | create | `/users/aaa/habits/x` | ❌ Deny |
| H9 | `aaa` | delete | `/users/aaa/habits/h1` | ✅ Allow |
| L1 | `aaa` | create | `/users/aaa/habits/h1/logs/<today>` `{count: 8, done: true, updatedAt: request.time}` | ✅ Allow |
| L2 | `aaa` | create | `.../logs/<today>` `{count: 5, done: true, ...}` | ❌ Deny (5 of 8 is not done) |
| L3 | `aaa` | create | `.../logs/<today>` `{count: 5, done: false, ...}` | ✅ Allow (partial count saved) |
| L4 | `aaa` | create | `.../logs/<today + 2 days>` | ❌ Deny (future date) |
| L5 | `aaa` | create | `.../logs/<yesterday>` | ✅ Allow |
| L6 | `aaa` | create | `.../logs/10-10-2026` (wrong format) | ❌ Deny |
| L7 | `aaa` | create | `/users/aaa/habits/missing/logs/<today>` | ❌ Deny (habit missing) |
| L8 | `aaa` | create | `.../logs/<today>` with `updatedAt` = a fixed past timestamp | ❌ Deny (server time only) |
| L9 | `bbb` | get | `/users/aaa/habits/h1/logs/<today>` | ❌ Deny |
| L10 | `aaa` | delete | `.../logs/<today>` | ✅ Allow (undo / habit delete) |

## 4. Friendships

| # | Auth UID | Operation | Path / data | Expected |
|---|----------|-----------|-------------|----------|
| F1 | `aaa` | get | `/friendships/aaa_bbb` | ✅ Allow |
| F2 | `ccc` | get | `/friendships/aaa_bbb` | ❌ Deny (not a member) |
| F3 | `aaa` | get | `/friendships/aaa_ccc` (missing) | ✅ Allow (needed by the send-request transaction) |
| F4 | `aaa` | create | `/friendships/aaa_ccc` `{userIds:["aaa","ccc"], requestedBy:"aaa", status:"pending", createdAt: request.time}` | ✅ Allow |
| F5 | `aaa` | create | `/friendships/ccc_aaa` with `userIds:["ccc","aaa"]` | ❌ Deny (not sorted) |
| F6 | `aaa` | create | `/friendships/aaa_aaa` with `userIds:["aaa","aaa"]` | ❌ Deny (request to yourself) |
| F7 | `aaa` | create | `/friendships/aaa_ccc` with `status:"accepted"` | ❌ Deny (must start pending) |
| F8 | `aaa` | create | `/friendships/aaa_ccc` with `requestedBy:"ccc"` | ❌ Deny |
| F9 | `aaa` | create | `/friendships/bbb_ccc` (someone else's pair) | ❌ Deny |
| F10 | `aaa` | create | `/friendships/aaa_zzz` (user `zzz` doesn't exist) | ❌ Deny |
| F11 | `aaa` | create | `/friendships/aaa_bbb` (already exists, so this is an update) | ❌ Deny (sending twice) |
| F12 | `bbb` | update | `/friendships/bbb_ccc`: status → `accepted` | ✅ Allow (receiver accepts / auto-accept) |
| F13 | `ccc` | update | `/friendships/bbb_ccc`: status → `accepted` | ❌ Deny (sender can't accept own request) |
| F14 | `bbb` | update | `/friendships/bbb_ccc`: change `requestedBy` | ❌ Deny |
| F15 | `bbb` | delete | `/friendships/bbb_ccc` | ✅ Allow (decline) |
| F16 | `aaa` | delete | `/friendships/aaa_bbb` | ✅ Allow (unfriend) |
| F17 | `ccc` | delete | `/friendships/aaa_bbb` | ❌ Deny |

For the list query (`where userIds array-contains <myUid>`): open the Friends tab in the app.
It must load without a "permission denied" error.

## 5. Cheers

| # | Auth UID | Operation | Path / data | Expected |
|---|----------|-----------|-------------|----------|
| C1 | `bbb` | create | `/users/aaa/cheers/c1` `{fromUserId:"bbb", fromName:"Bob", emoji:"🔥", createdAt: request.time}` | ✅ Allow (accepted friend) |
| C2 | `bbb` | create | same but `fromUserId:"ccc"` | ❌ Deny (impersonation) |
| C3 | `ccc` | create | `/users/bbb/cheers/c1` (pending only) | ❌ Deny |
| C4 | `ccc` | create | `/users/aaa/cheers/c1` (not friends) | ❌ Deny |
| C5 | `bbb` | create | C1 data plus an extra field | ❌ Deny |
| C6 | `aaa` | get | `/users/aaa/cheers/c1` | ✅ Allow |
| C7 | `bbb` | get | `/users/aaa/cheers/c1` | ❌ Deny |
| C8 | `aaa` | update / delete | `/users/aaa/cheers/c1` | ❌ Deny |

## 6. Anything else

| # | Auth UID | Operation | Path | Expected |
|---|----------|-----------|------|----------|
| X1 | `aaa` | get / create | `/randomCollection/doc` | ❌ Deny (default deny) |
