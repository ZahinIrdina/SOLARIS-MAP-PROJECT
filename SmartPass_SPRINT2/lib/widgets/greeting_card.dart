import 'package:material_ui/material_ui.dart';

import '../models/exam.dart';
import '../models/user_profile.dart';
import '../theme/app_theme.dart';
import '../utils/format.dart';
import 'profile_avatar.dart';

/// Dark-grey card: avatar, "Good Morning, `name`" and today's exam venue.
class GreetingCard extends StatelessWidget {
  const GreetingCard({
    super.key,
    required this.profile,
    required this.exam,
    this.loading = false,
  });

  final UserProfile profile;
  final Exam? exam;
  final bool loading;

  String _subtitle() {
    final e = exam;
    if (e == null) return loading ? '' : 'No exam assigned yet.';

    final student = profile.isStudent;
    final lead = e.isToday
        ? (student ? "Today's exam is at" : 'Today you invigilate at')
        : (student ? 'Your next exam is at' : 'Your next session is at');

    final venue = [
      e.hall,
      if (student) profile.seat,
    ].where((s) => s.trim().isNotEmpty).join(', ');

    if (venue.isEmpty) return '$lead ${e.location}'.trim();
    if (e.location.isEmpty) return '$lead $venue';
    return '$lead $venue,\n${e.location}';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.maroon,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          ProfileAvatar(size: 60, photoUrl: profile.photoUrl),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '${greetingFor(DateTime.now())}, ${profile.firstName}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppFonts.sans(
                    size: 18,
                    weight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _subtitle(),
                  style: AppFonts.sans(size: 11, color: Colors.white),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
