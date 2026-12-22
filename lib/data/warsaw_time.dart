/// Czas lokalu we Wrocławiu (strefa Europe/Warsaw), niezależnie od strefy telefonu.
///
/// Reguła UE: czas letni (UTC+2) od ostatniej niedzieli marca 01:00 UTC
/// do ostatniej niedzieli października 01:00 UTC, poza tym UTC+1.
/// Wynik to „czas na zegarze w lokalu” zapisany jako DateTime w UTC: liczą się
/// tylko jego pola (rok, dzień, godzina, dzień tygodnia), nie strefa.
DateTime warsawNow([DateTime? instant]) {
  final utc = (instant ?? DateTime.now()).toUtc();
  return utc.add(Duration(hours: _isSummerTime(utc) ? 2 : 1));
}

bool _isSummerTime(DateTime utc) {
  final start = _lastSundayAt1Utc(utc.year, DateTime.march);
  final end = _lastSundayAt1Utc(utc.year, DateTime.october);
  return !utc.isBefore(start) && utc.isBefore(end);
}

DateTime _lastSundayAt1Utc(int year, int month) {
  final lastDay = DateTime.utc(year, month + 1, 0);
  return DateTime.utc(year, month, lastDay.day - lastDay.weekday % 7, 1);
}
