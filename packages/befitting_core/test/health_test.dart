import 'package:befitting_core/database.dart';
import 'package:drift/native.dart';
import 'package:test/test.dart';

void main() {
  late BefittingDb db;
  setUp(() => db = BefittingDb(NativeDatabase.memory()));
  tearDown(() => db.close());

  final morning = DateTime(2026, 5, 4, 7);
  final day = DateTime.utc(2026, 5, 4);
  HealthWeight weighed(DateTime at, double kg) => (at: at, offset: at.timeZoneOffset, kg: kg);
  Future<Map<DateTime, double>> weights() => db.measuresByDay(MeasureKind.weight, day, day);

  group('váha', () {
    test('viac zápisov toho istého dňa je jedno meranie, platí prvé od rána', () async {
      final read = [
        weighed(DateTime(2026, 5, 4, 21), 81.9),
        weighed(morning, 80.4),
        weighed(morning.add(const Duration(seconds: 2)), 80.4),
        weighed(DateTime(2026, 5, 5, 1), 82),
      ];
      await db.saveHealthWeights(read);
      await db.saveHealthWeights(read);
      final m = (await db.measures(MeasureKind.weight)).single;
      expect((m.value, m.day, m.source), (80.4, '2026-05-04', RecordSource.health));
    });

    test('ručná váha má prednosť, nech príde prvá alebo druhá', () async {
      await db.saveHealthWeights([weighed(morning, 80.4)]);
      await db.setWeight(79.8, morning.add(const Duration(hours: 1)));
      await db.saveHealthWeights([weighed(morning, 80.4)]);
      expect((await weights())[day], 79.8);
      expect((await db.measures(MeasureKind.weight)).single.value, 79.8);
      expect(await db.weightAt(morning.millisecondsSinceEpoch), 79.8);
      expect((await db.counts()).measures, 1);
      expect('79,8'.allMatches((await db.csvFiles(day))['miery.csv']!), hasLength(1));
      expect((await db.csvFiles(day))['miery.csv'], isNot(contains('80,4')));
      expect((await db.csvFiles(day))['dni.csv'], contains('79,8'));

      // Po zmazaní ručnej platí znova tá z váhy.
      await db.trash(db.bodyMeasures, (await db.measures(MeasureKind.weight)).single.id, morning);
      expect((await weights())[day], 80.4);
    });

    test('zmazaná sa ďalším načítaním nevráti a opravená sa neprepíše', () async {
      final read = [weighed(morning, 80.4), weighed(morning.add(const Duration(days: 1)), 60)];
      await db.saveHealthWeights(read);
      final [second, first] = await db.measures(MeasureKind.weight);
      await db.trash(db.bodyMeasures, second.id, morning);
      await db.fixMeasure(first.id, 80.1);
      await db.saveHealthWeights(read);
      expect((await db.measures(MeasureKind.weight)).single.value, 80.1);
    });

    for (final between in [true, false]) {
      test('opravená a potom zmazaná sa nevráti s pôvodnou hodnotou, načítanie medzi tým: $between', () async {
        final read = [weighed(morning, 60)];
        await db.saveHealthWeights(read);
        final m = (await db.measures(MeasureKind.weight)).single;
        await db.fixMeasure(m.id, 80.1);
        if (between) await db.saveHealthWeights(read);
        await db.trash(db.bodyMeasures, m.id, morning);
        await db.saveHealthWeights(read);
        expect(await db.measures(MeasureKind.weight), isEmpty);
        // Ani keď sa neskôr objaví skoršie váženie toho istého dňa.
        await db.saveHealthWeights([weighed(morning.subtract(const Duration(minutes: 10)), 60.2), ...read]);
        expect(await db.measures(MeasureKind.weight), isEmpty);
      });
    }

    test('oprava v pôvodnej appke sa prevezme, nezmysel nie', () async {
      await db.saveHealthWeights([weighed(morning, 80.4)]);
      await db.saveHealthWeights([weighed(morning, 80.6)]);
      await db.saveHealthWeights([weighed(morning.add(const Duration(days: 1)), 4)]);
      expect((await db.measures(MeasureKind.weight)).single.value, 80.6);
    });
  });

  group('dni', () {
    test('čo sa nenačítalo, zostane, ako bolo', () async {
      await db.saveHealthDays(const [HealthDay(day: '2026-05-04', steps: 9000, sleepMin: 430)]);
      await db.saveHealthDays(const [HealthDay(day: '2026-05-04', steps: 9500, restingBpm: 58)]);
      final h = (await db.healthByDay())[day]!;
      expect((h.steps, h.sleepMin, h.restingBpm, h.meanBpm), (9500, 430, 58, null));
    });

    test('kroky telefónu a hodiniek sa nesčítajú, platí vyššie číslo', () async {
      expect(moreSteps(7000, 9000), 9000);
      expect(moreSteps(7000, 5000), 7000);
      expect(moreSteps(null, 5000), 5000);
      expect(moreSteps(7000, null), 7000);
      expect(moreSteps(null, null), isNull);
      await db.saveSteps({'2026-05-04': 7000, '2026-05-05': 4000});
      await db.saveHealthDays(const [
        HealthDay(day: '2026-05-04', steps: 9000, sleepMin: 450, restingBpm: 58),
        HealthDay(day: '2026-05-05', steps: 100),
        HealthDay(day: '2026-05-06', steps: 300),
      ]);
      final rows = (await db.csvFiles(day))['dni.csv']!.trim().split('\r\n').map((r) => r.split(';')).toList();
      String cell(int row, String column) => rows[row][rows.first.indexOf(column)];
      expect([for (var i = 1; i < rows.length; i++) cell(i, 'kroky')], ['9000', '4000', '300']);
      expect((cell(1, 'spánok h'), cell(1, 'pokojový tep'), cell(2, 'spánok h')), ('7,5', '58', ''));
    });
  });

  test('po vypnutí sa dá zmazať všetko prevzaté, vlastné zostane', () async {
    await db.setWeight(79.8, morning);
    await db.saveHealthWeights([weighed(morning, 80.4), weighed(morning.add(const Duration(days: 1)), 80.2)]);
    await db.saveHealthWeights([weighed(morning, 80.5)]);
    await db.saveSteps({'2026-05-04': 7000});
    await db.saveHealthDays(const [HealthDay(day: '2026-05-04', steps: 9000)]);
    expect(await db.hasHealth(), isTrue);
    await db.forgetHealth();
    expect(await db.hasHealth(), isFalse);
    expect((await db.select(db.bodyMeasures).getSingle()).value, 79.8);
    expect(await db.steps(), {'2026-05-04': 7000});
    expect(await db.healthByDay(), isEmpty);
    expect(await db.select(db.changeLogs).get(), isEmpty, reason: 'ani v histórii zmien');
  });
}
