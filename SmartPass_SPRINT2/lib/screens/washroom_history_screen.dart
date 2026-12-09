
import 'package:material_ui/material_ui.dart';

import '../models/user_profile.dart';
import '../models/washroom_break.dart';
import '../models/exam.dart';
import '../services/firestore_service.dart';
import '../theme/app_theme.dart';
import '../utils/format.dart';
import '../widgets/app_header.dart';

class WashroomHistoryScreen extends StatefulWidget {
  const WashroomHistoryScreen({super.key, required this.profile});

  final UserProfile profile;

  @override
  State<WashroomHistoryScreen> createState() =>
      _WashroomHistoryScreenState();
}

class _WashroomHistoryScreenState
    extends State<WashroomHistoryScreen> {
  late final Stream<List<WashroomBreak>> _breakStream =
      widget.profile.isStudent
          ? FirestoreService.instance
              .watchBreaksForStudent(widget.profile.idNumber)
          : FirestoreService.instance
              .watchBreaksForExam(widget.profile.examId);

  late final Stream<List<Exam>> _examStream =
      FirestoreService.instance.watchAllExams();

  String _selectedSession = 'All';

  String _weekday(DateTime date) {
    const days = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
    ];

    return days[date.weekday - 1];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const AppHeader(
        title: 'Washroom Break History',
        showBack: true,
      ),
      body: StreamBuilder<List<WashroomBreak>>(
        stream: _breakStream,
        builder: (context, breakSnapshot) {
          if (breakSnapshot.hasError) {
            return const _Message(
              'Could not load washroom break history.',
            );
          }

          if (!breakSnapshot.hasData) {
            return const Center(
              child: CircularProgressIndicator(
                color: AppColors.maroon,
              ),
            );
          }

          final breaks = breakSnapshot.data!;

          if (breaks.isEmpty) {
            return const _Message(
              'No washroom breaks recorded yet.',
            );
          }

          return StreamBuilder<List<Exam>>(
            stream: _examStream,
            builder: (context, examSnapshot) {
              if (examSnapshot.hasError) {
                return const _Message(
                  'Could not load examination details.',
                );
              }

              if (!examSnapshot.hasData) {
                return const Center(
                  child: CircularProgressIndicator(
                    color: AppColors.maroon,
                  ),
                );
              }

              final exams = {
                for (final exam in examSnapshot.data!)
                  exam.id: exam,
              };

              // Get academic sessions used by this student's records.
              final sessions = breaks
                  .map((item) => exams[item.examId]?.academicSession ?? '')
                  .where((session) => session.isNotEmpty)
                  .toSet()
                  .toList()
                ..sort((a, b) => b.compareTo(a));

              final sessionOptions = ['All', ...sessions];

              // Keep selected filter valid if available sessions change.
              if (!sessionOptions.contains(_selectedSession)) {
                _selectedSession = 'All';
              }

              // Filter records according to selected academic session.
              final filteredBreaks = breaks.where((item) {
                if (_selectedSession == 'All') return true;

                return exams[item.examId]?.academicSession ==
                    _selectedSession;
              }).toList();

              // Group records by weekday.
              final Map<String, List<WashroomBreak>> grouped = {};

              for (final item in filteredBreaks) {
                final day = _weekday(item.outAt);
                grouped.putIfAbsent(day, () => []).add(item);
              }

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Academic session filters.
                  SizedBox(
                    height: 62,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      itemCount: sessionOptions.length,
                      separatorBuilder: (_, _) =>
                          const SizedBox(width: 8),
                      itemBuilder: (context, index) {
                        final session = sessionOptions[index];
                        final selected =
                            _selectedSession == session;

                        return ChoiceChip(
                          label: Text(
                            session == 'All'
                                ? 'All'
                                : session,
                          ),
                          selected: selected,
                          selectedColor: AppColors.maroon,
                          backgroundColor: Colors.grey.shade200,
                          labelStyle: TextStyle(
                            color: selected
                                ? Colors.white
                                : Colors.black87,
                            fontWeight: FontWeight.w600,
                          ),
                          onSelected: (_) {
                            setState(() {
                              _selectedSession = session;
                            });
                          },
                        );
                      },
                    ),
                  ),

                  // History records.
                  Expanded(
                    child: filteredBreaks.isEmpty
                        ? const _Message(
                            'No records for this academic session.',
                          )
                        : ListView(
                            padding: const EdgeInsets.fromLTRB(
                              16, 8, 16, 20,
                            ),
                            children: grouped.entries.map((entry) {
                              return _WeekdaySection(
                                weekday: entry.key,
                                breaks: entry.value,
                                exams: exams,
                                showStudent: !widget.profile.isStudent,
                              );
                            }).toList(),
                          ),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}

// Weekday heading and its records.
class _WeekdaySection extends StatelessWidget {
  const _WeekdaySection({
    required this.weekday,
    required this.breaks,
    required this.exams,
    required this.showStudent,
  });

  final String weekday;
  final List<WashroomBreak> breaks;
  final Map<String, Exam> exams;
  final bool showStudent;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(
            top: 12,
            bottom: 10,
            left: 4,
          ),
          child: Text(
            weekday,
            style: AppFonts.serif(
              size: 19,
              weight: FontWeight.w700,
              color: Colors.black87,
            ),
          ),
        ),
        ...breaks.map((item) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _BreakCard(
              item: item,
              exam: exams[item.examId],
              showStudent: showStudent,
            ),
          );
        }),
      ],
    );
  }
}

// Individual washroom break card.
class _BreakCard extends StatelessWidget {
  const _BreakCard({
    required this.item,
    required this.exam,
    required this.showStudent,
  });

  final WashroomBreak item;
  final Exam? exam;
  final bool showStudent;

  @override
  Widget build(BuildContext context) {
    final hall = exam?.hall.isNotEmpty == true
        ? exam!.hall
        : exam?.location ?? 'Examination venue unavailable';

    final courseCode = exam?.courseCode.isNotEmpty == true
        ? exam!.courseCode
        : 'Unknown course';

    final courseName = exam?.courseName ?? '';

    final time = item.inAt == null
        ? '${formatTime(item.outAt)} - Still out'
        : '${formatTime(item.outAt)} - ${formatTime(item.inAt!)}';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: 20,
        vertical: 17,
      ),
      decoration: BoxDecoration(
        color: Colors.grey.shade200,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            hall,
            style: AppFonts.serif(
              size: 17,
              weight: FontWeight.w700,
              color: Colors.black87,
            ),
          ),

          const SizedBox(height: 4),

          Text(
            courseName.isEmpty
                ? courseCode
                : '$courseCode - $courseName',
            style: AppFonts.sans(
              size: 13,
              weight: FontWeight.w600,
              color: Colors.black54,
            ),
          ),

          if (showStudent && item.studentName.isNotEmpty) ...[
            const SizedBox(height: 5),
            Text(
              item.studentName,
              style: AppFonts.sans(
                size: 12,
                color: Colors.black54,
              ),
            ),
          ],

          const SizedBox(height: 12),

          Row(
            children: [
              const Icon(
                Icons.access_time,
                size: 19,
                color: AppColors.maroon,
              ),
              const SizedBox(width: 8),
              Text(
                time,
                style: AppFonts.sans(
                  size: 14,
                  weight: FontWeight.w700,
                  color: Colors.black87,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: AppFonts.serif(
            size: 16,
            color: AppColors.labelGrey,
          ),
        ),
      ),
    );
  }
}
