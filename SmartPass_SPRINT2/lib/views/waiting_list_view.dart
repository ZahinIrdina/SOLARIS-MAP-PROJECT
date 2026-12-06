import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/waiting_entry.dart';
import '../theme/app_theme.dart';
import '../viewmodels/waiting_list_viewmodel.dart';
import '../widgets/break_widgets.dart';

/// Invigilator → Waiting List. Female and Male queues, live timers,
/// "Next" to promote, edit seat, cancel.
/// Provide a [WaitingListViewModel] above this widget.
class WaitingListView extends StatelessWidget {
  const WaitingListView({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<WaitingListViewModel>();

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: breakAppBar(context, 'Waiting List'),
      body: vm.loading
          ? const Center(
              child: CircularProgressIndicator(color: BreakColors.maroon),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 24),
              children: [
                _QuotaBanner(vm: vm),
                if (vm.error != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      vm.error!,
                      style: const TextStyle(color: Colors.red, fontSize: 12),
                    ),
                  ),
                const SizedBox(height: 14),
                _QueueSection(vm: vm, gender: 'Female'),
                const SizedBox(height: 14),
                _QueueSection(vm: vm, gender: 'Male'),
              ],
            ),
    );
  }
}

class _QuotaBanner extends StatelessWidget {
  const _QuotaBanner({required this.vm});
  final WaitingListViewModel vm;

  @override
  Widget build(BuildContext context) {
    Widget chip(String gender, Color bg, Color fg) {
      final full = vm.isFull(gender);
      return Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                gender,
                style: TextStyle(
                  color: fg,
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                full ? 'Full · ${vm.quotaText(gender)}' : vm.quotaText(gender),
                style: TextStyle(color: fg, fontSize: 12),
              ),
            ],
          ),
        ),
      );
    }

    return Row(
      children: [
        chip('Female', BreakColors.pinkSoft, BreakColors.maroon),
        const SizedBox(width: 10),
        chip('Male', BreakColors.blueSoft, const Color(0xFF2F55B8)),
      ],
    );
  }
}

class _QueueSection extends StatelessWidget {
  const _QueueSection({required this.vm, required this.gender});
  final WaitingListViewModel vm;
  final String gender;

  @override
  Widget build(BuildContext context) {
    final queue = gender == 'Female' ? vm.female : vm.male;
    final color = gender == 'Female' ? BreakColors.female : BreakColors.male;

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: BreakColors.maroon, width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                '$gender queue (${queue.length})',
                style: const TextStyle(
                  color: BreakColors.maroon,
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                ),
              ),
              const Spacer(),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: BreakColors.maroon,
                  disabledBackgroundColor: BreakColors.divider,
                  visualDensity: VisualDensity.compact,
                ),
                onPressed: vm.canCallNext(gender)
                    ? () async {
                        final ok = await vm.callNext(gender);
                        if (ok && context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('$gender student sent out')),
                          );
                        }
                      }
                    : null,
                child: const Text('Next'),
              ),
            ],
          ),
          const SizedBox(height: 6),
          if (queue.isEmpty)
            const Padding(
              padding: EdgeInsets.fromLTRB(4, 4, 4, 6),
              child: Text(
                'No one waiting',
                style: TextStyle(color: Colors.black54, fontSize: 12),
              ),
            )
          else
            for (var i = 0; i < queue.length; i++)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: _WaitingTile(
                  vm: vm,
                  entry: queue[i],
                  position: i + 1,
                  color: color,
                ),
              ),
        ],
      ),
    );
  }
}

class _WaitingTile extends StatelessWidget {
  const _WaitingTile({
    required this.vm,
    required this.entry,
    required this.position,
    required this.color,
  });

  final WaitingListViewModel vm;
  final WaitingEntry entry;
  final int position;
  final Color color;

  Future<void> _editSeat(BuildContext context) async {
    final ctrl = TextEditingController(text: entry.seatNumber);
    final seat = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Edit seat number'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          decoration: const InputDecoration(labelText: 'Seat'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, ctrl.text),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (seat != null && seat.trim().isNotEmpty) {
      await vm.updateSeat(entry, seat);
    }
  }

  Future<void> _cancel(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Remove from waiting list?'),
        content: Text(entry.studentName),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Keep'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (ok == true) await vm.cancel(entry);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: const Color(0xFFEDEDED),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 16,
            backgroundColor: color,
            child: Text(
              '$position',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  entry.studentName,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
                Text(
                  '${entry.studentId} · Seat ${entry.seatNumber}',
                  style: const TextStyle(fontSize: 11),
                ),
                Text(
                  'Waiting ${mmss(vm.waitedFor(entry))}',
                  style: const TextStyle(
                    fontSize: 11,
                    color: BreakColors.maroon,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Edit seat',
            icon: const Icon(Icons.edit_outlined, size: 20),
            onPressed: () => _editSeat(context),
          ),
          IconButton(
            tooltip: 'Remove',
            icon: const Icon(Icons.close, size: 20, color: AppColors.maroon),
            onPressed: () => _cancel(context),
          ),
        ],
      ),
    );
  }
}
