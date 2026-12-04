// Real-Time Break Monitoring (Elisa) – logic and widget tests.
// Uses in-memory streams, so no Firebase is needed.
//
// Run: flutter test test/break_monitoring_test.dart

import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:smart_pass/models/break_record.dart';
import 'package:smart_pass/viewmodels/break_detail_viewmodel.dart';
import 'package:smart_pass/viewmodels/break_monitoring_viewmodel.dart';
import 'package:smart_pass/views/active_out_view.dart';
import 'package:smart_pass/views/break_detail_view.dart';
import 'package:smart_pass/views/total_breaks_view.dart';

BreakRecord _rec(
  String id,
  String name,
  String gender, {
  required DateTime outAt,
  Duration? took,
}) => BreakRecord(
  id: id,
  examId: 'exam',
  studentId: 'A$id',
  studentName: name,
  seatNumber: '1',
  gender: gender,
  hall: 'DK8',
  approvedBy: 'Recorder',
  metalDetectorChecked: true,
  outAt: outAt,
  inAt: took == null ? null : outAt.add(took),
  durationSeconds: took?.inSeconds,
);

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  final now = DateTime.now();
  final active = [
    _rec(
      '1',
      'Nurul B. Samad',
      'Female',
      outAt: now.subtract(const Duration(minutes: 16)),
    ),
    _rec(
      '2',
      'Aina B. Hassan',
      'Female',
      outAt: now.subtract(const Duration(minutes: 7)),
    ),
    _rec(
      '3',
      'Ahmad Bin Ali',
      'Male',
      outAt: now.subtract(const Duration(minutes: 3)),
    ),
  ];
  final finished = [
    _rec(
      '4',
      'Siti B. Ahmad',
      'Female',
      outAt: now.subtract(const Duration(minutes: 40)),
      took: const Duration(minutes: 5),
    ),
    _rec(
      '5',
      'Ali Bin Abu',
      'Male',
      outAt: now.subtract(const Duration(minutes: 50)),
      took: const Duration(minutes: 20),
    ),
  ];

  Future<BreakMonitoringViewModel> vmWith(List<BreakRecord> list) async {
    final vm = BreakMonitoringViewModel(
      examId: 'exam',
      source: Stream.value(list),
    );
    await Future<void>.delayed(Duration.zero);
    return vm;
  }

  group('BreakMonitoringViewModel', () {
    test('Active Out counts and quota per gender', () async {
      final vm = await vmWith([...active, ...finished]);
      expect(vm.outNow, 3);
      expect(vm.femaleOut, 2);
      expect(vm.maleOut, 1);
      expect(vm.femaleFull, isTrue);
      expect(vm.maleFree, 1);
      expect(vm.activeOvertime, 1); // Nurul is past 15:00
      expect(vm.longestActive.inMinutes, 16);
      vm.dispose();
    });

    test('Total Breaks statistics for the day', () async {
      final vm = await vmWith([...active, ...finished]);
      expect(vm.totalToday, 5);
      expect(vm.femaleToday, 3);
      expect(vm.maleToday, 2);
      expect(vm.finished.length, 2);
      expect(vm.overtimeToday, 2); // Nurul (active) + Ali (20 min)
      expect(vm.longestToday.inMinutes, 20);
      expect(vm.peakTimes, isNotEmpty);
      vm.dispose();
    });

    test('Gender filter', () async {
      final vm = await vmWith(active);
      vm.setFilter(GenderFilter.male);
      expect(vm.filter, GenderFilter.male);
      vm.dispose();
    });
  });

  test('BreakRecord initials skip bin/binti', () {
    expect(active[2].initials, 'AA');
    expect(active[0].initials, 'NS');
  });

  group('Screens', () {
    void phone(WidgetTester t) {
      t.view.physicalSize = const Size(390 * 3, 844 * 3);
      t.view.devicePixelRatio = 3;
      addTearDown(t.view.reset);
    }

    testWidgets('Active Out lists students by gender', (t) async {
      phone(t);
      await t.pumpWidget(
        MaterialApp(
          home: ChangeNotifierProvider(
            create: (_) => BreakMonitoringViewModel(
              examId: 'exam',
              source: Stream.value(active),
            ),
            child: const ActiveOutView(),
          ),
        ),
      );
      await t.pump();
      expect(find.text('Out now'), findsOneWidget);
      expect(find.text('2/2'), findsOneWidget);
      expect(find.text('Nurul B. Samad'), findsOneWidget);
      expect(find.text('Ahmad Bin Ali'), findsOneWidget);

      // Labels in order: quota tile, filter segment, section heading.
      await t.tap(find.text('Male').at(1));
      await t.pump();
      expect(find.text('Nurul B. Samad'), findsNothing);
      await t.pumpWidget(const SizedBox());
    });

    testWidgets('Total Breaks shows the day total', (t) async {
      phone(t);
      await t.pumpWidget(
        MaterialApp(
          home: ChangeNotifierProvider(
            create: (_) => BreakMonitoringViewModel(
              examId: 'exam',
              source: Stream.value([...active, ...finished]),
            ),
            child: const TotalBreaksView(),
          ),
        ),
      );
      await t.pump();
      expect(find.text('5'), findsOneWidget);
      expect(find.text('breaks today'), findsOneWidget);
      expect(find.text('Finished breaks'), findsOneWidget);
      await t.pumpWidget(const SizedBox());
    });

    testWidgets('Break Detail: overtime banner and end-session sheet', (
      t,
    ) async {
      phone(t);
      await t.pumpWidget(
        MaterialApp(
          home: ChangeNotifierProvider(
            create: (_) =>
                BreakDetailViewModel.fromStream(Stream.value(active.first)),
            child: const BreakDetailBody(),
          ),
        ),
      );
      await t.pump();
      expect(find.text('Over the time limit'), findsOneWidget);
      expect(find.text('OVERTIME'), findsOneWidget);
      expect(find.text('Alert in Chat'), findsOneWidget);

      await t.tap(find.text('End Session'));
      await t.pump();
      await t.pump(const Duration(milliseconds: 500));
      expect(find.text('End this session?'), findsOneWidget);
      expect(find.text('Returned early'), findsOneWidget);
      await t.pumpWidget(const SizedBox());
    });
  });
}
