
import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/user_profile.dart';

class UserService {
  UserService._();

  static final UserService instance = UserService._();

  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // Get a user's profile using their Firebase Authentication UID.
  Future<UserProfile?> getProfile(String uid) async {
    if (uid.isEmpty) return null;

    final doc = await _db.collection('users').doc(uid).get();

    if (!doc.exists) return null;

    return _toProfile(doc.id, doc.data()!);
  }

  // Listen for changes to a user's profile.
  Stream<UserProfile?> watchProfile(String uid) {
    if (uid.isEmpty) return Stream.value(null);

    return _db.collection('users').doc(uid).snapshots().map((doc) {
      if (!doc.exists) return null;

      return _toProfile(doc.id, doc.data()!);
    });
  }

  // Convert Firestore data into the existing UserProfile model.
  UserProfile _toProfile(String uid, Map<String, dynamic> data) {
    return UserProfile(
      uid: uid,
      role: UserRole.parse(data['role'] as String?),
      fullName: (data['name'] as String?) ?? '',
      email: (data['email'] as String?) ?? '',
      phone: (data['phone'] as String?) ?? '',
      idNumber: (data['universityId'] as String?) ?? '',
      faculty: (data['faculty'] as String?) ?? '',
      seat: (data['seat'] as String?) ?? '',
      examId: (data['examId'] as String?) ?? '',
      photoUrl: (data['photoUrl'] as String?) ?? '',
    );
  }

  // Update the existing user's profile.
  Future<void> updateProfile(
    UserProfile profile, {
    required String fullName,
    required String phone,
    required String faculty,
  }) async {
    if (profile.uid.isEmpty) {
      throw Exception('User ID is missing.');
    }

    await _db.collection('users').doc(profile.uid).update({
      'name': fullName,
      'phone': phone,
      'faculty': faculty,
    });
  }
}
