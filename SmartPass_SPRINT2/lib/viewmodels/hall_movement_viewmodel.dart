import 'package:material_ui/material_ui.dart';
import '../services/firestore_service.dart';

class HallMovementViewModel extends ChangeNotifier {
  String? _selectedYear;
  String? _selectedCourse;
  List<String> _dynamicCourses = [];
  bool _isLoadingCourses = false;

  String? get selectedYear => _selectedYear;
  String? get selectedCourse => _selectedCourse;
  List<String> get dynamicCourses => _dynamicCourses;
  bool get isLoadingCourses => _isLoadingCourses;

  // We only have one year (2026/2027 - 1) for now
  final List<String> years = ['Year 3']; // You can add more if needed

  Future<void> selectYear(String year) async {
    _selectedYear = year;
    _selectedCourse = null;
    _isLoadingCourses = true;
    notifyListeners();

    try {
      // Fetch the exam IDs dynamically
      _dynamicCourses = await FirestoreService.instance.getRegisteredExamIds();
    } catch (e) {
      _dynamicCourses = [];
    } finally {
      _isLoadingCourses = false;
      notifyListeners();
    }
  }

  void selectCourse(String courseCode) {
    _selectedCourse = courseCode;
    notifyListeners();
  }

  void goBack() {
    if (_selectedCourse != null) {
      _selectedCourse = null;
    } else if (_selectedYear != null) {
      _selectedYear = null;
    }
    notifyListeners();
  }
}