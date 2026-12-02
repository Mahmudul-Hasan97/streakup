import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/app_user.dart';
import '../models/cheer.dart';
import '../models/friendship.dart';
import '../utils/friend_errors.dart';
import '../utils/validators.dart';

/// What happened when a friend request was sent.
enum SendRequestResult { sent, autoAccepted }

/// The ONLY place the Friends feature talks to Firestore.
class FriendRepository {
  FriendRepository({FirebaseFirestore? firestore})
      : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  /// Lists load this many documents at a time ("Load more" adds another page).
  static const int pageSize = 30;

  CollectionReference<Map<String, dynamic>> get _users =>
      _db.collection('users');
  CollectionReference<Map<String, dynamic>> get _usernames =>
      _db.collection('usernames');
  CollectionReference<Map<String, dynamic>> get _friendships =>
      _db.collection('friendships');

  // ---------- Live streams ----------

  /// All my friendships (pending and accepted).
  /// Security rules require the arrayContains filter.
  Stream<List<Friendship>> friendshipsStream(String myUid,
      {int limit = pageSize}) {
    return _friendships
        .where('userIds', arrayContains: myUid)
        .limit(limit)
        .snapshots()
        .map((snap) => snap.docs.map(Friendship.fromDoc).toList());
  }

  /// Live profile of another user. Emits null if the document is missing.
  /// Errors with permission-denied once we are no longer allowed to read it
  /// (for example after unfriending).
  Stream<AppUser?> userStream(String uid) {
    return _users
        .doc(uid)
        .snapshots()
        .map((doc) => doc.exists ? AppUser.fromDoc(doc) : null);
  }

  /// Cheers I received, newest first.
  Stream<List<Cheer>> cheersStream(String myUid, {int limit = pageSize}) {
    return _users
        .doc(myUid)
        .collection('cheers')
        .orderBy('createdAt', descending: true)
        .limit(limit)
        .snapshots()
        .map((snap) => snap.docs.map(Cheer.fromDoc).toList());
  }

  // ---------- Friend requests ----------

  /// Finds a uid from a username via /usernames/{username}. Null if unknown.
  Future<String?> findUserId(String username) async {
    final doc = await _usernames.doc(normalizeUsername(username)).get();
    final uid = doc.data()?['userId'];
    return uid is String && uid.isNotEmpty ? uid : null;
  }

  /// Exact-match username lookup for the "Add a friend" search.
  /// Reads only /usernames/{username} (rules do not allow listing it or
  /// reading a non-friend's profile). Returns the owner's uid, or null.
  Future<String?> lookupUsername(String username) => findUserId(username);

  /// Sends a friend request to [username].
  /// Runs in a transaction so two people sending at the same moment cannot
  /// create two documents, and handles:
  ///  - to yourself            -> FriendException(selfRequest)
  ///  - already friends        -> FriendException(alreadyFriends)
  ///  - already sent by me     -> FriendException(alreadySent)
  ///  - they already asked me  -> auto-accept
  /// Returns the target's uid (so the UI can remember who it was) and result.
  Future<({String targetUid, SendRequestResult result})> sendRequest({
    required String myUid,
    required String myUsername,
    required String username,
  }) async {
    final clean = normalizeUsername(username);
    if (validateUsername(clean) != null) {
      throw const FriendException(FriendFailure.invalidUsername);
    }
    if (clean == myUsername) {
      throw const FriendException(FriendFailure.selfRequest);
    }

    final targetUid = await findUserId(clean);
    if (targetUid == null) {
      throw const FriendException(FriendFailure.userNotFound);
    }
    if (targetUid == myUid) {
      throw const FriendException(FriendFailure.selfRequest);
    }

    final pairId = Friendship.pairIdFor(myUid, targetUid);
    final ref = _friendships.doc(pairId);

    final result = await _db.runTransaction<SendRequestResult>((tx) async {
      final snap = await tx.get(ref);
      if (snap.exists) {
        final existing = Friendship.fromDoc(snap);
        if (existing.isAccepted) {
          throw const FriendException(FriendFailure.alreadyFriends);
        }
        if (existing.requestedBy == myUid) {
          throw const FriendException(FriendFailure.alreadySent);
        }
        // They already asked me: accepting is what both people want.
        tx.update(ref, {'status': Friendship.statusAccepted});
        return SendRequestResult.autoAccepted;
      }
      tx.set(
        ref,
        Friendship(
          id: pairId,
          userIds: [myUid, targetUid]..sort(),
          requestedBy: myUid,
        ).toMap(), // createdAt = FieldValue.serverTimestamp()
      );
      return SendRequestResult.sent;
    });
    return (targetUid: targetUid, result: result);
  }

  /// Accepts a request someone sent me (pending -> accepted).
  Future<void> acceptRequest(String myUid, String otherUid) {
    return _friendships
        .doc(Friendship.pairIdFor(myUid, otherUid))
        .update({'status': Friendship.statusAccepted});
  }

  /// Declines a request, cancels one I sent, or unfriends.
  /// Deleting the document removes both sides' access to each other's scores.
  Future<void> removeFriendship(String myUid, String otherUid) {
    return _friendships.doc(Friendship.pairIdFor(myUid, otherUid)).delete();
  }

  // ---------- Cheers ----------

  /// Sends a small emoji to a friend: /users/{toUid}/cheers/{auto id}.
  Future<void> sendCheer({
    required String fromUid,
    required String fromName,
    required String toUid,
    required String emoji,
  }) {
    final cheer = Cheer(
      id: '',
      fromUserId: fromUid,
      fromName: fromName,
      emoji: emoji,
    );
    return _users.doc(toUid).collection('cheers').add(cheer.toMap());
  }
}
