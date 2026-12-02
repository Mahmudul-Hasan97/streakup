import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../models/app_user.dart';
import '../models/cheer.dart';
import '../models/friendship.dart';
import '../repositories/friend_repository.dart';
import '../utils/friend_errors.dart';
import '../utils/leaderboard_utils.dart';
import '../utils/network_errors.dart';
import '../utils/validators.dart';
import '../utils/write_utils.dart';

/// Result of a write action, so the screen can show a SnackBar.
class ActionResult {
  final bool success;
  final String message;
  const ActionResult.ok(this.message) : success = true;
  const ActionResult.error(this.message) : success = false;
}

/// Outcome of searching a username in "Add a friend".
enum LookupStatus {
  found, // exists, a request can be sent
  notFound,
  isSelf,
  alreadyFriends,
  requestSent, // I already sent a request
  error, // invalid input or network problem, see message
}

class UserLookup {
  final LookupStatus status;
  final String username; // lowercase, without "@"
  final String message; // only used for LookupStatus.error
  const UserLookup(this.status, this.username, [this.message = '']);

  /// True when "Send request" should be enabled.
  bool get canSend => status == LookupStatus.found;
}

/// Friend requests, friends list, weekly leaderboard and cheers.
/// Widgets use this class and never call Firestore directly.
///
/// It depends on the signed-in user, so main.dart registers it with a
/// ChangeNotifierProxyProvider that calls [updateSession]. On logout (uid
/// becomes null) every stream is cancelled and all state is cleared.
class FriendProvider extends ChangeNotifier {
  FriendProvider(this._repo);

  final FriendRepository _repo;

  String? _uid;
  AppUser? _me;
  bool _disposed = false;

  StreamSubscription<List<Friendship>>? _friendshipsSub;
  StreamSubscription<List<Cheer>>? _cheersSub;
  // One live profile stream per friend / incoming requester.
  final Map<String, StreamSubscription<AppUser?>> _profileSubs = {};

  List<Friendship> _friendships = [];
  List<Cheer> _cheers = [];
  // uid -> profile. A null value means "missing or not readable".
  final Map<String, AppUser?> _profiles = {};
  // Usernames I searched this session, to label requests I sent
  // (security rules do not let me read a pending receiver's profile).
  final Map<String, String> _knownUsernames = {};

  bool _friendshipsLoaded = false;
  bool _cheersLoaded = false;
  String? _loadError;
  bool _isOffline = false; // set by a stream error, cleared by the next snapshot

  bool _sending = false;
  bool _searching = false;
  final Set<String> _busyUids = {}; // uids with a write in progress
  int _friendshipLimit = FriendRepository.pageSize;
  int _cheerLimit = FriendRepository.pageSize;
  String? _lateError; // a queued write the server refused later

  // ---------- Read-only state for the screen ----------

  bool get isLoading => _uid != null && !_friendshipsLoaded;
  String? get loadError => _loadError;

  /// True while a stream reports no connection; the screen shows OfflineBanner.
  bool get isOffline => _isOffline;

  /// True while a friend request is being sent — disable the button.
  bool get isSending => _sending;

  /// True while a username search is running — disable the search button.
  bool get isSearching => _searching;

  /// True while accept / decline / unfriend / cheer runs for [uid].
  bool isBusyWith(String uid) => _busyUids.contains(uid);

  /// Requests other people sent me (I can accept or decline).
  List<Friendship> get incomingRequests => _friendships
      .where((f) => f.isPending && f.requestedBy != _uid)
      .toList();

  /// Requests I sent that are still waiting.
  List<Friendship> get outgoingRequests => _friendships
      .where((f) => f.isPending && f.requestedBy == _uid)
      .toList();

  /// uids of my accepted friends.
  List<String> get friendIds => _friendships
      .where((f) => f.isAccepted)
      .map((f) => f.otherUserId(_uid ?? ''))
      .where((id) => id.isNotEmpty)
      .toList();

  /// Profile of another user, or null (show "Unknown user").
  AppUser? profileOf(String uid) => _profiles[uid];

  /// Name to show for [uid]; "Unknown user" if the profile is missing.
  String nameOf(String uid) {
    final name = _profiles[uid]?.name;
    return name == null || name.isEmpty ? AppUser.unknownName : name;
  }

  /// "@username" if known, else an empty string.
  String usernameOf(String uid) {
    final username = _profiles[uid]?.username ?? _knownUsernames[uid] ?? '';
    return username.isEmpty ? '' : '@$username';
  }

  /// Me plus my friends, ranked by this week's score.
  List<LeaderboardEntry> get leaderboard {
    final me = _me;
    if (me == null) return const [];
    final friends = <AppUser>[];
    for (final id in friendIds) {
      final profile = _profiles[id];
      // Friends whose profile is gone cannot be ranked.
      if (profile != null) friends.add(profile);
    }
    return buildLeaderboard(me: me, friends: friends);
  }

