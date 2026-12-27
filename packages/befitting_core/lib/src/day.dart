/// Deň, do ktorého patrí okamih [utc], ako polnoc v UTC. Končí sa o [endHour] miestneho času.
DateTime dayOf(DateTime utc, Duration utcOffset, {int endHour = 4}) {
  final t = utc.add(utcOffset - Duration(hours: endHour));
  return DateTime.utc(t.year, t.month, t.day);
}

/// Zápis dňa v databáze, napríklad `2026-03-09`.
String dayKey(DateTime day) => day.toIso8601String().substring(0, 10);

DateTime dayFromKey(String key) => DateTime.parse('${key}T00:00:00Z');
