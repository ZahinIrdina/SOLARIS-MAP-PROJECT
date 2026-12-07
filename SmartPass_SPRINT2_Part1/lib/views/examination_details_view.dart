
import 'package:material_ui/material_ui.dart';

import '../models/exam.dart';
import '../services/firestore_service.dart';
import '../viewmodels/examination_details_viewmodel.dart';

const kExamMaroon = Color(0xFF990000);
const kExamFemale = Color(0xFFFF8A8A);
const kExamMale = Color(0xFF4A7BFF);

class ExaminationDetailsView extends StatefulWidget {
  final String examId;

  const ExaminationDetailsView({
    super.key,
    required this.examId,
  });

  @override
  State<ExaminationDetailsView> createState() =>
      _ExaminationDetailsViewState();
}

class _ExaminationDetailsViewState
    extends State<ExaminationDetailsView> {
  late final ExaminationDetailsViewModel _viewModel;

  late final Stream<Exam?> _examStream;
  late final Stream<List<Map<String, dynamic>>>
    _invigilatorsStream;

  @override
  void initState() {
    super.initState();

    _viewModel = ExaminationDetailsViewModel(
      examId: widget.examId,
    );

    _examStream = FirestoreService.instance.watchExam(
      widget.examId,
    );

    _invigilatorsStream = FirestoreService.instance.watchInvigilatorsForExam(
      widget.examId,
    );
  }

  @override
  void dispose() {
    _viewModel.dispose();
    super.dispose();
  }

  String _formatDate(BuildContext context, DateTime? date) {
    if (date == null) return 'Not available';

    return MaterialLocalizations.of(context)
        .formatMediumDate(date);
  }

  String _formatTime(BuildContext context, DateTime? date) {
    if (date == null) return 'Not available';

    return MaterialLocalizations.of(context).formatTimeOfDay(
      TimeOfDay.fromDateTime(date),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: kExamMaroon,
        foregroundColor: Colors.white,
        title: const Text(
          'Examination Details',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: StreamBuilder<Exam?>(
        stream: _examStream,
        builder: (context, examSnapshot) {
          if (examSnapshot.connectionState ==
              ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(
                color: kExamMaroon,
              ),
            );
          }

          if (examSnapshot.hasError) {
            debugPrint(
              'EXAMINATION FIRESTORE ERROR: ${examSnapshot.error}',
            );

            return Center(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Text(
                  'Unable to load examination details.\n\n'
                  'Error: ${examSnapshot.error}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.red),
                ),
              ),
            );
          }

          final exam = examSnapshot.data;

          if (exam == null) {
            return const Center(
              child: Text('Examination information not found.'),
            );
          }

          return ListenableBuilder(
            listenable: _viewModel,
            builder: (context, _) {
              return ListView(
                padding: const EdgeInsets.all(18),
                children: [
                  // CURRENT EXAMINATION
                  _sectionTitle('Current Examination'),
                  const SizedBox(height: 14),

                  _buildExaminationCard(context, exam),

                    const SizedBox(height: 28),

                    // ASSIGNED INVIGILATORS
                    _sectionTitle('Assigned Invigilators'),
                    const SizedBox(height: 14),

                    _buildAssignedInvigilators(),

                    const SizedBox(height: 28),

                    // WASHROOM DETAILS
                    _sectionTitle('Washroom Details'),
                  const SizedBox(height: 14),

                  if (_viewModel.isLoading)
                    const Center(
                      child: Padding(
                        padding: EdgeInsets.all(24),
                        child: CircularProgressIndicator(
                          color: kExamMaroon,
                        ),
                      ),
                    )
                  else if (_viewModel.error != null)
                    Center(
                      child: Text(
                        _viewModel.error!,
                        style: const TextStyle(
                          color: Colors.red,
                        ),
                      ),
                    )
                  else
                    _buildWashroomDetails(),

                  const SizedBox(height: 24),
                ],
              );
            },
          );
        },
      ),
    );
  }

  Widget _sectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 20,
        fontWeight: FontWeight.bold,
        color: kExamMaroon,
      ),
    );
  }

  Widget _buildExaminationCard(
    BuildContext context,
    Exam exam,
  ) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Colors.grey.shade300,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            exam.courseName,
            style: const TextStyle(
              fontSize: 21,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 5),

          Text(
            exam.courseCode,
            style: const TextStyle(
              fontSize: 14,
              color: Colors.black54,
            ),
          ),

          const SizedBox(height: 20),

          Row(
            children: [
              Expanded(
                child: _infoItem(
                  Icons.calendar_month,
                  'Date',
                  _formatDate(context, exam.startsAt),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _infoItem(
                  Icons.access_time,
                  'Time',
                  '${_formatTime(context, exam.startsAt)} - '
                      '${_formatTime(context, exam.endsAt)}',
                ),
              ),
            ],
          ),

          const SizedBox(height: 20),

          Row(
            children: [
              Expanded(
                child: _infoItem(
                  Icons.location_on,
                  'Examination Hall',
                  exam.hall,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _infoItem(
                  Icons.map,
                  'Location',
                  exam.location,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _infoItem(
    IconData icon,
    String title,
    String value,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(
              icon,
              size: 17,
              color: kExamMaroon,
            ),
            const SizedBox(width: 5),
            Flexible(
              child: Text(
                title,
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
            ),
          ],
        ),

        const SizedBox(height: 9),

        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(
            horizontal: 11,
            vertical: 12,
          ),
          decoration: BoxDecoration(
            color: Colors.grey.shade100,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            value.isEmpty ? 'Not available' : value,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildWashroomDetails() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Colors.grey.shade300,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Available Washroom Spaces',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),

          const SizedBox(height: 18),

          Row(
            children: [
              Expanded(
                child: _quotaCard(
                  title: 'Female',
                  available: _viewModel.femaleAvailable,
                  color: kExamFemale,
                  icon: Icons.woman,
                ),
              ),

              const SizedBox(width: 14),

              Expanded(
                child: _quotaCard(
                  title: 'Male',
                  available: _viewModel.maleAvailable,
                  color: kExamMale,
                  icon: Icons.man,
                ),
              ),
            ],
          ),

          const SizedBox(height: 14),

          const Center(
            child: Text(
              'Maximum quota: 2 students per gender',
              style: TextStyle(
                fontSize: 12,
                color: Colors.black54,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _quotaCard({
    required String title,
    required int available,
    required Color color,
    required IconData icon,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(
        vertical: 20,
        horizontal: 10,
      ),
      decoration: BoxDecoration(
        color: kExamMaroon,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          Icon(
            icon,
            color: Colors.white,
            size: 32,
          ),

          const SizedBox(height: 8),

          Text(
            title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 17,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 12),

          Container(
            width: 55,
            height: 55,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Text(
              '$available',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 25,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),

          const SizedBox(height: 8),

          const Text(
            'Spaces left',
            style: TextStyle(
              color: Colors.white,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAssignedInvigilators() {
    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: _invigilatorsStream,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(20),
              child: CircularProgressIndicator(
                color: kExamMaroon,
              ),
            ),
          );
        }

        if (snapshot.hasError) {
          debugPrint(
            'INVIGILATOR STREAM ERROR: ${snapshot.error}',
          );

          return const Text(
            'Unable to load assigned invigilators.',
            style: TextStyle(color: Colors.red),
          );
        }

        final invigilators = snapshot.data ?? [];

        if (invigilators.isEmpty) {
          return Container(
            width: double.infinity,
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Text(
              'No invigilators have been assigned '
              'to this examination yet.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.black54,
                fontSize: 13,
              ),
            ),
          );
        }

        return Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: Colors.grey.shade300,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.06),
                blurRadius: 8,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Column(
            children: invigilators.map((invigilator) {
              final name =
                  invigilator['name']?.toString() ?? 'Unknown';

              final universityId =
                  invigilator['universityId']?.toString() ?? '';

              return Padding(
                padding: const EdgeInsets.symmetric(
                  vertical: 10,
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 23,
                      backgroundColor: kExamMaroon,
                      child: Text(
                        name.isNotEmpty
                            ? name[0].toUpperCase()
                            : '?',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 18,
                        ),
                      ),
                    ),

                    const SizedBox(width: 14),

                    Expanded(
                      child: Column(
                        crossAxisAlignment:
                            CrossAxisAlignment.start,
                        children: [
                          Text(
                            name,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                            ),
                          ),

                          const SizedBox(height: 4),

                          Text(
                            universityId.isEmpty
                                ? 'University ID unavailable'
                                : universityId,
                            style: const TextStyle(
                              fontSize: 12,
                              color: Colors.black54,
                            ),
                          ),
                        ],
                      ),
                    ),

                    const Icon(
                      Icons.verified_user,
                      color: kExamMaroon,
                      size: 20,
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        );
      },
    );
  }

}
