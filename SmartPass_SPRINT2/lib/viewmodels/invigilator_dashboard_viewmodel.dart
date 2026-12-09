import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../models/break_record.dart';
import '../models/invigilator_model.dart';
import '../models/waiting_entry.dart';
import '../services/break_monitoring_service.dart';
import '../services/waiting_list_service.dart';

/// Same exam id that Manual Check-In writes to.
const kBreakExamId = 'demo-exam-123';

class InvigilatorDashboardViewModel extends ChangeNotifier {
  InvigilatorRole _role;

  /// Live data (Sprint 2): reads the same Firestore streams as Active Out,
  /// Total Breaks and Waiting List, so every number on the dashboard tallies.
  InvigilatorDashboardViewModel(
    this._role, {
    this.examId = kBreakExamId,
    this.overtimeLimit = const Duration(minutes: 15),
    Stream<List<BreakRecord>>? breaksSource,
    Stream<List<WaitingEntry>>? waitingSource,
  }) {
    _breaksSub =
        (breaksSource ??
                BreakMonitoringService.instance.watchBreaksForExam(examId))
            .listen((list) {
              _breaks = list;
              notifyListeners();
            }, onError: (Object _) {});
    _waitingSub =
        (waitingSource ?? WaitingListService.instance.watchWaiting(examId))
            .listen((list) {
              _waiting = list;
              notifyListeners();
            }, onError: (Object _) {});
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      _now = DateTime.now();
      notifyListeners();
    });
  }

  final String examId;
  final Duration overtimeLimit;
  StreamSubscription<List<BreakRecord>>? _breaksSub;
  StreamSubscription<List<WaitingEntry>>? _waitingSub;
  Timer? _ticker;
  List<BreakRecord> _breaks = const [];
  List<WaitingEntry> _waiting = const [];
  DateTime _now = DateTime.now();

  @override
  void dispose() {
    _breaksSub?.cancel();
    _waitingSub?.cancel();
    _ticker?.cancel();
    super.dispose();
  }

  static String _mmss(Duration d) {
    final s = d.isNegative ? 0 : d.inSeconds;
    return '${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}';
  }

  InvigilatorRole get role => _role;
  bool get isHall => _role == InvigilatorRole.hallInvigilator;
  String get roleLabel => isHall ? 'Hall Invigilator' : 'Observer';

  void setHall(bool value) {
    _role = value ? InvigilatorRole.hallInvigilator : InvigilatorRole.observer;
    notifyListeners();
  }

  String get userName => 'User';
  String get examInfo =>
      "Today's exam is at DK8, N24,\nFaculty of Computing, UTM";

  int get quota => 2;

  int get femaleOut => activeStudents.where((s) => s.isFemale).length;
  int get maleOut => activeStudents.where((s) => !s.isFemale).length;
  bool get femaleFull => femaleOut >= quota;
  bool get maleFull => maleOut >= quota;

  int get totalFemaleBreaks => _breaks.where((b) => b.gender == 'Female').length;
  int get totalMaleBreaks => _breaks.where((b) => b.gender == 'Male').length;
  int get unreadChats => 1;

  List<ActiveStudent> get activeStudents => _breaks
      .where((b) => b.isActive)
      .map(
        (b) => ActiveStudent(
          name: b.studentName,
          matric: b.studentId,
          timer: _mmss(_now.difference(b.outAt)),
          overTime: b.isOvertime(_now, overtimeLimit),
          isFemale: b.gender == 'Female',
        ),
      )
      .toList();

  /// Everyone waiting, earliest request first (the card numbers them per gender).
  List<WaitingStudent> get waitingStudents {
    final sorted = [..._waiting]
      ..sort((a, b) => a.requestedAt.compareTo(b.requestedAt));
    return sorted
        .map(
          (e) => WaitingStudent(
            name: e.studentName,
            matric: e.studentId,
            seat: e.seatNumber,
            isFemale: e.gender == 'Female',
          ),
        )
        .toList();
  }

  String get quotaNote {
    final parts = <String>[
      if (femaleFull) 'Female full',
      if (maleFull) 'Male full',
    ];
    return parts.join(' · ');
  }

  List<DashboardAction> get actions {
    final chat = DashboardAction(
      'In-App\nChat',
      Icons.chat_bubble,
      badge: unreadChats,
    );
    const detail = DashboardAction('Examination\nDetail', Icons.fact_check);

    if (!isHall) return [chat, detail];

    return [
      const DashboardAction('QR Scan', Icons.qr_code_scanner),
      const DashboardAction('Manual\nCheck-In', Icons.edit_note),
      chat,
      detail,
    ];
  }
}
