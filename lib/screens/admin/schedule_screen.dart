import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models.dart';
import '../../data/opening_hours.dart';
import '../../data/schedule.dart';
import '../../l10n/app_localizations.dart';
import '../../state.dart';
import '../../theme.dart';
import '../../widgets/common.dart';

Color workerColor(Worker? w) => w == null ? Colors.grey : RollColors.all[w.colorIndex % RollColors.all.length];

/// Panel: grafik pracy na tydzień. Szefowa dodaje zmiany dzień po dniu,
/// widzi godziny otwarcia obok i sumę godzin każdej osoby, a gotowy tydzień
/// kopiuje jako tekst na grupę pracowników. Obsługa (rola staff) tylko ogląda.
class ScheduleScreen extends ConsumerStatefulWidget {
  const ScheduleScreen({super.key, this.initialDay});

  /// Tydzień na start (domyślnie bieżący). Testy podają stały dzień.
  final DateTime? initialDay;

  @override
  ConsumerState<ScheduleScreen> createState() => _ScheduleScreenState();
}

class _ScheduleScreenState extends ConsumerState<ScheduleScreen> {
  late DateTime _monday = mondayOf(widget.initialDay ?? DateTime.now());
  late Stream<List<Shift>> _shifts = ref.read(backendProvider).weekShifts(_monday);
  late final Stream<List<Worker>> _workers = ref.read(backendProvider).workers();

