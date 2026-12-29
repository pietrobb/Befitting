import 'package:drift/drift.dart';

import 'database.dart';
import 'tables.dart';

/// Spánok, nálada a poznámka ku dňu. Do energie ani do AI nevstupujú.
extension DayNotesDb on BefittingDb {
  /// `null` = deň nemá poznámku ani rozhodnutie o uzavretí.
  Future<Day?> dayNote(String day) => (select(days)..where((d) => d.day.equals(day))).getSingleOrNull();

  Future<void> saveDayNote(String day, {Feeling? sleep, Feeling? mood, String note = ''}) => transaction(() async {
    final text = note.trim();
    final values = DaysCompanion(sleep: Value(sleep), mood: Value(mood), note: Value(text.isEmpty ? null : text));
    await into(days).insert(values.copyWith(day: Value(day)), onConflict: DoUpdate((_) => values));
    // Po zmazaní všetkého nemá po dni zostať prázdny riadok, ani v exporte.
    await (delete(days)..where((d) => d.closed.isNull() & d.sleep.isNull() & d.mood.isNull() & d.note.isNull())).go();
  });
}