  bool get hasFriends => friendIds.isNotEmpty;

  /// Cheers I received (newest first; one page at a time).
  List<Cheer> get cheers => _cheers;
  bool get cheersLoaded => _cheersLoaded;
  bool get cheerCountIsCapped => canLoadMoreCheers;

  /// True when the last page was full, so there may be more.
  bool get canLoadMoreFriendships => _friendships.length >= _friendshipLimit;
  bool get canLoadMoreCheers => _cheers.length >= _cheerLimit;

  /// Error from a write that already looked finished (it was queued offline).
  /// Show it in a dismissible bar and call [clearLateError] on close.
  String? get lateError => _lateError;

  void clearLateError() {
    if (_lateError == null) return;
    _lateError = null;
    _notify();
  }

  /// "Load more" for friends and requests (+30). A second tap before the new
  /// page arrives is ignored.
  void loadMoreFriendships() {
    final uid = _uid;
    if (uid == null || !canLoadMoreFriendships) return;
    _friendshipLimit += FriendRepository.pageSize;
    _friendshipsSub?.cancel();
    _listenFriendships(uid);
  }

  /// "Load more" for cheers (+30).
  void loadMoreCheers() {
    final uid = _uid;
    if (uid == null || !canLoadMoreCheers) return;
    _cheerLimit += FriendRepository.pageSize;
    _cheersSub?.cancel();
    _listenCheers(uid);
  }

  // ---------- Session ----------

  /// Called by the ProxyProvider whenever AuthProvider changes.
  void updateSession(String? uid, AppUser? profile) {
    if (uid != _uid) {
      _stopListening();
      _clearState();
      _uid = uid;
      if (uid != null) _startListening(uid);
    }
    // Update my own profile (name, weekly score) for the leaderboard.
    if (_me != profile) {
      _me = profile;
      // Never notify during a widget build.
      scheduleMicrotask(_notify);
    }
  }

  void _startListening(String uid) {
    _listenFriendships(uid);
    _listenCheers(uid);
  }

  void _listenFriendships(String uid) {
    _friendshipsSub =
        _repo.friendshipsStream(uid, limit: _friendshipLimit).listen(
      (friendships) {
        _friendships = friendships;
        _friendshipsLoaded = true;
        _loadError = null;
        _isOffline = false;
        _syncProfileStreams();
        _notify();
      },
      onError: (Object e) {
        _friendshipsLoaded = true;
        _loadError = friendErrorMessage(e);
        if (isOfflineError(e)) _isOffline = true;
        _notify();
      },
    );
  }

  void _listenCheers(String uid) {
    _cheersSub = _repo.cheersStream(uid, limit: _cheerLimit).listen(
      (cheers) {
        _cheers = cheers;
        _cheersLoaded = true;
        _isOffline = false;
        _notify();
      },
      onError: (Object e) {
        // The cheer count is optional; do not block the whole screen.
        _cheersLoaded = true;
        if (isOfflineError(e)) _isOffline = true;
        _notify();
      },
    );
  }

  /// Keeps exactly one profile stream per friend and per incoming requester.
  /// Streams for people who are no longer friends are cancelled.
  void _syncProfileStreams() {
    final wanted = <String>{
      ...friendIds,
      ...incomingRequests.map((f) => f.requestedBy),
    }..remove('');

    for (final uid in _profileSubs.keys.toList()) {
      if (!wanted.contains(uid)) {
        _profileSubs.remove(uid)?.cancel();
        _profiles.remove(uid);
      }
    }
    for (final uid in wanted) {
      if (_profileSubs.containsKey(uid)) continue;
      _profileSubs[uid] = _repo.userStream(uid).listen(
        (profile) {
          _profiles[uid] = profile;
          _notify();
        },
        onError: (Object e) {
          // Missing or no longer allowed (e.g. just unfriended).
          _profiles[uid] = null;
          if (isOfflineError(e)) _isOffline = true;
          _notify();
        },
      );
    }
  }

  void _stopListening() {
    _friendshipsSub?.cancel();
    _friendshipsSub = null;
    _cheersSub?.cancel();
    _cheersSub = null;
    for (final sub in _profileSubs.values) {
      sub.cancel();
    }
    _profileSubs.clear();
  }

  void _clearState() {
    _friendships = [];
    _cheers = [];
    _profiles.clear();
    _knownUsernames.clear();
    _friendshipsLoaded = false;
    _cheersLoaded = false;
    _loadError = null;
    _isOffline = false;
    _sending = false;
    _searching = false;
    _busyUids.clear();
    _friendshipLimit = FriendRepository.pageSize;
    _cheerLimit = FriendRepository.pageSize;
    _lateError = null;
  }