  void _toast(String msg) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(msg)));

  void _goTo(DateTime monday) => setState(() {
    _monday = monday;
    _shifts = ref.read(backendProvider).weekShifts(monday);
  });

  Future<void> _save(List<Shift> shifts) async {
    try {
      await ref.read(backendProvider).saveWeekShifts(_monday, [...shifts]..sort(Shift.byTime));
    } catch (e) {
      debugPrint('saveWeekShifts: $e');
      if (mounted) _toast(AppLocalizations.of(context).actionFailed);
    }
  }

  Future<void> _editShift({
    required List<Shift> week,
    required List<Worker> workers,
    required int weekday,
    required DayHours? openHours,
    Shift? shift,
  }) async {
    final result = await showDialog<_ShiftResult>(
      context: context,
      builder: (_) => _ShiftDialog(workers: workers, weekday: weekday, openHours: openHours, shift: shift),
    );
    if (result == null) return;
    final rest = [
      for (final s in week)
        if (!identical(s, shift)) s,
    ];
    await _save([...rest, ?result.shift]);
  }

  Future<void> _copyPrevious(List<Shift> current) async {
    final l = AppLocalizations.of(context);
    final List<Shift> previous;
    try {
      previous = await ref.read(backendProvider).loadWeekShifts(_monday.subtract(const Duration(days: 7)));
    } catch (e) {
      debugPrint('loadWeekShifts: $e');
      if (mounted) _toast(l.actionFailed);
      return;
    }
    if (!mounted) return;
    if (previous.isEmpty) return _toast(l.schedulePreviousEmpty);
    if (current.isNotEmpty) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          content: Text(l.scheduleCopyPreviousConfirm),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l.cancel)),
            FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(l.ok)),
          ],
        ),
      );
      if (ok != true) return;
    }
    await _save(previous);
  }

  Future<void> _share(List<Shift> week, List<Worker> workers) async {
    final l = AppLocalizations.of(context);
    await Clipboard.setData(
      ClipboardData(
        text: scheduleText(
          monday: _monday,
          shifts: week,
          workers: workers,
          dayNames: l.days.split(','),
          title: l.panelSchedule,
          dayOff: l.scheduleDayOff,
        ),
      ),
    );
    _toast(l.scheduleCopied);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final canEdit = ref.watch(sessionProvider)?.isOwner ?? false;
    final shop = ref.watch(shopProvider);
    final dayNames = l.days.split(',');
    final sunday = dayOfWeek(_monday, 6);
    final thisWeek = mondayOf(DateTime.now());

    return StreamBuilder<List<Worker>>(
      stream: _workers,
      builder: (context, workersSnap) {
        final workers = workersSnap.data ?? const <Worker>[];
        final byId = {for (final w in workers) w.id: w};
        return StreamBuilder<List<Shift>>(
          stream: _shifts,
          builder: (context, snap) {
            final week = snap.data ?? const <Shift>[];
            final hours = minutesPerWorker(week);
            return Scaffold(
              appBar: brandAppBar(
                context,
                l.panelSchedule,
                color: RollColors.sky,
                actions: [
                  if (canEdit)
                    IconButton(
                      tooltip: l.scheduleWorkers,
                      icon: const Icon(Icons.group_outlined),
                      onPressed: () =>
                          Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const WorkersScreen())),
                    ),
                ],
              ),
              body: ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
                children: [
                  Row(
                    children: [
                      IconButton.filledTonal(
                        onPressed: () => _goTo(_monday.subtract(const Duration(days: 7))),
                        icon: const Icon(Icons.chevron_left),
                      ),
                      Expanded(
                        child: Column(
                          children: [
                            Text('${shortDate(_monday)} – ${shortDate(sunday)}.${sunday.year}', style: text.titleLarge),
                            if (_monday != thisWeek)
                              TextButton(onPressed: () => _goTo(thisWeek), child: Text(l.scheduleThisWeek))
                            else
                              Text(l.scheduleThisWeek, style: text.bodySmall),
                          ],
                        ),
                      ),
                      IconButton.filledTonal(
                        onPressed: () => _goTo(_monday.add(const Duration(days: 7))),
                        icon: const Icon(Icons.chevron_right),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (canEdit && workersSnap.hasData && workers.isEmpty)
                    Card(
                      color: tint(context, RollColors.yellow, light: 0.35),
                      child: ListTile(
                        leading: const Icon(Icons.group_add_outlined),
                        title: Text(l.scheduleNoWorkers),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () =>
                            Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const WorkersScreen())),
                      ),
                    ),
                  for (var i = 0; i < 7; i++)
                    _DayCard(
                      title: '${dayNames[i]} ${shortDate(dayOfWeek(_monday, i))}',
                      openHours: hoursOn(shop.hours, dayOfWeek(_monday, i), special: shop.specialDays),
                      shifts: [
                        for (final s in week)
                          if (s.weekday == i) s,
                      ],
                      workers: byId,
                      onAdd: canEdit && workers.isNotEmpty
                          ? () => _editShift(
                              week: week,
                              workers: workers,
                              weekday: i,
                              openHours: hoursOn(shop.hours, dayOfWeek(_monday, i), special: shop.specialDays),
                            )
                          : null,
                      onTap: canEdit
                          ? (s) => _editShift(week: week, workers: workers, weekday: i, openHours: null, shift: s)
                          : null,
                    ),
                  if (hours.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Text(l.scheduleWeekHours, style: text.titleLarge),
                    const SizedBox(height: 8),
                    Card(
                      margin: EdgeInsets.zero,
                      child: Column(
                        children: [
                          for (final MapEntry(key: id, value: minutes) in hours.entries)
                            ListTile(
                              dense: true,
                              leading: CircleAvatar(radius: 8, backgroundColor: workerColor(byId[id])),
                              title: Text(byId[id]?.name ?? '?', style: text.titleMedium),
                              trailing: Text(formatDuration(minutes), style: text.titleMedium),
                            ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 20),
                  OutlinedButton.icon(
                    onPressed: week.isEmpty ? null : () => _share(week, workers),
                    icon: const Icon(Icons.copy_all_outlined),
                    label: Text(l.scheduleShare),
                  ),
                  if (canEdit) ...[
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      onPressed: () => _copyPrevious(week),
                      icon: const Icon(Icons.content_copy),
                      label: Text(l.scheduleCopyPrevious),
                    ),
                  ],
                ],
              ),
            );
          },
        );
      },
    );
  }
}

class _DayCard extends StatelessWidget {
  const _DayCard({
    required this.title,
    required this.openHours,
    required this.shifts,
    required this.workers,
    required this.onAdd,
    required this.onTap,
  });

