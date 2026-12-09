import 'package:flutter_test/flutter_test.dart';
import 'package:smart_pass/models/break_record.dart';

void main() {
  test('BreakRecord elapsed time respects inAt and overtime limit', () {
    final outAt = DateTime(2026, 12, 7, 9);
    final record = BreakRecord(
      id: 'break-1',
      examId: 'exam-1',
      studentId: 'A24CS5001',
      studentName: 'Nurul B. Samad',
      seatNumber: '12',
      gender: 'Female',
      hall: 'DK8',
      approvedBy: 'Recorder',
      metalDetectorChecked: true,
      outAt: outAt,
      inAt: outAt.add(const Duration(minutes: 16)),
    );

    expect(
      record.elapsed(outAt.add(const Duration(hours: 1))),
      const Duration(minutes: 16),
    );
    expect(record.initials, 'NS');
    expect(
      record.isOvertime(
        outAt.add(const Duration(minutes: 16)),
        const Duration(minutes: 15),
      ),
      isTrue,
    );
  });
}
