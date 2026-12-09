import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/break_record.dart';
import '../viewmodels/break_monitoring_viewmodel.dart';
import '../widgets/break_widgets.dart';
import 'break_detail_view.dart';

/// Active Out – students currently outside the examination hall (FR07).
///
/// Open with:
/// ```dart
/// ChangeNotifierProvider(
///   create: (_) => BreakMonitoringViewModel(examId: examId),
///   child: const ActiveOutView(),
/// )
/// ```
class ActiveOutView extends StatelessWidget {
  const ActiveOutView({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<BreakMonitoringViewModel>();

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: breakAppBar(context, 'Active Out'),
      bottomNavigationBar: const BreakBottomNav(),
      body: vm.isLoading
          ? const Center(
              child: CircularProgressIndicator(color: BreakColors.maroon),
            )
          : ListView(
              padding: const EdgeInsets.only(bottom: 16),
              children: [
                if (vm.error != null) _ErrorBanner(vm.error!),
                _QuotaTiles(vm: vm),
                const Divider(height: 1, color: BreakColors.divider),
                _LongestAverage(vm: vm),
                const Divider(height: 1, color: BreakColors.divider),
                _GenderSegment(vm: vm),
                const SizedBox(height: 4),
                ..._studentSections(context, vm),
                const Divider(height: 24, color: BreakColors.divider),
                const Center(
                  child: Text(
                    'Tap a student to open the detail',
                    style: TextStyle(color: BreakColors.grey, fontSize: 13),
                  ),
                ),
              ],
            ),
    );
  }

  List<Widget> _studentSections(
    BuildContext context,
    BreakMonitoringViewModel vm,
  ) {
    final showFemale = vm.filter != GenderFilter.male;
    final showMale = vm.filter != GenderFilter.female;

    Widget row(BreakRecord b) {
      final over = vm.isOvertime(b);
      return BreakStudentRow(
        initials: b.initials,
        name: b.studentName,
        matric: b.studentId,
        time: mmss(b.elapsed(vm.now)),
        overtime: over,
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) =>
                BreakDetailView(breakId: b.id, overtimeLimit: vm.overtimeLimit),
          ),
        ),
      );
    }

    List<Widget> section(String title, List<BreakRecord> list) => [
      SectionLabel(title),
      if (list.isEmpty)
        const Padding(
          padding: EdgeInsets.fromLTRB(16, 2, 16, 8),
          child: Text(
            'No one out',
            style: TextStyle(color: BreakColors.grey, fontSize: 13),
          ),
        )
      else
        ...list.map(row),
    ];

    return [
      if (showFemale) ...section('Female', vm.activeFemale),
      if (showFemale && showMale)
        const Divider(
          height: 8,
          indent: 16,
          endIndent: 16,
          color: BreakColors.divider,
        ),
      if (showMale) ...section('Male', vm.activeMale),
    ];
  }
}

/// "Out now 3 / Female 2/2 Full / Male 1/2 1 free"
class _QuotaTiles extends StatelessWidget {
  const _QuotaTiles({required this.vm});
  final BreakMonitoringViewModel vm;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
      child: Row(
        children: [
          Expanded(
            child: _Tile(
              label: 'Out now',
              value: '${vm.outNow}',
              note: vm.activeOvertime > 0
                  ? '${vm.activeOvertime} overtime'
                  : 'on time',
              background: const Color(0xFFF6F6F6),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _Tile(
              label: 'Female',
              value: '${vm.femaleOut}/${vm.quota}',
              note: vm.femaleFull ? 'Full' : '${vm.femaleFree} free',
              background: BreakColors.pinkSoft,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _Tile(
              label: 'Male',
              value: '${vm.maleOut}/${vm.quota}',
              note: vm.maleFull ? 'Full' : '${vm.maleFree} free',
              background: BreakColors.blueSoft,
            ),
          ),
        ],
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({
    required this.label,
    required this.value,
    required this.note,
    required this.background,
  });
  final String label;
  final String value;
  final String note;
  final Color background;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        children: [
          Text(
            label,
            style: const TextStyle(color: BreakColors.grey, fontSize: 13),
          ),
          Text(
            value,
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w700,
              color: Colors.black87,
            ),
          ),
          Text(
            note,
            style: const TextStyle(
              color: BreakColors.maroon,
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

/// "Longest 15:00      Average 8:30"
class _LongestAverage extends StatelessWidget {
  const _LongestAverage({required this.vm});
  final BreakMonitoringViewModel vm;

  @override
  Widget build(BuildContext context) {
    Widget item(String label, String value, Color color) => Text.rich(
      TextSpan(
        text: '$label ',
        style: const TextStyle(color: BreakColors.grey, fontSize: 14),
        children: [
          TextSpan(
            text: value,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w700,
              fontSize: 17,
            ),
          ),
        ],
      ),
    );

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          item('Longest', mmss(vm.longestActive), Colors.black87),
          item('Average', mmss(vm.averageActive), BreakColors.maroon),
        ],
      ),
    );
  }
}

/// All / Female / Male segmented filter.
class _GenderSegment extends StatelessWidget {
  const _GenderSegment({required this.vm});
  final BreakMonitoringViewModel vm;

  @override
  Widget build(BuildContext context) {
    Widget seg(String text, GenderFilter f) {
      final selected = vm.filter == f;
      return Expanded(
        child: GestureDetector(
          onTap: () => vm.setFilter(f),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            padding: const EdgeInsets.symmetric(vertical: 7),
            decoration: BoxDecoration(
              color: selected ? BreakColors.maroon : Colors.transparent,
              borderRadius: BorderRadius.circular(20),
            ),
            alignment: Alignment.center,
            child: Text(
              text,
              style: TextStyle(
                color: selected ? Colors.white : Colors.black54,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                fontSize: 14,
              ),
            ),
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Container(
        decoration: BoxDecoration(
          color: BreakColors.segmentBg,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          children: [
            seg('All', GenderFilter.all),
            seg('Female', GenderFilter.female),
            seg('Male', GenderFilter.male),
          ],
        ),
      ),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner(this.message);
  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 12, 12, 0),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: BreakColors.pinkSoft,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        'Could not load live data: $message',
        style: const TextStyle(color: BreakColors.maroon, fontSize: 12),
      ),
    );
  }
}
