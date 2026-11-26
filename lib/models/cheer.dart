import 'package:cloud_firestore/cloud_firestore.dart';

import 'app_user.dart';
import 'model_utils.dart';

/// A cheer received by a user: /users/{userId}/cheers/{cheerId}
class Cheer {
  final String id; // = doc ID
  final String fromUserId;
  final String fromName;
  final String emoji;
  final DateTime? createdAt;

  const Cheer({
    required this.id,
    required this.fromUserId,
    required this.fromName,
    required this.emoji,
    this.createdAt,
  });

  factory Cheer.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? const <String, dynamic>{};
    return Cheer(
      id: doc.id,
      fromUserId: readString(data['fromUserId']),
      fromName: readString(data['fromName'], fallback: AppUser.unknownName),
      emoji: readString(data['emoji']),
      createdAt: readDateTime(data['createdAt']),
    );
  }

  /// Map for creating the document. createdAt is set by the server.
  Map<String, dynamic> toMap() => {
        'fromUserId': fromUserId,
        'fromName': fromName,
        'emoji': emoji,
        'createdAt': FieldValue.serverTimestamp(),
      };
}
