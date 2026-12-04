import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/break_record.dart';
import '../viewmodels/break_monitoring_viewmodel.dart';
import '../widgets/break_widgets.dart';
import 'active_out_view.dart';
import 'break_detail_view.dart';

/// Total Breaks – washroom break statistics for the exam day (FR08).
///
/// Open with:
/// ```dart
/// ChangeNotifierProvider(
///   create: (_) => BreakMonitoringViewModel(examId: examId),
///   child: const TotalBreaksView(),
/// )
/// ```
class TotalBreaksView extends StatelessWidget {
  const TotalBreaksView({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<BreakMonitoringViewModel>();

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: breakAppBar(
        context,
        'Total Breaks',
        actionIcon: Icons.adjust,
        // Jump to the students that are out right now.
        onAction: () => Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => ChangeNotifierProvider.value(
              value: vm,
              child: const ActiveOutView(),
            ),
          ),
        ),
      ),
      bottomNavigationBar: const BreakBottomNav(),
      body: vm.isLoading
          ? const Center(
              child: CircularProgressIndicator(color: BreakColors.maroon),
            )
          : ListView(
              padding: const EdgeInsets.only(bottom: 16),
              children: [
                _ContextChip(vm: vm),
                const Divider(height: 1, color: BreakColors.divider),
                _Headline(vm: vm),
                const Divider(height: 1, color: BreakColors.divider),
                _Stats(vm: vm),
                const Divider(height: 1, color: BreakColors.divider),
                const SectionLabel('Peak times', bold: true),
                _PeakChart(buckets: vm.peakTimes),
                const Divider(height: 1, color: BreakColors.divider),
                const SectionLabel('Finished breaks'),
                if (vm.finished.isEmpty)
                  const Padding(
                    padding: EdgeInsets.fromLTRB(16, 4, 16, 8),
                    child: Text(
                      'No finished breaks yet',
                      style: TextStyle(color: BreakColors.grey, fontSize: 13),
                    ),
                  )
                else
                  ...vm.finished.map((b) => _finishedRow(context, vm, b)),
              ],
            ),
    );
  }

  Widget _finishedRow(
    BuildContext context,
    BreakMonitoringViewModel vm,
    BreakRecord b,
  ) {
    return BreakStudentRow(
      initials: b.initials,
      name: b.studentName,
      matric: b.studentId,
      time: mmss(b.elapsed(vm.now)),
      overtime: vm.isOvertime(b),
      finished: true,
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) =>
              BreakDetailView(breakId: b.id, overtimeLimit: vm.overtimeLimit),
        ),
      ),
    );
  }
}

/// "Today · SCSJ3553 · DK8"
class _ContextChip extends StatelessWidget {
  const _ContextChip({required this.vm});
  final BreakMonitoringViewModel vm;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            color: const Color(0xFFF0F0F0),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Text(
            'Today · ${vm.courseCode} · ${vm.hall}',
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: Colors.black54,
            ),
          ),
        ),
      ),
    );
  }
}

/// Big "12 breaks today" with the gender donut.
class _Headline extends StatelessWidget {
  const _Headline({required this.vm});
  final BreakMonitoringViewModel vm;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 20, 14),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${vm.totalToday}',
                  style: const TextStyle(
                    fontSize: 42,
                    height: 1.1,
                    fontWeight: FontWeight.w800,
                    color: Colors.black87,
                  ),
                ),
                const Text(
                  'breaks today',
                  style: TextStyle(color: BreakColors.grey, fontSize: 14),
                ),
                const SizedBox(height: 2),
                Text(
                  '${vm.femaleToday} female · ${vm.maleToday} male',
                  style: const TextStyle(
                    color: BreakColors.grey,
                    fontSize: 13.5,
                  ),
                ),
              ],
            ),
          ),
          GenderDonut(female: vm.femaleToday, male: vm.maleToday),
        ],
      ),
    );
  }
}

/// Average · Longest · Overtime
class _Stats extends StatelessWidget {
  const _Stats({required this.vm});
  final BreakMonitoringViewModel vm;

  @override
  Widget build(BuildContext context) {
    Widget stat(String label, String value, {Color? color}) => Expanded(
      child: Column(
        children: [
          Text(
            label,
            style: const TextStyle(color: BreakColors.grey, fontSize: 13),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w700,
              color: color ?? Colors.black87,
            ),
          ),
        ],
      ),
    );

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          stat('Average', mmss(vm.averageToday)),
          stat('Longest', mmss(vm.longestToday)),
          stat('Overtime', '${vm.overtimeToday}', color: BreakColors.maroon),
        ],
      ),
    );
  }
}

/// Bars per 30 minutes – the busiest slot is maroon, the rest light pink.
class _PeakChart extends StatelessWidget {
  const _PeakChart({required this.buckets});
  final List<PeakBucket> buckets;

  String _label(DateTime t) =>
      '${t.hour > 12 ? t.hour - 12 : (t.hour == 0 ? 12 : t.hour)}:'
      '${t.minute.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    if (buckets.isEmpty) {
      return const Padding(
        padding: EdgeInsets.fromLTRB(16, 4, 16, 14),
        child: Text(
          'No departures recorded today',
          style: TextStyle(color: BreakColors.grey, fontSize: 13),
        ),
      );
    }
    final maxCount = buckets
        .map((b) => b.count)
        .reduce((a, b) => a > b ? a : b);
    const maxBar = 64.0;
    const minBar = 22.0;

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
      child: SizedBox(
        height: maxBar + 26,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: buckets.map((b) {
            final isPeak = maxCount > 0 && b.count == maxCount;
            final h = maxCount == 0
                ? minBar
                : minBar + (maxBar - minBar) * b.count / maxCount;
            return Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Tooltip(
                    message: '${b.count} break(s)',
                    child: Container(
                      margin: const EdgeInsets.symmetric(horizontal: 10),
                      height: h,
                      decoration: BoxDecoration(
                        color: isPeak
                            ? BreakColors.maroon
                            : const Color(0xFFF5D3D3),
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _label(b.start),
                    style: const TextStyle(
                      fontSize: 12,
                      color: BreakColors.grey,
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
        ),
      ),
    );
  }
}
