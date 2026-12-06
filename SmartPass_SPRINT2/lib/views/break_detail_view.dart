import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/break_record.dart';
import '../utils/format.dart';
import '../viewmodels/break_detail_viewmodel.dart';
import '../widgets/break_widgets.dart';
import 'invigilator_dashboard.dart' show PlaceholderPage;

/// Break Detail – one student's active washroom break (FR10, FR11, FR12).
///
/// * Out of hall: elapsed ring, time out, approved by, metal detector,
///   note / flag, End Session.
/// * Overtime: red banner, OVERTIME ring, time limit, flag, End Session
///   and Alert in Chat.
/// * End Session opens a sheet to pick the reason and add a note.
class BreakDetailView extends StatelessWidget {
  const BreakDetailView({
    super.key,
    required String this.breakId,
    this.overtimeLimit = const Duration(minutes: 15),
  }) : examId = null,
       matric = null;

  /// Used from the dashboard where only the matric number is known.
  const BreakDetailView.forStudent({
    super.key,
    required String this.examId,
    required String this.matric,
    this.overtimeLimit = const Duration(minutes: 15),
  }) : breakId = null;

  final String? breakId;
  final String? examId;
  final String? matric;
  final Duration overtimeLimit;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => breakId != null
          ? BreakDetailViewModel.byId(breakId!, overtimeLimit: overtimeLimit)
          : BreakDetailViewModel.byStudent(
              examId!,
              matric!,
              overtimeLimit: overtimeLimit,
            ),
      child: const BreakDetailBody(),
    );
  }
}

/// The page itself; needs a [BreakDetailViewModel] above it.
class BreakDetailBody extends StatelessWidget {
  const BreakDetailBody({super.key});

  void _openChat(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => const PlaceholderPage(title: 'In-App Chat'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<BreakDetailViewModel>();
    final b = vm.record;
    final overtimeNow = b != null && b.isActive && vm.isOvertime;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: breakAppBar(
        context,
        'Break Detail',
        actionIcon: Icons.chat_bubble_outline,
        onAction: () => _openChat(context),
        bottom: overtimeNow ? const _OvertimeBanner() : null,
      ),
      bottomNavigationBar: const BreakBottomNav(),
      body: () {
        if (vm.isLoading) {
          return const Center(
            child: CircularProgressIndicator(color: BreakColors.maroon),
          );
        }
        if (vm.error != null) {
          return _Message(
            icon: Icons.error_outline,
            text: 'Could not load this break.\n${vm.error}',
          );
        }
        if (b == null) {
          return const _Message(
            icon: Icons.check_circle_outline,
            text: 'This student has no active washroom break.',
          );
        }
        return ListView(
          padding: const EdgeInsets.only(bottom: 20),
          children: [
            _StudentHeader(b: b),
            const Divider(height: 1, color: BreakColors.divider),
            const SizedBox(height: 14),
            if (b.isActive) ...[
              Center(child: StatusPill(overtime: overtimeNow)),
              const SizedBox(height: 12),
              Center(
                child: ElapsedRing(
                  progress: vm.progress,
                  overtime: overtimeNow,
                  center: mmss(vm.elapsed, padMinutes: true),
                  caption: overtimeNow ? '+${mmss(vm.overBy)} over' : 'elapsed',
                ),
              ),
              const SizedBox(height: 14),
              const Divider(height: 1, color: BreakColors.divider),
              const SizedBox(height: 6),
              if (overtimeNow) ..._overtimeRows(vm, b) else ..._normalRows(b),
              const SizedBox(height: 8),
              const Divider(height: 1, color: BreakColors.divider),
              const SizedBox(height: 18),
              _Actions(overtime: overtimeNow),
            ] else
              ..._finishedRows(vm, b),
          ],
        );
      }(),
    );
  }

  List<Widget> _normalRows(BreakRecord b) => [
    DetailRow('Time out', Text(formatTime(b.outAt))),
    DetailRow('Approved by', Text(b.approvedBy)),
    DetailRow('Metal detector', CheckedValue(b.metalDetectorChecked)),
    const SizedBox(height: 6),
    _NoteField(initial: b.note),
  ];

