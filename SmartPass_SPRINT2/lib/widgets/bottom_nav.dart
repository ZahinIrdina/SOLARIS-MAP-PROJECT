import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// Three maroon circles (exam slip / home / profile) under a thin divider.
class AppBottomNav extends StatelessWidget {
  const AppBottomNav({
    super.key,
    required this.currentIndex,
    required this.onTap,
  });

  final int currentIndex;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            _NavCircle(
              icon: Icons.menu_book,
              label: 'Examination slip',
              selected: currentIndex == 0,
              onTap: () => onTap(0),
            ),
            _NavCircle(
              icon: Icons.home,
              label: 'Home',
              selected: currentIndex == 1,
              onTap: () => onTap(1),
            ),
            _NavCircle(
              icon: Icons.person,
              label: 'Profile',
              selected: currentIndex == 2,
              onTap: () => onTap(2),
            ),
          ],
        ),
      ),
    );
  }
}

class _NavCircle extends StatelessWidget {
  const _NavCircle({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: label,
      child: GestureDetector(
        onTap: onTap,
        child: CircleAvatar(
          radius: 20,
          backgroundColor: AppColors.maroon,
          child: Icon(icon, color: selected ? Colors.white : Colors.white70),
        ),
      ),
    );
  }
}
