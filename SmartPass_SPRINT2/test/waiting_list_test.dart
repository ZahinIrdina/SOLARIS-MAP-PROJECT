// Waiting List Management (Wawa) – logic tests with in-memory streams,
// so no Firebase is needed.
//
// Run: flutter test test/waiting_list_test.dart

import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:smart_pass/models/waiting_entry.dart';
import 'package:smart_pass/viewmodels/waiting_list_viewmodel.dart';

WaitingEntry _e(String id, String gender, DateTime at) => WaitingEntry(
  id: id,
  examId: 'exam',
  studentId: 'A$id',
  studentName: 'Student $id',
  seatNumber: '1',
  gender: gender,
  requestedAt: at,
);

void main() {
  final t0 = DateTime(2026, 12, 7, 9);

  test('queueFor is FIFO per gender', () {
    final all = [
      _e('3', 'Female', t0.add(const Duration(minutes: 3))),
      _e('1', 'Female', t0),
      _e('2', 'Male', t0.add(const Duration(minutes: 1))),
    ];
    expect(queueFor(all, 'Female').map((e) => e.id), ['1', '3']);
    expect(queueFor(all, 'Male').map((e) => e.id), ['2']);
  });

  test('viewmodel splits queues, tracks quota and gates Next', () async {
    final wait = StreamController<List<WaitingEntry>>();
    final active = StreamController<Map<String, int>>();
    final vm = WaitingListViewModel(
      examId: 'exam',
      quota: 2,
      waitingSource: wait.stream,
      activeSource: active.stream,
    );

    wait.add([
      _e('1', 'Female', t0),
      _e('2', 'Female', t0.add(const Duration(minutes: 1))),
      _e('3', 'Male', t0),
    ]);
    active.add({'Female': 2, 'Male': 0});
    await Future<void>.delayed(Duration.zero);

    expect(vm.loading, isFalse);
    expect(vm.totalWaiting, 3);
    expect(vm.female.first.id, '1');
    expect(vm.isFull('Female'), isTrue);
    expect(vm.canCallNext('Female'), isFalse); // quota full
    expect(vm.canCallNext('Male'), isTrue); // free slot, someone waiting

    active.add({'Female': 1, 'Male': 0});
    await Future<void>.delayed(Duration.zero);
    expect(vm.canCallNext('Female'), isTrue);

    vm.dispose();
    await wait.close();
    await active.close();
  });

  test('empty queue cannot call next', () async {
    final wait = StreamController<List<WaitingEntry>>();
    final active = StreamController<Map<String, int>>();
    final vm = WaitingListViewModel(
      examId: 'exam',
      waitingSource: wait.stream,
      activeSource: active.stream,
    );
    wait.add(const []);
    active.add({'Female': 0, 'Male': 0});
    await Future<void>.delayed(Duration.zero);
    expect(vm.canCallNext('Female'), isFalse);
    vm.dispose();
    await wait.close();
    await active.close();
  });
}
