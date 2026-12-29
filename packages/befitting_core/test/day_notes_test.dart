import 'package:befitting_core/befitting_core.dart';
import 'package:befitting_core/database.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:test/test.dart';

void main() {
  late BefittingDb db;
  const day = '2026-05-01';

  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  setUp(() => db = BefittingDb(NativeDatabase.memory()));
  tearDown(() => db.close());

  Future<(Feeling?, Feeling?, String?)?> saved() async => switch (await db.dayNote(day)) {
    final d? => (d.sleep, d.mood, d.note),
    _ => null,
  };

  test('zapíše sa, opraví aj zmaže a po prázdnej nezostane riadok', () async {
    expect(await saved(), isNull);
    await db.saveDayNote(day, sleep: Feeling.bad, note: '  krátka noc\n');
    expect(await saved(), (Feeling.bad, null, 'krátka noc'));
    await db.saveDayNote(day, mood: Feeling.good, note: ' ');
    expect(await saved(), (null, Feeling.good, null));
    await db.saveDayNote(day);
    expect(await db.select(db.days).get(), isEmpty);
  });

  test('poznámka a uzavretie dňa sa navzájom neprepíšu', () async {
    await db.setClosed(day, closed: true);
    await db.saveDayNote(day, mood: Feeling.fair, note: 'x');
    expect((await db.dayNote(day))!.closed, isTrue);
    await db.setClosed(day, closed: false);
    expect(await saved(), (null, Feeling.fair, 'x'));
    await db.saveDayNote(day);
    expect((await db.dayNote(day))!.closed, isFalse, reason: 'znova otvorený deň sa nesmie sám uzavrieť');
  });

  test('zmazaná poznámka po 30 dňoch zmizne aj z histórie zmien', () async {
    await db.setClosed(day, closed: true);
    await db.saveDayNote(day, note: 'tajné');
    await db.saveDayNote(day);
    Future<bool> kept() async => (await db.select(db.changeLogs).get()).any((l) => l.oldValue.contains('tajné'));
    await db.purge(DateTime.now().add(const Duration(days: 29)));
    expect(await kept(), isTrue);
    await db.purge(DateTime.now().add(const Duration(days: 31)));
    expect(await kept(), isFalse);
  });

  test('v tabuľke dní je aj deň, ktorý má len poznámku', () async {
    await db.saveDayNote(day, sleep: Feeling.good, mood: Feeling.bad, note: '=1+1; "x"');
    final csv = (await db.csvFiles(DateTime.utc(2026, 5, 3)))['dni.csv']!;
    final [head, row, ...] = csv.trim().split('\r\n');
    expect(head, endsWith(';ako sa spalo;nálada;poznámka'));
    expect(row, startsWith('$day;nie;'));
    expect(row, endsWith(';dobre;zle;"\'=1+1; ""x"""'));
  });
}
