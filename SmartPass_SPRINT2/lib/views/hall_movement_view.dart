import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../viewmodels/hall_movement_viewmodel.dart';
import '../services/firestore_service.dart';
import '../models/break_record.dart';
import '../utils/format.dart';

class HallMovementView extends StatelessWidget {
  const HallMovementView({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<HallMovementViewModel>();
    const maroon = Color(0xFF990000);

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: maroon,
        foregroundColor: Colors.white,
        title: const Text('Hall Movement Logs'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            if (vm.selectedYear != null) {
              vm.goBack(); 
            } else {
              Navigator.pop(context); 
            }
          },
        ),
      ),
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 300),
        child: _buildCurrentScreen(context, vm),
      ),
    );
  }

  Widget _buildCurrentScreen(BuildContext context, HallMovementViewModel vm) {
    if (vm.selectedCourse != null) {
      return _CourseLogsScreen(courseCode: vm.selectedCourse!);
    } else if (vm.selectedYear != null) {
      // Show loading if fetching courses
      if (vm.isLoadingCourses) {
        return const Center(child: CircularProgressIndicator());
      }
      return _CourseSelectionScreen(vm: vm);
    } else {
      return _YearSelectionScreen(vm: vm);
    }
  }
}

// ─────────────────────────────────────────────
// SCREEN 1: YEAR SELECTION
// ─────────────────────────────────────────────
class _YearSelectionScreen extends StatelessWidget {
  final HallMovementViewModel vm;
  const _YearSelectionScreen({required this.vm});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Text('2026/2027 - 1', style: TextStyle(fontSize: 18, color: Colors.black54)),
        const SizedBox(height: 20),
        ...vm.years.map((year) => Padding(
          padding: const EdgeInsets.only(bottom: 15),
          child: _buildMaroonButton(
            text: year,
            onTap: () => vm.selectYear(year),
          ),
        )),
      ],
    );
  }
}

// ─────────────────────────────────────────────
// SCREEN 2: COURSE SELECTION (DYNAMIC)
// ─────────────────────────────────────────────
class _CourseSelectionScreen extends StatelessWidget {
  final HallMovementViewModel vm;
  const _CourseSelectionScreen({required this.vm});

  @override
  Widget build(BuildContext context) {
    if (vm.dynamicCourses.isEmpty) {
      return const Center(child: Text('No courses found in the database.'));
    }

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Text('Courses', style: TextStyle(fontSize: 18, color: Colors.black54)),
        const SizedBox(height: 20),
        ...vm.dynamicCourses.map((examId) => Padding(
          padding: const EdgeInsets.only(bottom: 15),
          child: _buildMaroonButton(
            text: examId, // e.g., 'demo-exam-123'
            onTap: () => vm.selectCourse(examId),
          ),
        )),
      ],
    );
  }
}

// ─────────────────────────────────────────────
// SCREEN 3: COMPLETED LOGS
// ─────────────────────────────────────────────
class _CourseLogsScreen extends StatelessWidget {
  final String courseCode;
  const _CourseLogsScreen({required this.courseCode});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<BreakRecord>>(
      stream: FirestoreService.instance.getCompletedBreaksForCourse(courseCode),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}'));
        }
        if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return const Center(child: Text('No completed logs found for this course.'));
        }

        final logs = snapshot.data!;

        return ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const Text('Completed Log', style: TextStyle(fontSize: 18, color: Colors.black54)),
            const SizedBox(height: 15),
            ...logs.map((log) => _buildLogCard(log)),
          ],
        );
      },
    );
  }

  Widget _buildLogCard(BreakRecord log) {
    final bool isOvertime = log.isOvertime(DateTime.now(), const Duration(minutes: 15));
    
    return Container(
      margin: const EdgeInsets.only(bottom: 15),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: const Color(0xFFEEEEEE),
        borderRadius: BorderRadius.circular(15),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                log.studentName,
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF990000)),
              ),
              Text(
                'Seat No.: ${log.seatNumber}',
                style: const TextStyle(fontSize: 12, color: Colors.black87),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '${log.studentId} · ${log.hall}',
            style: const TextStyle(fontSize: 12, color: Colors.black54),
          ),
          const SizedBox(height: 4),
          Text(
            'Invigilator: ${log.approvedBy}',
            style: const TextStyle(fontSize: 12, color: Colors.black54),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(Icons.access_time, size: 14, color: Colors.black54),
              const SizedBox(width: 4),
              Text(
                '${formatDate(log.outAt)} · ${formatTime(log.outAt)} - ${log.inAt != null ? formatTime(log.inAt!) : "OUT"}',
                style: const TextStyle(fontSize: 12, color: Colors.black87),
              ),
              if (isOvertime) ...[
                const SizedBox(width: 8),
                const Icon(Icons.warning, size: 14, color: Colors.red),
              ]
            ],
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────
// HELPER WIDGET
// ─────────────────────────────────────────────
Widget _buildMaroonButton({required String text, required VoidCallback onTap}) {
  return ElevatedButton(
    onPressed: onTap,
    style: ElevatedButton.styleFrom(
      backgroundColor: const Color(0xFF990000),
      foregroundColor: Colors.white,
      padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 20),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      alignment: Alignment.centerLeft,
    ),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text(
            text,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
        ),
        const Icon(Icons.arrow_forward_ios, size: 16),
      ],
    ),
  );
}