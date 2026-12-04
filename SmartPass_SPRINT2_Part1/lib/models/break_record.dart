import 'package:cloud_firestore/cloud_firestore.dart';

/// One washroom break, read from `washroomBreaks/{id}`.
///
/// Manual Check-In / QR Scan create the document (inAt = null).
/// Break monitoring reads it live and, when the session is ended,
/// writes inAt, endReason, endNote, durationSeconds and flag.
class BreakRecord {
  const BreakRecord({
    required this.id,
    required this.examId,
    required this.studentId,
    required this.studentName,
    required this.seatNumber,
    required this.gender,
    required this.hall,
    required this.approvedBy,
    required this.metalDetectorChecked,
    required this.outAt,
    this.inAt,
    this.note = '',
    this.flag = '',
    this.endReason = '',
    this.endNote = '',
    this.durationSeconds,
    this.alertSent = false,
  });

  final String id;
  final String examId;
  final String studentId; // matric number
  final String studentName;
  final String seatNumber;
  final String gender; // 'Female' or 'Male'
  final String hall;
  final String approvedBy;
  final bool metalDetectorChecked;
  final DateTime outAt;
  final DateTime? inAt; // null = still out of hall
  final String note;
  final String flag;
  final String endReason;
  final String endNote;
  final int? durationSeconds;
  final bool alertSent;

  factory BreakRecord.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    // While the check-in's serverTimestamp is still being written, outAt is
    // null locally – fall back to "now" so the timer starts at 0:00.
    final d = doc.data() ?? const <String, dynamic>{};
    return BreakRecord(
      id: doc.id,
      examId: (d['examId'] as String?) ?? '',
      studentId: (d['studentId'] as String?) ?? '',
      studentName: (d['studentName'] as String?) ?? 'Student',
      seatNumber: (d['seatNumber'] ?? '').toString(),
      gender: (d['gender'] as String?) ?? 'Female',
      hall: (d['hall'] as String?) ?? 'DK8',
      approvedBy: (d['approvedBy'] as String?) ?? 'Recorder',
      metalDetectorChecked: (d['metalDetectorChecked'] as bool?) ?? false,
      outAt: (d['outAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      inAt: (d['inAt'] as Timestamp?)?.toDate(),
      note: (d['note'] as String?) ?? '',
      flag: (d['flag'] as String?) ?? '',
      endReason: (d['endReason'] as String?) ?? '',
      endNote: (d['endNote'] as String?) ?? '',
      durationSeconds: (d['durationSeconds'] as num?)?.toInt(),
      alertSent: (d['alertSent'] as bool?) ?? false,
    );
  }

  bool get isActive => inAt == null;
  bool get isFemale => gender.toLowerCase() == 'female';

  /// "Nurul B. Samad" -> "NS"
  String get initials {
    final parts = studentName
        .split(RegExp(r'\s+'))
        .where(
          (p) =>
              p.isNotEmpty &&
              p.toLowerCase() != 'bin' &&
              p.toLowerCase() != 'binti' &&
              p.toLowerCase() != 'b.',
        )
        .toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return (parts.first[0] + parts.last[0]).toUpperCase();
  }

  /// Live time out of hall for an active break, total time for a finished one.
  Duration elapsed(DateTime now) {
    if (durationSeconds != null) return Duration(seconds: durationSeconds!);
    final end = inAt ?? now;
    final d = end.difference(outAt);
    return d.isNegative ? Duration.zero : d;
  }

  bool isOvertime(DateTime now, Duration limit) =>
      flag == 'Overtime' || elapsed(now) > limit;
}
