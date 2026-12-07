
import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../models/washroom_break.dart';
import '../services/firestore_service.dart';

class ExaminationDetailsViewModel extends ChangeNotifier {
  ExaminationDetailsViewModel({
    required this.examId,
  }) {
    _listenToBreaks();
  }

  final String examId;

  static const int maxQuota = 2;

  final FirestoreService _firestoreService =
      FirestoreService.instance;

  StreamSubscription<List<WashroomBreak>>? _breakSubscription;

  List<WashroomBreak> _breaks = [];

  bool _isLoading = true;
  String? _error;

  bool get isLoading => _isLoading;
  String? get error => _error;

  // Count female students currently outside.
  int get femaleOut => _breaks
      .where((b) => b.gender == 'Female' && b.inAt == null)
      .length;

  // Count male students currently outside.
  int get maleOut => _breaks
      .where((b) => b.gender == 'Male' && b.inAt == null)
      .length;

  // Calculate remaining available spaces.
  int get femaleAvailable =>
      (maxQuota - femaleOut).clamp(0, maxQuota);

  int get maleAvailable =>
      (maxQuota - maleOut).clamp(0, maxQuota);

  void _listenToBreaks() {
    if (examId.isEmpty) {
      _isLoading = false;
      _error = 'Examination ID is missing.';
      return;
    }

    _breakSubscription = _firestoreService
        .watchBreaksForExam(examId)
        .listen(
      (breaks) {
        _breaks = breaks;
        _isLoading = false;
        _error = null;
        notifyListeners();
      },
      onError: (error) {
        debugPrint('WASHROOM AVAILABILITY ERROR: $error');

        _isLoading = false;
        _error = error.toString();

        notifyListeners();
      },
    );
  }

  @override
  void dispose() {
    _breakSubscription?.cancel();
    super.dispose();
  }
}
