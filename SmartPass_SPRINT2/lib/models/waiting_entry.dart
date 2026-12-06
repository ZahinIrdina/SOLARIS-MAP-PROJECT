import 'package:cloud_firestore/cloud_firestore.dart';

/// One student waiting for a washroom slot, stored in `waitingList/{id}`.
///
/// Created when Manual Check-In (or QR Scan) finds the gender quota full.
/// Removed when the student is promoted to an active break or cancelled.
class WaitingEntry {
  const WaitingEntry({
    required this.id,
    required this.examId,
    required this.studentId,
    required this.studentName,
    required this.seatNumber,
    required this.gender,
    required this.requestedAt,
    this.metalDetectorChecked = false,
  });

  final String id;
  final String examId;
  final String studentId; // matric number
  final String studentName;
  final String seatNumber;
  final String gender; // 'Female' or 'Male'
  final DateTime requestedAt;
  final bool metalDetectorChecked;

  bool get isFemale => gender == 'Female';

  factory WaitingEntry.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? const <String, dynamic>{};
    // While serverTimestamp is still pending locally, requestedAt is null –
    // fall back to "now" so the new entry goes to the back of the queue.
    final ts = d['requestedAt'];
    return WaitingEntry(
      id: doc.id,
      examId: (d['examId'] as String?) ?? '',
      studentId: (d['studentId'] as String?) ?? '',
      studentName: (d['studentName'] as String?) ?? 'Student',
      seatNumber: (d['seatNumber'] ?? '').toString(),
      gender: (d['gender'] as String?) ?? 'Female',
      requestedAt: ts is Timestamp ? ts.toDate() : DateTime.now(),
      metalDetectorChecked: (d['metalDetectorChecked'] as bool?) ?? false,
    );
  }
}

/// FIFO queue for one gender: earliest request first (FR09).
List<WaitingEntry> queueFor(List<WaitingEntry> all, String gender) {
  final list = all.where((e) => e.gender == gender).toList()
    ..sort((a, b) => a.requestedAt.compareTo(b.requestedAt));
  return list;
}