  List<Widget> _overtimeRows(BreakDetailViewModel vm, BreakRecord b) => [
    DetailRow('Time out', Text(formatTime(b.outAt))),
    DetailRow('Time limit', Text(mmss(vm.overtimeLimit, padMinutes: true))),
    DetailRow(
      'Flag',
      Text(b.alertSent ? 'Overtime · Alert sent' : 'Overtime'),
      valueColor: BreakColors.maroon,
    ),
    if (b.note.isNotEmpty) DetailRow('Note', Text(b.note)),
  ];

  /// Shown when a finished break is opened from Total Breaks.
  List<Widget> _finishedRows(BreakDetailViewModel vm, BreakRecord b) {
    final over = vm.isOvertime;
    return [
      const Center(child: StatusPill(label: 'BACK IN HALL')),
      const SizedBox(height: 12),
      Center(
        child: ElapsedRing(
          progress: vm.progress,
          overtime: over,
          center: mmss(vm.elapsed, padMinutes: true),
          caption: 'total',
        ),
      ),
      const SizedBox(height: 14),
      const Divider(height: 1, color: BreakColors.divider),
      const SizedBox(height: 6),
      DetailRow('Time out', Text(formatTime(b.outAt))),
      if (b.inAt != null) DetailRow('Time in', Text(formatTime(b.inAt!))),
      DetailRow('Approved by', Text(b.approvedBy)),
      DetailRow('Metal detector', CheckedValue(b.metalDetectorChecked)),
      if (b.endReason.isNotEmpty) DetailRow('Reason', Text(b.endReason)),
      if (over)
        const DetailRow(
          'Flag',
          Text('Overtime'),
          valueColor: BreakColors.maroon,
        ),
      if (b.note.isNotEmpty) DetailRow('Note', Text(b.note)),
      if (b.endNote.isNotEmpty) DetailRow('End note', Text(b.endNote)),
    ];
  }
}

class _OvertimeBanner extends StatelessWidget implements PreferredSizeWidget {
  const _OvertimeBanner();

  @override
  Size get preferredSize => const Size.fromHeight(38);

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 38,
      color: BreakColors.darkMaroon,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: const Row(
        children: [
          Icon(Icons.warning_amber_rounded, color: Colors.white, size: 20),
          SizedBox(width: 8),
          Text(
            'Over the time limit',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w700,
              fontSize: 14.5,
            ),
          ),
        ],
      ),
    );
  }
}

class _StudentHeader extends StatelessWidget {
  const _StudentHeader({required this.b});
  final BreakRecord b;

  @override
  Widget build(BuildContext context) {
    const sub = TextStyle(color: BreakColors.grey, fontSize: 13.5);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InitialsAvatar(b.initials, radius: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  b.studentName,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${b.studentId} · Seat No: '
                  '${b.seatNumber.isEmpty ? '-' : b.seatNumber}',
                  style: sub,
                ),
                Text('${b.gender} · Hall ${b.hall}', style: sub),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// "Add note or flag..." – saved to Firestore when the invigilator
/// presses done or leaves the field.
class _NoteField extends StatefulWidget {
  const _NoteField({required this.initial});
  final String initial;

  @override
  State<_NoteField> createState() => _NoteFieldState();
}

class _NoteFieldState extends State<_NoteField> {
  late final TextEditingController _c = TextEditingController(
    text: widget.initial,
  );
  final FocusNode _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _focus.addListener(() {
      if (!_focus.hasFocus) _save();
    });
  }

  Future<void> _save() async {
    final vm = context.read<BreakDetailViewModel>();
    final messenger = ScaffoldMessenger.of(context);
    final err = await vm.saveNote(_c.text);
    if (!mounted) return;
    if (err != null) {
      messenger.showSnackBar(SnackBar(content: Text(err)));
    } else if (_c.text.trim().isNotEmpty) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Note saved'),
          duration: Duration(seconds: 1),
        ),
      );
    }
  }

  @override
  void dispose() {
    _c.dispose();
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: TextField(
        controller: _c,
        focusNode: _focus,
        textInputAction: TextInputAction.done,
        onSubmitted: (_) => _focus.unfocus(),
        decoration: InputDecoration(
          hintText: 'Add note or flag...',
          hintStyle: const TextStyle(color: BreakColors.grey, fontSize: 14),
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 12,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: BreakColors.divider),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: BreakColors.divider),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: BreakColors.maroon),
          ),
        ),
      ),
    );
  }
}

class _Actions extends StatelessWidget {
  const _Actions({required this.overtime});
  final bool overtime;

