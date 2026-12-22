import 'package:flutter/material.dart';

import 'opening_hours.dart';

/// Osoba w grafiku pracy. Nie musi mieć konta w aplikacji: grafik układa szefowa.
class Worker {
  const Worker({required this.id, required this.name, this.colorIndex = 0, this.sortOrder = 0});
  final String id;
  final String name;

  /// Kolor z [RollColors.all], żeby zmiany tej osoby było widać na pierwszy rzut oka.
  final int colorIndex;
  final int sortOrder;

  Worker copyWith({String? name, int? colorIndex}) =>
      Worker(id: id, name: name ?? this.name, colorIndex: colorIndex ?? this.colorIndex, sortOrder: sortOrder);
}

/// Jedna zmiana: kto, którego dnia tygodnia (0 = poniedziałek) i w jakich godzinach.
class Shift {
  const Shift({required this.workerId, required this.weekday, required this.start, required this.end});
  final String workerId;

  /// 0 = poniedziałek … 6 = niedziela.
  final int weekday;
  final TimeOfDay start;
  final TimeOfDay end;

  int get minutes => _min(end) - _min(start);
  bool get isValid => weekday >= 0 && weekday <= 6 && minutes > 0;

  /// Kolejność w dniu: od najwcześniejszej zmiany.
  static int byTime(Shift a, Shift b) {
    final d = a.weekday.compareTo(b.weekday);
    return d != 0 ? d : _min(a.start).compareTo(_min(b.start));
  }
}

int _min(TimeOfDay t) => t.hour * 60 + t.minute;

/// Poniedziałek tygodnia, w którym jest [day] (sama data, bez godziny).
DateTime mondayOf(DateTime day) {
  final d = DateTime(day.year, day.month, day.day);
  return d.subtract(Duration(days: d.weekday - 1));
}

/// Id tygodnia w bazie: data poniedziałku, np. „2026-12-21”.
String weekKey(DateTime monday) =>
    '${monday.year}-${monday.month.toString().padLeft(2, '0')}-${monday.day.toString().padLeft(2, '0')}';

/// Dzień tygodnia [weekday] (0–6) w tygodniu od [monday].
DateTime dayOfWeek(DateTime monday, int weekday) => DateTime(monday.year, monday.month, monday.day + weekday);

/// Minuty pracy każdej osoby w tygodniu.
Map<String, int> minutesPerWorker(List<Shift> shifts) {
  final out = <String, int>{};
  for (final s in shifts) {
    if (s.isValid) out[s.workerId] = (out[s.workerId] ?? 0) + s.minutes;
  }
  return out;
}

/// „7 h 30 min”, „8 h”.
String formatDuration(int minutes) {
  final h = minutes ~/ 60;
  final m = minutes % 60;
  return m == 0 ? '$h h' : '$h h $m min';
}

/// Grafik tygodnia jako zwykły tekst, do wklejenia na grupę pracowników (WhatsApp, Messenger).
String scheduleText({
  required DateTime monday,
  required List<Shift> shifts,
  required List<Worker> workers,
  required List<String> dayNames,
  required String title,
  required String dayOff,
}) {
  final names = {for (final w in workers) w.id: w.name};
  final sunday = dayOfWeek(monday, 6);
  final b = StringBuffer('$title ${shortDate(monday)}–${shortDate(sunday)}\n');
  final sorted = [...shifts]..sort(Shift.byTime);
  for (var i = 0; i < 7; i++) {
    final day = [
      for (final s in sorted)
        if (s.weekday == i) s,
    ];
    final list = day.isEmpty
        ? dayOff
        : day.map((s) => '${names[s.workerId] ?? '?'} ${formatTime(s.start)}–${formatTime(s.end)}').join(', ');
    b.writeln('${dayNames[i]} ${shortDate(dayOfWeek(monday, i))}: $list');
  }
  final perWorker = minutesPerWorker(shifts);
  if (perWorker.isNotEmpty) {
    b.writeln();
    for (final w in workers) {
      if (perWorker[w.id] case final m?) b.writeln('${w.name}: ${formatDuration(m)}');
    }
  }
  return b.toString().trimRight();
}
