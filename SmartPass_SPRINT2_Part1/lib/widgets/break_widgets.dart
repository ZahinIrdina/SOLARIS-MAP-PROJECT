import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../theme/app_theme.dart';
import '../viewmodels/hall_movement_viewmodel.dart';
import '../views/hall_movement_view.dart';
import '../views/invigilator_dashboard.dart' show ProfilePage;

/// Colours for the Real-Time Break Monitoring pages (from the wireframes).
class BreakColors {
  static const maroon = Color(0xFF990000);
  static const darkMaroon = Color(0xFF6E0000);
  static const pinkSoft = Color(0xFFFBE4E4); // Female tile, chips, avatars
  static const blueSoft = Color(0xFFE4ECFB); // Male tile
  static const female = Color(0xFFFF8A8A);
  static const male = Color(0xFF4A7BFF);
  static const grey = Color(0xFF8C8C8C);
  static const divider = Color(0xFFE6E6E6);
  static const segmentBg = Color(0xFFF1F1F1);
}

/// mm:ss, e.g. 8:42 / 15:00. Hours are folded in as minutes (75:10).
String mmss(Duration d, {bool padMinutes = false}) {
  final m = d.inMinutes;
  final s = (d.inSeconds % 60).toString().padLeft(2, '0');
  return '${padMinutes ? m.toString().padLeft(2, '0') : m}:$s';
}

/// Maroon app bar with a serif title and back chevron, as in the wireframe.
PreferredSizeWidget breakAppBar(
  BuildContext context,
  String title, {
  IconData? actionIcon,
  VoidCallback? onAction,
  PreferredSizeWidget? bottom,
}) {
  return AppBar(
    backgroundColor: BreakColors.maroon,
    foregroundColor: Colors.white,
    titleSpacing: 0,
    leading: IconButton(
      icon: const Icon(Icons.chevron_left, size: 30),
      onPressed: () => Navigator.of(context).maybePop(),
    ),
    title: Text(
      title,
      style: AppFonts.serif(
        size: 19,
        weight: FontWeight.w700,
        color: Colors.white,
      ),
    ),
    actions: [
      if (actionIcon != null)
        IconButton(icon: Icon(actionIcon), onPressed: onAction),
    ],
    bottom: bottom,
  );
}

/// Light-pink circle with maroon initials ("NS").
class InitialsAvatar extends StatelessWidget {
  const InitialsAvatar(this.initials, {super.key, this.radius = 18});
  final String initials;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return CircleAvatar(
      radius: radius,
      backgroundColor: BreakColors.pinkSoft,
      child: Text(
        initials,
        style: TextStyle(
          color: BreakColors.maroon,
          fontWeight: FontWeight.w700,
          fontSize: radius * 0.72,
        ),
      ),
    );
  }
}

/// Rounded timer badge on the right of each student row.
class TimePill extends StatelessWidget {
  const TimePill(this.text, {super.key, this.dark = false, this.grey = false});
  final String text;
  final bool dark; // overtime
  final bool grey; // finished break

  @override
  Widget build(BuildContext context) {
    final bg = grey
        ? const Color(0xFFF0F0F0)
        : dark
        ? BreakColors.darkMaroon
        : BreakColors.maroon;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: grey ? Colors.black87 : Colors.white,
          fontWeight: FontWeight.w700,
          fontSize: 14,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );
  }
}

/// Row used by Active Out and Total Breaks: avatar · name / matric · pill.
class BreakStudentRow extends StatelessWidget {
  const BreakStudentRow({
    super.key,
    required this.initials,
    required this.name,
    required this.matric,
    required this.time,
    this.overtime = false,
    this.finished = false,
    this.onTap,
  });

  final String initials;
  final String name;
  final String matric;
  final String time;
  final bool overtime;
  final bool finished;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Row(
          children: [
            InitialsAvatar(initials),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text.rich(
                    TextSpan(
                      text: matric,
                      style: const TextStyle(
                        color: BreakColors.grey,
                        fontSize: 12.5,
                      ),
                      children: [
                        if (overtime)
                          const TextSpan(
                            text: ' · Overtime',
                            style: TextStyle(
                              color: BreakColors.maroon,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            TimePill(time, dark: overtime && !finished, grey: finished),
          ],
        ),
      ),
    );
  }
}

/// Small grey section heading ("Female", "Male", "Finished breaks").
class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {super.key, this.bold = false});
  final String text;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Text(
        text,
        style: TextStyle(
          color: bold ? Colors.black87 : BreakColors.grey,
          fontSize: bold ? 15 : 13,
          fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
        ),
      ),
    );
  }
}

/// Label on the left, value on the right ("Time out      10:12 AM").
class DetailRow extends StatelessWidget {
  const DetailRow(this.label, this.value, {super.key, this.valueColor});
  final String label;
  final Widget value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 7),
      child: Row(
        children: [
          Text(
            label,
            style: const TextStyle(color: BreakColors.grey, fontSize: 14.5),
          ),
          const Spacer(),
          DefaultTextStyle.merge(
            style: TextStyle(
              color: valueColor ?? Colors.black87,
              fontWeight: FontWeight.w700,
              fontSize: 14.5,
            ),
            child: value,
          ),
        ],
      ),
    );
  }
}

/// Bottom navigation with the three maroon circles (book · home · profile),
/// same look as the invigilator dashboard.
class BreakBottomNav extends StatelessWidget {
  const BreakBottomNav({super.key, this.onBook, this.onHome, this.onProfile});

