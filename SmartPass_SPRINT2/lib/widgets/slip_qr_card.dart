import 'package:material_ui/material_ui.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../models/user_profile.dart';
import '../theme/app_theme.dart';

/// QR of the student's matric number. The invigilator scans this at
/// check-out (scanning itself is Sprint 3).
class SlipQrCard extends StatelessWidget {
  const SlipQrCard({super.key, required this.profile});

  final UserProfile profile;

  @override
  Widget build(BuildContext context) {
    final matric = profile.idNumber;
    if (matric.isEmpty) return const SizedBox.shrink();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.maroon, width: 1.5),
      ),
      child: Column(
        children: [
          Text(
            'Examination QR',
            style: AppFonts.serif(
              size: 16,
              weight: FontWeight.w700,
              color: AppColors.maroon,
            ),
          ),
          const SizedBox(height: 12),
          QrImageView(data: matric, size: 170, backgroundColor: Colors.white),
          const SizedBox(height: 6),
          Text(
            matric,
            style: AppFonts.sans(size: 14, weight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Text(
            'Show this QR to the invigilator',
            style: AppFonts.sans(size: 12, color: AppColors.labelGrey),
          ),
        ],
      ),
    );
  }
}