  Future<void> _alert(BuildContext context) async {
    final vm = context.read<BreakDetailViewModel>();
    final messenger = ScaffoldMessenger.of(context);
    final err = await vm.alertInChat();
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          err ?? 'Alert sent. The other invigilator will check the student.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<BreakDetailViewModel>();
    final alertSent = vm.record?.alertSent ?? false;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        children: [
          SizedBox(
            width: double.infinity,
            height: 44,
            child: FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: BreakColors.maroon,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              onPressed: vm.isBusy ? null : () => showEndSessionSheet(context),
              child: const Text(
                'End Session',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
              ),
            ),
          ),
          if (overtime) ...[
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              height: 44,
              child: OutlinedButton(
                style: OutlinedButton.styleFrom(
                  foregroundColor: BreakColors.maroon,
                  side: const BorderSide(color: BreakColors.divider),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                onPressed: vm.isBusy ? null : () => _alert(context),
                child: Text(
                  alertSent ? 'Alert in Chat (sent)' : 'Alert in Chat',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 16,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Bottom sheet: "End this session?" with reason, time in and a note.
Future<void> showEndSessionSheet(BuildContext context) {
  final vm = context.read<BreakDetailViewModel>();
  final b = vm.record;
  if (b == null) return Future.value();

  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    barrierColor: Colors.black54,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
    ),
    builder: (sheetContext) => ChangeNotifierProvider.value(
      value: vm,
      child: _EndSessionSheet(record: b),
    ),
  );
}

class _EndSessionSheet extends StatefulWidget {
  const _EndSessionSheet({required this.record});
  final BreakRecord record;

  @override
  State<_EndSessionSheet> createState() => _EndSessionSheetState();
}

class _EndSessionSheetState extends State<_EndSessionSheet> {
  static const _reasons = ['Overtime', 'Returned early', 'Other'];
  late String _reason;
  final _note = TextEditingController();

  @override
  void initState() {
    super.initState();
    _reason = context.read<BreakDetailViewModel>().isOvertime
        ? 'Overtime'
        : 'Returned early';
  }

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final vm = context.read<BreakDetailViewModel>();
    final nav = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final err = await vm.endSession(reason: _reason, note: _note.text);
    if (!mounted) return;
    nav.pop(); // close sheet
    if (err == null) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            'Session ended · ${widget.record.studentName} is back in the hall',
          ),
        ),
      );
      nav.maybePop(); // back to the list / dashboard
    } else {
      messenger.showSnackBar(SnackBar(content: Text(err)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<BreakDetailViewModel>();
    final now = vm.now;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        18,
        10,
        18,
        18 + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: BreakColors.divider,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 14),
          const Text(
            'End this session?',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Text(
                  widget.record.studentName,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
              ),
              Text(
                '${mmss(vm.elapsed, padMinutes: true)} so far',
                style: const TextStyle(
                  color: BreakColors.maroon,
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          const Text(
            'Reason',
            style: TextStyle(color: BreakColors.grey, fontSize: 13),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            children: _reasons.map((r) {
              final selected = r == _reason;
              return GestureDetector(
                onTap: () => setState(() => _reason = r),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: selected ? BreakColors.maroon : Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: selected
                          ? BreakColors.maroon
                          : BreakColors.divider,
                    ),
                  ),
                  child: Text(
                    r,
                    style: TextStyle(
                      color: selected ? Colors.white : BreakColors.maroon,
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              const Text(
                'Time in',
                style: TextStyle(color: BreakColors.grey, fontSize: 14),
              ),
              const Spacer(),
              Text(
                '${formatTime(now)} (now)',
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _note,
            decoration: InputDecoration(
              hintText: 'Add a note (optional)',
              hintStyle: const TextStyle(color: BreakColors.grey, fontSize: 14),
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 12,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: BreakColors.divider),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: BreakColors.divider),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: BreakColors.maroon),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 42,
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: BreakColors.maroon,
                      side: const BorderSide(color: BreakColors.divider),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    onPressed: vm.isBusy
                        ? null
                        : () => Navigator.of(context).pop(),
                    child: const Text(
                      'Cancel',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: SizedBox(
                  height: 42,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: BreakColors.maroon,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    onPressed: vm.isBusy ? null : _submit,
                    child: vm.isBusy
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text(
                            'End Session',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 56, color: BreakColors.maroon),
            const SizedBox(height: 12),
            Text(
              text,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.black54, fontSize: 15),
            ),
          ],
        ),
      ),
    );
  }
}
