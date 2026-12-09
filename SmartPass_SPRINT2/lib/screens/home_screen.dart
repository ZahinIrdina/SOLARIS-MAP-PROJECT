import 'package:material_ui/material_ui.dart';
import '../models/exam.dart';
import '../models/user_profile.dart';
import '../widgets/greeting_card.dart';
import '../widgets/home_tile.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({
    super.key,
    required this.profile,
    required this.exam,
    required this.loading,
    required this.onOpenExamSlip,
    required this.onOpenWashroomHistory,
  });

  final UserProfile profile;
  final Exam? exam;
  final bool loading;
  final VoidCallback onOpenExamSlip;
  final VoidCallback onOpenWashroomHistory;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 16, 14, 16),
      children: [
        GreetingCard(profile: profile, exam: exam, loading: loading),
        const SizedBox(height: 12),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 1.15,
          children: [
            HomeTile(
              icon: Icons.description_outlined,
              title: 'Examination\nSlip',
              onTap: onOpenExamSlip,
            ),
            HomeTile(
              icon: Icons.history,
              title: 'Washroom\nBreak History',
              onTap: onOpenWashroomHistory,
            ),
          ],
        ),
      ],
    );
  }
}
