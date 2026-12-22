import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ice_rolls/data/models.dart';
import 'package:ice_rolls/data/opening_hours.dart';
import 'package:ice_rolls/data/warsaw_time.dart';

void main() {
  test('zima UTC+1, lato UTC+2', () {
    expect(warsawNow(DateTime.utc(2027, 1, 15, 12)).hour, 13);
    expect(warsawNow(DateTime.utc(2027, 7, 15, 12)).hour, 14);
  });

  test('zmiana czasu w ostatnie niedziele marca i października', () {
    // 2027: 28 marca i 31 października.
    expect(warsawNow(DateTime.utc(2027, 3, 28, 0, 59)).hour, 1);
    expect(warsawNow(DateTime.utc(2027, 3, 28, 1)).hour, 3);
    expect(warsawNow(DateTime.utc(2027, 10, 31, 0, 59)).hour, 2);
    expect(warsawNow(DateTime.utc(2027, 10, 31, 1)).hour, 2);
    expect(warsawNow(DateTime.utc(2026, 3, 29, 1)).hour, 3);
    expect(warsawNow(DateTime.utc(2026, 10, 25, 1)).hour, 2);
  });

  test('północ w Warszawie zmienia dzień tygodnia', () {
    // Niedziela 23:30 UTC to już poniedziałek 00:30 w Warszawie (zima).
    final w = warsawNow(DateTime.utc(2027, 1, 17, 23, 30));
    expect(w.weekday, DateTime.monday);
    expect(w.hour, 0);
  });

  test('„otwarte teraz” według zegara lokalu, nie telefonu', () {
    final week = List<DayHours?>.filled(
      7,
      const DayHours(TimeOfDay(hour: 12, minute: 0), TimeOfDay(hour: 20, minute: 0)),
    );
    // 19:30 UTC latem = 21:30 we Wrocławiu: zamknięte, choć w Londynie byłoby 20:30, a w UTC 19:30.
    expect(openStatus(week, warsawNow(DateTime.utc(2027, 7, 15, 19, 30))), isA<ClosedNow>());
    expect(openStatus(week, warsawNow(DateTime.utc(2027, 7, 15, 17, 30))), isA<OpenNow>());
  });
}
