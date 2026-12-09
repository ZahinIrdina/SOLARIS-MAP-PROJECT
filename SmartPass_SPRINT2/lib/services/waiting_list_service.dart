import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/waiting_entry.dart';

/// Firestore access for the washroom waiting list (`waitingList`).
class WaitingListService {
  WaitingListService._();
  static final WaitingListService instance = WaitingListService._();

  final FirebaseFirestore _db = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _col =>
      _db.collection('waitingList');

  /// READ – live list for one exam. Sorted client-side (no composite index).
  Stream<List<WaitingEntry>> watchWaiting(String examId) {
    return _col
        .where('examId', isEqualTo: examId)
        .snapshots()
        .map((s) => s.docs.map(WaitingEntry.fromDoc).toList());
  }

  /// Number of students currently out, per gender (for the quota banner).
  Stream<Map<String, int>> watchActiveCounts(String examId) {
    return _db
        .collection('washroomBreaks')
        .where('examId', isEqualTo: examId)
        .where('inAt', isNull: true)
        .snapshots()
        .map((s) {
          final counts = {'Female': 0, 'Male': 0};
          for (final d in s.docs) {
            final g = (d.data()['gender'] as String?) ?? 'Female';
            counts[g] = (counts[g] ?? 0) + 1;
          }
          return counts;
        });
  }

  /// CREATE – add a student to the queue. A student can only wait once.
  /// Returns false if they were already in the queue.
  Future<bool> addToWaiting({
    required String examId,
    required String studentId,
    required String studentName,
    required String seatNumber,
    required String gender,
    bool metalDetectorChecked = false,
  }) async {
    final existing = await _col
        .where('examId', isEqualTo: examId)
        .where('studentId', isEqualTo: studentId)
        .limit(1)
        .get();
    if (existing.docs.isNotEmpty) return false;

    await _col.add({
      'examId': examId,
      'studentId': studentId,
      'studentName': studentName,
      'seatNumber': seatNumber,
      'gender': gender,
      'metalDetectorChecked': metalDetectorChecked,
      'requestedAt': FieldValue.serverTimestamp(),
    });
    return true;
  }

  /// UPDATE – fix the seat number or metal-detector flag of a waiting student.
  Future<void> updateEntry(
    String id, {
    String? seatNumber,
    bool? metalDetectorChecked,
  }) {
    return _col.doc(id).update({
      'seatNumber': ?seatNumber,
      'metalDetectorChecked': ?metalDetectorChecked,
    });
  }

  /// DELETE – remove from the queue (student cancelled / went back to seat).
  Future<void> removeFromWaiting(String id) => _col.doc(id).delete();

  /// NEXT – move a waiting student into an active break.
  ///
  /// Creates the `washroomBreaks` doc and deletes the waiting doc in one
  /// atomic batch, so the student is never in both places (or neither).
  Future<void> promote(
    WaitingEntry e, {
    String hall = 'DK8',
    String approvedBy = 'Recorder',
  }) async {
    final batch = _db.batch();
    final breakRef = _db.collection('washroomBreaks').doc();
    batch.set(breakRef, {
      'examId': e.examId,
      'studentId': e.studentId,
      'studentName': e.studentName,
      'seatNumber': e.seatNumber,
      'gender': e.gender,
      'hall': hall,
      'approvedBy': approvedBy,
      'metalDetectorChecked': e.metalDetectorChecked,
      'outAt': FieldValue.serverTimestamp(),
      'inAt': null,
    });
    batch.delete(_col.doc(e.id));
    await batch.commit();
  }
}