  final String title;
  final DayHours? openHours;
  final List<Shift> shifts;
  final Map<String, Worker> workers;
  final VoidCallback? onAdd;
  final void Function(Shift shift)? onTap;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final open = openHours;
    final hoursLabel = open == null ? l.scheduleShopClosed : '${formatTime(open.open)}–${formatTime(open.close)}';
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 10, 6, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: Text(title, style: text.titleMedium)),
                Text(hoursLabel, style: text.bodySmall),
                if (onAdd != null)
                  IconButton(tooltip: l.scheduleAddShift, onPressed: onAdd, icon: const Icon(Icons.add_circle_outline))
                else
                  const SizedBox(width: 12, height: 40),
              ],
            ),
            if (shifts.isEmpty)
              Text(l.scheduleDayOff, style: text.bodyMedium?.copyWith(color: Theme.of(context).hintColor))
            else
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final s in shifts)
                    ActionChip(
                      avatar: CircleAvatar(backgroundColor: workerColor(workers[s.workerId])),
                      backgroundColor: tint(context, workerColor(workers[s.workerId]), light: 0.3),
                      label: Text('${workers[s.workerId]?.name ?? '?'}  ${formatTime(s.start)}–${formatTime(s.end)}'),
                      onPressed: onTap == null ? null : () => onTap!(s),
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

/// Wynik okna zmiany: nowa wersja albo null, gdy zmianę usunięto.
class _ShiftResult {
  const _ShiftResult(this.shift);
  final Shift? shift;
}

class _ShiftDialog extends StatefulWidget {
  const _ShiftDialog({required this.workers, required this.weekday, required this.openHours, this.shift});
  final List<Worker> workers;
  final int weekday;
  final DayHours? openHours;
  final Shift? shift;

  @override
  State<_ShiftDialog> createState() => _ShiftDialogState();
}

class _ShiftDialogState extends State<_ShiftDialog> {
  late String _workerId = widget.shift?.workerId ?? widget.workers.first.id;
  late TimeOfDay _start = widget.shift?.start ?? widget.openHours?.open ?? const TimeOfDay(hour: 11, minute: 0);
  late TimeOfDay _end = widget.shift?.end ?? widget.openHours?.close ?? const TimeOfDay(hour: 21, minute: 30);

  Shift get _shift => Shift(workerId: _workerId, weekday: widget.weekday, start: _start, end: _end);

  Future<void> _pick(bool start) async {
    final t = await showTimePicker(
      context: context,
      initialTime: start ? _start : _end,
      builder: (context, child) =>
          MediaQuery(data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true), child: child!),
    );
    if (t != null) setState(() => start ? _start = t : _end = t);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final known = widget.workers.any((w) => w.id == _workerId);
    return AlertDialog(
      title: Text(widget.shift == null ? l.scheduleAddShift : l.scheduleEditShift),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DropdownButtonFormField<String>(
            initialValue: known ? _workerId : null,
            decoration: InputDecoration(labelText: l.scheduleWorker),
            items: [
              for (final w in widget.workers)
                DropdownMenuItem(
                  value: w.id,
                  child: Row(
                    children: [
                      CircleAvatar(radius: 7, backgroundColor: workerColor(w)),
                      const SizedBox(width: 10),
                      Text(w.name),
                    ],
                  ),
                ),
            ],
            onChanged: (v) => setState(() => _workerId = v ?? _workerId),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => _pick(true),
                  child: Text('${l.shiftStart} ${formatTime(_start)}'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton(onPressed: () => _pick(false), child: Text('${l.shiftEnd} ${formatTime(_end)}')),
              ),
            ],
          ),
          if (!_shift.isValid) ...[
            const SizedBox(height: 8),
            Text(l.shiftInvalid, style: TextStyle(color: Theme.of(context).colorScheme.error)),
          ],
        ],
      ),
      actions: [
        if (widget.shift != null)
          TextButton(onPressed: () => Navigator.pop(context, const _ShiftResult(null)), child: Text(l.shiftDelete)),
        TextButton(onPressed: () => Navigator.pop(context), child: Text(l.cancel)),
        FilledButton(
          onPressed: _shift.isValid && known ? () => Navigator.pop(context, _ShiftResult(_shift)) : null,
          child: Text(l.menuAdminSave),
        ),
      ],
    );
  }
}

