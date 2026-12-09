import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/exam.dart';
import '../models/washroom_break.dart';
import '../models/break_record.dart';

class FirestoreService {
  FirestoreService._();
  static final FirestoreService instance = FirestoreService._();

  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // ─────────────────────────────────────────────
  // EXAMS
  // ─────────────────────────────────────────────
  Stream<Exam?> watchExam(String examId) {
    if (examId.isEmpty) return Stream.value(null);
    return _db.collection('exams').doc(examId).snapshots().map((doc) {
      if (!doc.exists) return null;
      return Exam.fromDoc(doc);
    });
  }

  // Watch all examinations and their details.
  Stream<List<Exam>> watchAllExams() {
    return _db.collection('exams').snapshots().map((snapshot) {
      return snapshot.docs
          .map((doc) => Exam.fromDoc(doc))
          .toList();
    });
  }

  // ─────────────────────────────────────────────
  // WASHROOM BREAKS
  // ─────────────────────────────────────────────
  
  // Get breaks for a specific student
  Stream<List<WashroomBreak>> watchBreaksForStudent(String uid) {
    return _db
        .collection('washroomBreaks')
        .where('studentId', isEqualTo: uid)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => WashroomBreak.fromDoc(doc))
            .toList()
          ..sort((a, b) => b.outAt.compareTo(a.outAt))); // newest first (no index needed)
  }

    // Fetch a student's profile using their matric number
    Future<Map<String, dynamic>?> getStudentByMatric(String matric) async {
    final query = await _db
        .collection('users') // Look in 'users' because your app saves there
        .where('universityId', isEqualTo: matric.toUpperCase()) // Ensure this matches your registration field
        .where('role', isEqualTo: 'student') // Filter out invigilators
        .get();

    if (query.docs.isNotEmpty) {
      return query.docs.first.data();
    }
    return null;
  }

  // Get breaks for an entire exam hall
  Stream<List<WashroomBreak>> watchBreaksForExam(String examId) {
    if (examId.isEmpty) return Stream.value([]);
    return _db
        .collection('washroomBreaks')
        .where('examId', isEqualTo: examId)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => WashroomBreak.fromDoc(doc))
            .toList()
          ..sort((a, b) => b.outAt.compareTo(a.outAt)));
  }

  // Check if the quota is full for a specific gender in a specific exam
  Future<bool> isQuotaFull(String examId, String gender, int maxQuota) async {
    final snapshot = await _db
        .collection('washroomBreaks')
        .where('examId', isEqualTo: examId)
        .where('gender', isEqualTo: gender)
        .where('inAt', isNull: true)
        .get();
    
    return snapshot.docs.length >= maxQuota;
  }

  // Save a new manual check-in log
  Future<void> logManualCheckIn({
    required String examId,
    required String studentId,
    required String studentName,
    required String seatNumber,
    required String gender,
    required bool metalDetectorChecked,
  }) async {
    await _db.collection('washroomBreaks').add({
      'examId': examId,
      'studentId': studentId,
      'studentName': studentName,
      'seatNumber': seatNumber,
      'gender': gender,
      'metalDetectorChecked': metalDetectorChecked,
      'outAt': FieldValue.serverTimestamp(),
      'inAt': null, 
    });
  }

    // --- NEW FUNCTION FOR HALL MOVEMENT LOGS ---
  Stream<List<BreakRecord>> getCompletedBreaksForCourse(String courseCode) {
    return _db
        .collection('washroomBreaks')
        .where('examId', isEqualTo: courseCode)
        .where('inAt', isNotEqualTo: null) // Only completed breaks
        .orderBy('outAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => BreakRecord.fromDoc(doc))
            .toList());
  }

  // ─────────────────────────────────────────────
  // USERS
  // ─────────────────────────────────────────────
  Future<void> updateProfile(
    String uid, {
    required String fullName,
    required String phone,
    required String faculty,
  }) async {
    await _db.collection('users').doc(uid).update({
      'name': fullName,
      'phone': phone,
      'faculty': faculty,
    });
  }

   Future<List<String>> getRegisteredExamIds() async {
    final snapshot = await _db.collection('washroomBreaks').get();
    
    // Extract unique examIds from the documents
    final Set<String> examIds = {};
    for (var doc in snapshot.docs) {
      final examId = doc.data()['examId'] as String?;
      if (examId != null && examId.isNotEmpty) {
        examIds.add(examId);
      }
    }
    return examIds.toList();
  }

    Stream<List<Map<String, dynamic>>> watchInvigilatorsForExam(
      String examId,
    ) {
      if (examId.isEmpty) {
        return Stream.value([]);
      }

      return _db
          .collection('exams')
          .doc(examId)
          .snapshots()
          .asyncMap((examDoc) async {
        final examData = examDoc.data();
        final rawIds = examData?['invigilatorIds'];

        if (rawIds is! List || rawIds.isEmpty) {
          return <Map<String, dynamic>>[];
        }

        final ids = rawIds
            .whereType<String>()
            .where((id) => id.isNotEmpty)
            .toSet()
            .toList();

        final userDocs = await Future.wait(
          ids.map((uid) => _db.collection('users').doc(uid).get()),
        );

        return userDocs
            .where((doc) => doc.exists)
            .where((doc) => doc.data()?['role'] == 'invigilator')
            .map((doc) {
              final user = doc.data()!;

              return <String, dynamic>{
                'uid': doc.id,
                'name': user['name'] ?? 'Unknown',
                'universityId': user['universityId'] ?? '',
              };
            })
            .toList();
      });
    }

}