  final VoidCallback? onBook;
  final VoidCallback? onHome;
  final VoidCallback? onProfile;

  Widget _item(IconData icon, VoidCallback? onTap) {
    return GestureDetector(
      onTap: onTap,
      child: CircleAvatar(
        radius: 20,
        backgroundColor: BreakColors.maroon,
        child: Icon(icon, color: Colors.white),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    void home() => Navigator.of(context).popUntil((route) => route.isFirst);
    void book() => Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ChangeNotifierProvider(
          create: (_) => HallMovementViewModel(),
          child: const HallMovementView(),
        ),
      ),
    );
    void profile() => Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => const ProfilePage(roleLabel: 'Invigilator'),
      ),
    );
    return SafeArea(
      top: false,
      child: Container(
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: BreakColors.divider)),
        ),
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            _item(Icons.menu_book, onBook ?? book),
            _item(Icons.home, onHome ?? home),
            _item(Icons.person, onProfile ?? profile),
          ],
        ),
      ),
    );
  }
}

/// Pink/blue donut for female vs male break counts.
class GenderDonut extends StatelessWidget {
  const GenderDonut({
    super.key,
    required this.female,
    required this.male,
    this.size = 76,
  });
  final int female;
  final int male;
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _DonutPainter(female: female, male: male),
      ),
    );
  }
}

class _DonutPainter extends CustomPainter {
  _DonutPainter({required this.female, required this.male});
  final int female;
  final int male;

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = size.width * 0.17;
    final rect = (Offset.zero & size).deflate(stroke / 2);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke;
    final total = female + male;
    if (total == 0) {
      canvas.drawArc(
        rect,
        0,
        2 * pi,
        false,
        paint..color = BreakColors.divider,
      );
      return;
    }
    final fSweep = 2 * pi * female / total;
    canvas.drawArc(
      rect,
      pi / 2,
      fSweep,
      false,
      paint..color = BreakColors.female,
    );
    canvas.drawArc(
      rect,
      pi / 2 + fSweep,
      2 * pi - fSweep,
      false,
      paint..color = BreakColors.male,
    );
  }

  @override
  bool shouldRepaint(covariant _DonutPainter old) =>
      old.female != female || old.male != male;
}

/// Circular elapsed-time ring on the Break Detail page.
class ElapsedRing extends StatelessWidget {
  const ElapsedRing({
    super.key,
    required this.progress,
    required this.overtime,
    required this.center,
    required this.caption,
    this.size = 150,
  });

  final double progress; // 0..1 of the time limit
  final bool overtime;
  final String center;
  final String caption;
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _RingPainter(progress: progress, overtime: overtime),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                center,
                style: const TextStyle(
                  fontSize: 36,
                  fontWeight: FontWeight.w700,
                  color: Colors.black87,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
              Text(
                caption,
                style: TextStyle(
                  fontSize: overtime ? 14 : 14,
                  color: overtime ? BreakColors.maroon : BreakColors.grey,
                  fontWeight: overtime ? FontWeight.w700 : FontWeight.w400,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({required this.progress, required this.overtime});
  final double progress;
  final bool overtime;

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = overtime ? size.width * 0.07 : size.width * 0.055;
    final rect = (Offset.zero & size).deflate(stroke / 2);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = stroke;

    if (overtime) {
      canvas.drawArc(
        rect,
        0,
        2 * pi,
        false,
        paint..color = BreakColors.darkMaroon,
      );
      return;
    }
    canvas.drawArc(rect, 0, 2 * pi, false, paint..color = BreakColors.divider);
    canvas.drawArc(
      rect,
      -pi / 2,
      2 * pi * progress.clamp(0.0, 1.0),
      false,
      paint..color = BreakColors.maroon,
    );
  }

  @override
  bool shouldRepaint(covariant _RingPainter old) =>
      old.progress != progress || old.overtime != overtime;
}

/// "• OUT OF HALL" / "• OVERTIME" status pill. Also used for
/// "• BACK IN HALL" on finished breaks.
class StatusPill extends StatelessWidget {
  const StatusPill({super.key, this.overtime = false, this.label});
  final bool overtime;
  final String? label; // overrides the text (grey style)

  @override
  Widget build(BuildContext context) {
    final neutral = label != null;
    final fg = neutral
        ? Colors.black54
        : overtime
        ? Colors.white
        : BreakColors.maroon;
    final bg = neutral
        ? const Color(0xFFF0F0F0)
        : overtime
        ? BreakColors.maroon
        : BreakColors.pinkSoft;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: fg, shape: BoxShape.circle),
          ),
          const SizedBox(width: 5),
          Text(
            label ?? (overtime ? 'OVERTIME' : 'OUT OF HALL'),
            style: TextStyle(
              color: fg,
              fontWeight: FontWeight.w800,
              fontSize: 12.5,
              letterSpacing: 0.3,
            ),
          ),
        ],
      ),
    );
  }
}

/// "✓ Checked" / "✗ Not checked" for the metal detector row.
class CheckedValue extends StatelessWidget {
  const CheckedValue(this.checked, {super.key});
  final bool checked;

  @override
  Widget build(BuildContext context) {
    final color = checked ? Colors.black87 : BreakColors.maroon;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(checked ? Icons.check : Icons.close, size: 16, color: color),
        const SizedBox(width: 3),
        Text(
          checked ? 'Checked' : 'Not checked',
          style: TextStyle(color: color),
        ),
      ],
    );
  }
}
