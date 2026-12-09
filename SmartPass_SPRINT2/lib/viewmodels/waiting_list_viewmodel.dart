import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../models/waiting_entry.dart';
import '../services/waiting_list_service.dart';

/// Live waiting list for one exam (invigilator side).
///
/// Listens to `waitingList` + active breaks, keeps one FIFO queue per gender
/// and ticks every second so "waiting for" timers keep counting.
class WaitingListViewModel extends ChangeNotifier {
  WaitingListViewModel({
    required this.examId,
    this.quota = 2,
    this.hall = 'DK8',

    /// Optional data sources (used by tests). Default to Firestore.
    Stream<List<WaitingEntry>>? waitingSource,
    Stream<Map<String, int>>? activeSource,
    WaitingListService? service,
  }) : _injected = service {
    _waitSub = (waitingSource ?? _service.watchWaiting(examId)).listen(
      (list) {
        _all = list;
        _loading = false;
        _error = null;
        notifyListeners();
      },
      onError: (Object e) {
        _loading = false;
        _error = e.toString();
        notifyListeners();
      },
    );
    _activeSub = (activeSource ?? _service.watchActiveCounts(examId)).listen((
      c,
    ) {
      _active = c;
      notifyListeners();
    }, onError: (Object _) {});
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      _now = DateTime.now();
      notifyListeners();
    });
  }

  final String examId;
  final int quota;
  final String hall;
  // Looked up lazily so tests never touch Firebase.
  final WaitingListService? _injected;
  WaitingListService get _service => _injected ?? WaitingListService.instance;

  StreamSubscription<List<WaitingEntry>>? _waitSub;
  StreamSubscription<Map<String, int>>? _activeSub;
  Timer? _ticker;

  List<WaitingEntry> _all = const [];
  Map<String, int> _active = const {'Female': 0, 'Male': 0};
  DateTime _now = DateTime.now();
  bool _loading = true;
  bool _busy = false;
  String? _error;

  bool get loading => _loading;
  bool get busy => _busy;
  String? get error => _error;

  List<WaitingEntry> get female => queueFor(_all, 'Female');
  List<WaitingEntry> get male => queueFor(_all, 'Male');
  int get totalWaiting => _all.length;

  int activeOut(String gender) => _active[gender] ?? 0;
  bool isFull(String gender) => activeOut(gender) >= quota;
  String quotaText(String gender) => '${activeOut(gender)}/$quota out';

  /// Only the head of a queue can be called, and only when a slot is free.
  bool canCallNext(String gender) {
    final q = gender == 'Female' ? female : male;
    return q.isNotEmpty && !isFull(gender) && !_busy;
  }

  Duration waitedFor(WaitingEntry e) {
    final d = _now.difference(e.requestedAt);
    return d.isNegative ? Duration.zero : d;
  }

  /// NEXT – promote the first student in the queue.
  Future<bool> callNext(String gender) async {
    if (!canCallNext(gender)) return false;
    final head = (gender == 'Female' ? female : male).first;
    return _run(() => _service.promote(head, hall: hall));
  }

  /// DELETE – cancel a waiting student.
  Future<bool> cancel(WaitingEntry e) =>
      _run(() => _service.removeFromWaiting(e.id));

  /// UPDATE – edit seat number.
  Future<bool> updateSeat(WaitingEntry e, String seat) =>
      _run(() => _service.updateEntry(e.id, seatNumber: seat.trim()));

  Future<bool> _run(Future<void> Function() action) async {
    _busy = true;
    _error = null;
    notifyListeners();
    try {
      await action();
      return true;
    } catch (e) {
      _error = e.toString();
      return false;
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _waitSub?.cancel();
    _activeSub?.cancel();
    _ticker?.cancel();
    super.dispose();
  }
}
