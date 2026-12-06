import 'package:material_ui/material_ui.dart';

import '../models/exam.dart';
import '../models/exam_slip_data.dart';
import '../models/user_profile.dart';
import '../theme/app_theme.dart';
import 'exam_slip_detail_screen.dart';

/// Step 1 of the slip flow: choose a session. Tapping one opens the slip
/// for that session (subjects + QR). [exam] / [loading] are kept so the
/// shell does not need to change.
class ExamSlipScreen extends StatelessWidget {
  const ExamSlipScreen({
    super.key,
    required this.profile,
    required this.exam,
    required this.loading,
  });

  final UserProfile profile;
  final Exam? exam;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
      children: [
        Text(
          'Session',
          style: AppFonts.serif(size: 18, color: AppColors.charcoal),
        ),
        const SizedBox(height: 6),
        const Divider(color: AppColors.divider, height: 1),
        const SizedBox(height: 16),
        for (final s in sampleSlipSessions)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Material(
              color: AppColors.maroon,
              borderRadius: BorderRadius.circular(16),
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute<void>(
                    builder: (_) =>
                        ExamSlipDetailScreen(profile: profile, session: s),
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 18,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          s.label,
                          style: AppFonts.serif(
                            size: 20,
                            weight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      const Icon(Icons.chevron_right, color: Colors.white),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