/// Lista osób w grafiku: dodawanie, zmiana imienia i koloru, usuwanie.
class WorkersScreen extends ConsumerStatefulWidget {
  const WorkersScreen({super.key});

  @override
  ConsumerState<WorkersScreen> createState() => _WorkersScreenState();
}

class _WorkersScreenState extends ConsumerState<WorkersScreen> {
  late final Stream<List<Worker>> _workers = ref.read(backendProvider).workers();

  Future<void> _run(Future<void> Function() action) async {
    try {
      await action();
    } catch (e) {
      debugPrint('workers: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(AppLocalizations.of(context).actionFailed)));
      }
    }
  }

  Future<void> _edit(List<Worker> all, [Worker? worker]) async {
    final backend = ref.read(backendProvider);
    final next = all.isEmpty ? 0 : all.map((w) => w.sortOrder).reduce((a, b) => a > b ? a : b) + 10;
    final result = await showDialog<Worker>(
      context: context,
      builder: (_) => _WorkerDialog(
        worker:
            worker ??
            Worker(
              id: backend.newWorkerId(),
              name: '',
              colorIndex: all.length % RollColors.all.length,
              sortOrder: next,
            ),
        isNew: worker == null,
      ),
    );
    if (result != null) await _run(() => backend.saveWorker(result));
  }

  Future<void> _delete(Worker w) async {
    final l = AppLocalizations.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        content: Text(l.workerDeleteConfirm(w.name)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l.cancel)),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(l.workerDelete)),
        ],
      ),
    );
    if (ok == true) await _run(() => ref.read(backendProvider).deleteWorker(w.id));
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return StreamBuilder<List<Worker>>(
      stream: _workers,
      builder: (context, snap) {
        final all = snap.data ?? const <Worker>[];
        return Scaffold(
          appBar: brandAppBar(context, l.scheduleWorkers, color: RollColors.pink),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _edit(all),
            icon: const Icon(Icons.person_add_alt),
            label: Text(l.workerAdd),
          ),
          body: snap.hasData && all.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(32),
                    child: Text(l.workersEmpty, textAlign: TextAlign.center),
                  ),
                )
              : ListView(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
                  children: [
                    for (final w in all)
                      Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: workerColor(w),
                            foregroundColor: ink,
                            child: Text(w.name.isEmpty ? '?' : w.name.characters.first.toUpperCase()),
                          ),
                          title: Text(w.name),
                          trailing: IconButton(
                            tooltip: l.workerDelete,
                            icon: const Icon(Icons.delete_outline),
                            onPressed: () => _delete(w),
                          ),
                          onTap: () => _edit(all, w),
                        ),
                      ),
                  ],
                ),
        );
      },
    );
  }
}

class _WorkerDialog extends StatefulWidget {
  const _WorkerDialog({required this.worker, required this.isNew});
  final Worker worker;
  final bool isNew;

  @override
  State<_WorkerDialog> createState() => _WorkerDialogState();
}

class _WorkerDialogState extends State<_WorkerDialog> {
  late final _name = TextEditingController(text: widget.worker.name);
  late int _color = widget.worker.colorIndex;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final name = _name.text.trim();
    return AlertDialog(
      title: Text(widget.isNew ? l.workerAdd : widget.worker.name),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _name,
            autofocus: widget.isNew,
            maxLength: 40,
            textCapitalization: TextCapitalization.words,
            decoration: InputDecoration(labelText: l.workerName),
            onChanged: (_) => setState(() {}),
          ),
          Text(l.workerColor),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              for (final (i, c) in RollColors.all.indexed)
                InkResponse(
                  onTap: () => setState(() => _color = i),
                  child: CircleAvatar(
                    radius: 17,
                    backgroundColor: c,
                    child: i == _color ? const Icon(Icons.check, color: ink, size: 18) : null,
                  ),
                ),
            ],
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(l.cancel)),
        FilledButton(
          onPressed: name.isEmpty
              ? null
              : () => Navigator.pop(context, widget.worker.copyWith(name: name, colorIndex: _color)),
          child: Text(l.menuAdminSave),
        ),
      ],
    );
  }
}