  // ---------- Actions ----------

  /// Looks up one username (exact match) and says what the UI may offer.
  /// Never throws: problems come back as [LookupStatus.error].
  Future<UserLookup> lookupUsername(String input) async {
    final clean = normalizeUsername(input.replaceFirst('@', ''));
    final invalid = validateUsername(clean);
    if (invalid != null) return UserLookup(LookupStatus.error, clean, invalid);
    if (_searching) {
      return UserLookup(LookupStatus.error, clean, 'Please wait...');
    }
    final myUid = _uid;
    if (myUid == null) {
      return UserLookup(LookupStatus.error, clean, 'You are signed out.');
    }
    if (clean == _me?.username) return UserLookup(LookupStatus.isSelf, clean);

    _searching = true;
    _notify();
    try {
      final targetUid = await _repo.lookupUsername(clean);
      if (_uid != myUid) {
        return UserLookup(LookupStatus.error, clean, 'You are signed out.');
      }
      if (targetUid == null) return UserLookup(LookupStatus.notFound, clean);
      if (targetUid == myUid) return UserLookup(LookupStatus.isSelf, clean);
      _knownUsernames[targetUid] = clean;
      for (final f in _friendships) {
        if (f.otherUserId(myUid) != targetUid) continue;
        if (f.isAccepted) return UserLookup(LookupStatus.alreadyFriends, clean);
        if (f.isPending && f.requestedBy == myUid) {
          return UserLookup(LookupStatus.requestSent, clean);
        }
      }
      // Includes "they already asked me": sending then auto-accepts.
      return UserLookup(LookupStatus.found, clean);
    } catch (e) {
      return UserLookup(LookupStatus.error, clean, friendErrorMessage(e));
    } finally {
      _searching = false;
      _notify();
    }
  }

  /// Sends a friend request by username. Ignored while one is in progress.
  Future<ActionResult> sendRequest(String username) async {
    final uid = _uid;
    final me = _me;
    if (_sending) return const ActionResult.error('Please wait...');
    if (uid == null || me == null) {
      return const ActionResult.error('Your profile is not loaded yet.');
    }
    _sending = true;
    _notify();
    try {
      final sent = await _repo.sendRequest(
        myUid: uid,
        myUsername: me.username,
        username: username,
      );
      _knownUsernames[sent.targetUid] = username.trim().toLowerCase();
      return sent.result == SendRequestResult.autoAccepted
          ? const ActionResult.ok('They had already asked you. You are now friends!')
          : const ActionResult.ok('Friend request sent.');
    } catch (e) {
      return ActionResult.error(friendErrorMessage(e));
    } finally {
      _sending = false;
      _notify();
    }
  }

  Future<ActionResult> acceptRequest(String otherUid) {
    return _runFor(otherUid, 'You are now friends.',
        (uid) => _repo.acceptRequest(uid, otherUid));
  }

  /// Declines an incoming request or cancels one I sent.
  Future<ActionResult> declineRequest(String otherUid) {
    return _runFor(otherUid, 'Request removed.',
        (uid) => _repo.removeFriendship(uid, otherUid));
  }

  /// Unfriends: deletes the friendship, so both sides lose access.
  Future<ActionResult> unfriend(String otherUid) {
    return _runFor(otherUid, 'Friend removed.',
        (uid) => _repo.removeFriendship(uid, otherUid));
  }

  Future<ActionResult> sendCheer(String friendUid, String emoji) {
    final name = _me?.name ?? '';
    return _runFor(friendUid, 'Cheer sent!', (uid) {
      return _repo.sendCheer(
        fromUid: uid,
        fromName: name.isEmpty ? AppUser.unknownName : name,
        toUid: friendUid,
        emoji: emoji,
      );
    });
  }

  /// Runs a write for one person with a busy flag, so a double tap is ignored.
  Future<ActionResult> _runFor(
    String otherUid,
    String successMessage,
    Future<void> Function(String myUid) action,
  ) async {
    final uid = _uid;
    if (uid == null) return const ActionResult.error('You are signed out.');
    if (_busyUids.contains(otherUid)) {
      return const ActionResult.error('Please wait...');
    }
    _busyUids.add(otherUid);
    _notify();
    try {
      // Offline the write is queued locally: do not wait for the server.
      await settleWrite(action(uid), onLateError: (e) {
        if (_uid != uid) return; // logged out meanwhile
        _lateError = friendErrorMessage(e);
        _notify();
      });
      return ActionResult.ok(successMessage);
    } catch (e) {
      return ActionResult.error(friendErrorMessage(e));
    } finally {
      _busyUids.remove(otherUid);
      _notify();
    }
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _stopListening();
    super.dispose();
  }
}
