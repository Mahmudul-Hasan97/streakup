import 'package:cloud_firestore/cloud_firestore.dart';

import 'model_utils.dart';

/// A friendship or friend request: /friendships/{pairId}
/// pairId is the two uids sorted and joined with "_", so the same pair
/// can never have two friendship documents.
class Friendship {
  final String id; // = doc ID = pairId
  final List<String> userIds;
  final String requestedBy;
  final String status; // pending | accepted
  final DateTime? createdAt;

  const Friendship({
    required this.id,
    required this.userIds,
    required this.requestedBy,
    this.status = statusPending,
    this.createdAt,
  });

  static const String statusPending = 'pending';
  static const String statusAccepted = 'accepted';

  bool get isPending => status == statusPending;
  bool get isAccepted => status == statusAccepted;

  /// Builds the sorted pair ID, e.g. pairIdFor('b', 'a') == 'a_b'.
  static String pairIdFor(String uidA, String uidB) {
    final ids = [uidA, uidB]..sort();
    return '${ids[0]}_${ids[1]}';
  }

  /// The uid of the other person in this friendship.
  String otherUserId(String myUid) =>
      userIds.firstWhere((id) => id != myUid, orElse: () => '');

  factory Friendship.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? const <String, dynamic>{};
    final rawIds = data['userIds'];
    return Friendship(
      id: doc.id,
      userIds: rawIds is List ? rawIds.whereType<String>().toList() : <String>[],
      requestedBy: readString(data['requestedBy']),
      status: readString(data['status'], fallback: statusPending),
      createdAt: readDateTime(data['createdAt']),
    );
  }

  /// Map for creating the document. createdAt is set by the server.
  Map<String, dynamic> toMap() => {
        'userIds': userIds,
        'requestedBy': requestedBy,
        'status': status,
        'createdAt': FieldValue.serverTimestamp(),
      };
}
