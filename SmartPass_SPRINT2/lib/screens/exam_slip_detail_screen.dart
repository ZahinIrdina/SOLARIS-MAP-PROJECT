import 'package:material_ui/material_ui.dart';

import '../models/exam_slip_data.dart';
import '../models/user_profile.dart';
import '../services/slip_pdf_service.dart';
import '../theme/app_theme.dart';
import '../widgets/app_header.dart';
import '../widgets/slip_qr_card.dart';

/// Step 2: the slip for one session – registered subjects, QR code and
/// a "Download Slip" button.
class ExamSlipDetailScreen extends StatefulWidget {
  const ExamSlipDetailScreen({
    super.key,
    required this.profile,
    required this.session,
  });

  final UserProfile profile;
  final SlipSession session;

  @override
  State<ExamSlipDetailScreen> createState() => _ExamSlipDetailScreenState();
}

class _ExamSlipDetailScreenState extends State<ExamSlipDetailScreen> {
  bool _busy = false;

  Future<void> _download() async {
    setState(() => _busy = true);
    try {
      await SlipPdfService.download(widget.profile, widget.session);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Could not create PDF: $e')));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.profile;
    final s = widget.session;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: const AppHeader(title: 'Examination Slip', showBack: true),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
              children: [
                Text(
                  s.label,
                  style: AppFonts.serif(size: 20, color: AppColors.charcoal),
                ),
                const SizedBox(height: 6),
                const Divider(color: AppColors.divider, height: 1),
                const SizedBox(height: 14),
                _RegistrationCard(profile: p, session: s),
                const SizedBox(height: 16),
                SlipQrCard(profile: p),
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 4, 18, 14),
              child: SizedBox(
                width: double.infinity,
                height: 50,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.maroon,
                  ),
                  onPressed: _busy ? null : _download,
                  icon: _busy
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.download),
                  label: const Text('Download Slip'),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RegistrationCard extends StatelessWidget {
  const _RegistrationCard({required this.profile, required this.session});

  final UserProfile profile;
  final SlipSession session;

  Widget _info(String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 3),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 100,
          child: Text(
            label,
            style: AppFonts.sans(size: 12, color: AppColors.labelGrey),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: AppFonts.sans(size: 13, weight: FontWeight.w700),
          ),
        ),
      ],
    ),
  );

  Widget _row(
    String a,
    String b,
    String c,
    String d, {
    bool header = false,
  }) {
    final style = AppFonts.sans(
      size: 12,
      weight: header ? FontWeight.w700 : FontWeight.w400,
    );
    return Container(
      color: header ? AppColors.placeholder : null,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: 68, child: Text(a, style: style)),
          Expanded(child: Text(b, style: style)),
          SizedBox(width: 30, child: Text(c, style: style)),
          SizedBox(
            width: 36,
            child: Text(d, style: style, textAlign: TextAlign.right),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = profile;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.divider, width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Image.asset(
                'assets/images/utm_logo.png',
                height: 38,
                errorBuilder: (_, _, _) => const SizedBox(height: 38),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'UNIVERSITI TEKNOLOGI MALAYSIA\nEXAMINATION SLIP',
                  style: AppFonts.sans(size: 11, weight: FontWeight.w700),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _info('Name', p.fullName),
          _info('Matric Number', p.idNumber),
          if (p.faculty.isNotEmpty) _info('Faculty', p.faculty),
          _info('Session', session.session),
          _info('Semester', session.semester),
          const SizedBox(height: 10),
          _row('Code', 'Course Title', 'Sec', 'Credit', header: true),
          for (final c in session.courses)
            _row(c.code, c.title, c.section, '${c.credits}'),
          const Divider(color: AppColors.divider, height: 14),
          Align(
            alignment: Alignment.centerRight,
            child: Text(
              'Total credits: ${session.totalCredits}',
              style: AppFonts.sans(size: 12, weight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}
