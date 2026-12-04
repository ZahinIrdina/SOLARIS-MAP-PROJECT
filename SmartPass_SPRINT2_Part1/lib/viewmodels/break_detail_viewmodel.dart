import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../models/break_record.dart';
import '../services/break_monitoring_service.dart';

/// Live data + actions for one student's Break Detail page (FR10–FR12).
class BreakDetailViewModel extends ChangeNotifier {
  /// Open a break by its Firestore id (from Active Out / Total Breaks).
  BreakDetailViewModel.byId(
    String breakId, {
    this.overtimeLimit = const Duration(minutes: 15),
  }) {
    _listen(_service.watchBreak(breakId));
  }

  /// Open the student's current break when only the matric is known
  /// (tapping a student on the invigilator dashboard).
  BreakDetailViewModel.byStudent(
    String examId,
    String matric, {
    this.overtimeLimit = const Duration(minutes: 15),
  }) {
    _listen(_service.watchActiveBreakForStudent(examId, matric));
  }

  /// Any data source (used by tests).
  BreakDetailViewModel.fromStream(
    Stream<BreakRecord?> source, {
    this.overtimeLimit = const Duration(minutes: 15),
  }) {
    _listen(source);
  }

  final Duration overtimeLimit;
  BreakMonitoringService get _service => BreakMonitoringService.instance;

  StreamSubscription<BreakRecord?>? _sub;
  Timer? _ticker;

  BreakRecord? _record;
  bool _loading = true;
  bool _busy = false;
  String? _error;

  BreakRecord? get record => _record;
  bool get isLoading => _loading;
  bool get isBusy => _busy;
  String? get error => _error;

  DateTime get now => DateTime.now();
  Duration get elapsed => _record?.elapsed(now) ?? Duration.zero;
  bool get isActive => _record?.isActive ?? false;
  bool get isOvertime => _record?.isOvertime(now, overtimeLimit) ?? false;
  Duration get overBy =>
      elapsed > overtimeLimit ? elapsed - overtimeLimit : Duration.zero;

  /// 0..1 of the time limit, for the ring.
  double get progress => overtimeLimit.inSeconds == 0
      ? 0
      : elapsed.inSeconds / overtimeLimit.inSeconds;

  void _listen(Stream<BreakRecord?> stream) {
    _sub = stream.listen(
      (b) {
        _record = b;
        _loading = false;
        notifyListeners();
      },
      onError: (Object e) {
        _loading = false;
        _error = e.toString();
        notifyListeners();
      },
    );
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (isActive) notifyListeners();
    });
  }

  Future<String?> saveNote(String note) async {
    final b = _record;
    if (b == null || note.trim() == b.note) return null;
    return _run(() => _service.updateNote(b.id, note.trim()));
  }

  /// Returns null on success, or a message to show.
  Future<String?> endSession({
    required String reason,
    required String note,
  }) async {
    final b = _record;
    if (b == null) return 'Break not found';
    bool ended = false;
    final err = await _run(() async {
      ended = await _service.endSession(
        breakId: b.id,
        reason: reason,
        note: note.trim(),
        overtimeLimit: overtimeLimit,
      );
    });
    if (err != null) return err;
    return ended ? null : 'This session was already ended.';
  }

  Future<String?> alertInChat() async {
    final b = _record;
    if (b == null) return 'Break not found';
    return _run(() => _service.sendOvertimeAlert(b, elapsed));
  }

  Future<String?> _run(Future<void> Function() action) async {
    _busy = true;
    notifyListeners();
    try {
      await action();
      return null;
    } catch (e) {
      return e.toString();
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _sub?.cancel();
    super.dispose();
  }
}
