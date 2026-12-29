import 'package:befitting_core/befitting_core.dart';
import 'package:befitting_core/database.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:test/test.dart';

final today = DateTime.utc(2026, 5, 29);
DateTime ago(int days) => today.subtract(Duration(days: days));

DayIntake ate(double kcal, {double alcohol = 0, double salt = 8, double known = 1, bool closed = true}) => DayIntake(
  parts: const {},
  nutrients: Nutrients(kcal: kcal, alcohol: alcohol),
  closed: closed,
  saltG: salt,
  saltedKcal: kcal * known,
);

/// Hodnoty posledných [days] skončených dní, `i` = pred koľkými dňami.
Map<DateTime, T> each<T>(T Function(int i) f, {int days = 28}) => {for (var i = 1; i <= days; i++) ago(i): f(i)};

/// Denné kolísanie bez trendu.
double wobble(int i) => i.isEven ? 0.4 : -0.4;

WeightWhy why({
  Map<DateTime, double>? weights,
  Map<DateTime, DayIntake>? intake,
  Map<DateTime, double> movement = const {},
  Map<DateTime, double> waist = const {},
  double? formula,
  double? goal,
}) => explainWeight(
  today: today,
  weights: weights ?? each((i) => 90 + wobble(i)),
  intake: intake ?? each((_) => ate(2200)),
  movement: movement,
  waist: waist,
  formula: formula == null ? null : (_) => formula,
  goal: goal == null ? null : (_) => goal,
);

T? one<T extends WeightReason>(WeightWhy w) => w.reasons.whereType<T>().firstOrNull;

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  test('málo alebo staré váženia: nič sa nevysvetľuje', () {
    expect(why(weights: each((_) => 90, days: 9)).enough, isFalse);
    expect(why(weights: each((_) => 90, days: 13)).enough, isFalse);
    expect(why(weights: each((_) => 90, days: 14)).enough, isTrue);
    final old = why(weights: {for (var i = 8; i <= 28; i++) ago(i): 90});
    expect((old.enough, old.weighings), (false, 21));
    expect(why(weights: const {}).weighings, 0);
  });

  test('stojí, klesá a rastie až nad bežným kolísaním', () {
    WeightWhy trend(double perDay) => why(weights: each((i) => 90 - perDay * i + wobble(i)));
    final still = trend(0);
    expect((still.state, still.days), (WeightState.standing, 28));
    expect(still.kg, closeTo(0, 0.1));
    // Pod 0,9 kg za štyri týždne sa pri dennom kolísaní 0,7 kg nedá nič tvrdiť.
    expect(still.errorKg, closeTo(0.88, 0.01));
    expect(trend(-0.02).state, WeightState.standing);
    expect(trend(-0.05).state, WeightState.falling);
    expect(trend(0.05).state, WeightState.rising);
    expect(trend(-0.05).kg, closeTo(-1.35, 0.1));
  });

  test('príjem a spotreba z rovnakého obdobia, cieľ len pri citeľnom prekročení', () {
    final r = one<IntakeReason>(why(goal: 2050))!;
    expect((r.eaten, r.goal), (2200, 2050));
    expect(r.spent.kcal, closeTo(2200, 25));
    expect(one<IntakeReason>(why(goal: 2150))!.goal, isNull);
    expect(why().reasons, hasLength(1), reason: 'bez ďalších údajov nie je čo dodať');
  });

  test('vzorec proti denníku: malý rozdiel je v rámci presnosti', () {
    final r = one<FormulaReason>(why(formula: 2800))!;
    expect(r.formula, 2800);
    expect(r.measured, closeTo(2200, 25));
    expect(one<FormulaReason>(why(formula: 2400)), isNull);
    expect(one<FormulaReason>(why(formula: 1700)), isNull);
  });

  test('neuzavreté dni a podozrivo nízke dni', () {
    final open = why(intake: each((i) => ate(2200, closed: i > 4)));
    expect((one<OpenDaysReason>(open)!.open, one<OpenDaysReason>(open)!.days), (4, 28));
    expect(open.unknowns, isEmpty);
    expect(one<OpenDaysReason>(why(intake: each((i) => ate(2200, closed: i > 2)))), isNull);

    final low = why(intake: each((i) => ate(i == 5 || i == 9 ? 600 : 2200)));
    expect(one<LowDaysReason>(low)!.days, [ago(9), ago(5)]);
    expect(one<LowDaysReason>(low)!.eatenWithout, 2200);
    expect(one<LowDaysReason>(why(intake: each((i) => ate(i == 5 ? 1200 : 2200)))), isNull);
  });

  test('pri menej než 80 % uzavretých dní sa príjem s výdajom neporovnáva', () {
    final w = why(intake: each((i) => ate(2200, closed: i > 8)), formula: 2800, goal: 1500);
    expect((one<IntakeReason>(w), one<FormulaReason>(w)), (null, null));
    final few = w.unknowns.whereType<FewClosedDays>().single;
    expect((few.closed, few.days), (20, 28));
  });

  test('viac soli pred posledným vážením', () {
    final w = why(intake: each((i) => ate(2200, salt: i <= 3 ? 14 : 8)));
    // Posledné váženie je včerajšie ráno, včerajšie jedlo na ňom ešte nie je.
    expect((one<SaltReason>(w)!.recent, one<SaltReason>(w)!.before), (12, 8));
    final morning = why(
      weights: {...each((i) => 90 + wobble(i)), today: 91},
      intake: each((i) => ate(2200, salt: i <= 3 ? 14 : 8)),
    );
    expect(one<SaltReason>(morning)!.recent, 14);
    expect(one<SaltReason>(why(intake: each((i) => ate(2200, salt: i <= 4 ? 9.5 : 8)))), isNull);
  });

  test('neznáma soľ sa neráta ako nula', () {
    final w = why(
      intake: each((i) => ate(2200, salt: i <= 4 ? 14 : 3, known: i <= 4 ? 1 : 0.5)),
    );
    expect(one<SaltReason>(w), isNull);
    expect(w.unknowns.whereType<SaltUnknown>().single.knownShare, closeTo(0.571, 0.001));
  });

  test('alkohol, pohyb a pás', () {
    expect(one<AlcoholReason>(why(intake: each((i) => ate(2200, alcohol: i % 7 == 0 ? 70 : 0))))!.kcalPerDay, 70);
    expect(one<AlcoholReason>(why(intake: each((i) => ate(2200, alcohol: i % 7 == 0 ? 40 : 0)))), isNull);

    final less = one<MovementReason>(why(movement: each((i) => i > 14 ? 300 : 100)))!;
    expect((less.before, less.after), (300, 100));
    expect(one<MovementReason>(why(movement: each((i) => i > 14 ? 300 : 260))), isNull);
    expect(one<MovementReason>(why(movement: each((i) => i > 14 ? 40 : 0))), isNull);

    final waist = {ago(25): 101.0, ago(2): 99.0};
    expect(one<WaistReason>(why(waist: waist))!.cm, 2);
    expect(one<WaistReason>(why(waist: {ago(10): 101.0, ago(2): 99.0})), isNull);
    expect(one<WaistReason>(why(waist: waist, weights: each((i) => 90 + 0.05 * i))), isNull);
  });

  group('z databázy', () {
    late BefittingDb db;
    setUp(() => db = BefittingDb(NativeDatabase.memory()));
    tearDown(() => db.close());

    test('prázdny denník', () async => expect((await db.weightWhy(today)).enough, isFalse));

    test('soľ, vzorec a cieľ idú zo zapísaných jedál a profilu', () async {
      for (var i = 28; i >= 1; i--) {
        final d = ago(i);
        await db.setWeight(100 + wobble(i), DateTime(d.year, d.month, d.day, 7));
        final id = await db.addMeal(DateTime(d.year, d.month, d.day, 12), status: MealStatus.toConfirm);
        for (final (name, kcal, salt) in [('Polievka', 700.0, i <= 4 ? 14.0 : 6.0), ('Jablko', 100.0, null)]) {
          await db.addItem(
            id,
            FoodDraft(
              name: name,
              amount: 200,
              per100: Nutrients(kcal: kcal, salt: salt == null ? null : salt / 2),
              source: ValueSource.aiEstimate,
            ),
          );
        }
        await db.confirmMeal(id);
      }
      await db.saveProfile(
        (await db.profile()).copyWith(
          sex: const Value(Sex.male),
          heightCm: const Value(180),
          birthYear: const Value(1976),
          goalKcal: const Value(1400),
        ),
      );
      final day = (await db.intakeByDay(ago(6), today))[ago(1)]!;
      expect((day.kcal, day.saltG, day.saltedKcal), (1600, 14, 1400));
      expect(day.nutrients.salt, isNull, reason: 'pri jablku sa nevie');
      final w = await db.weightWhy(today);
      expect(w.state, WeightState.standing);
      expect(one<IntakeReason>(w)!.goal, 1400);
      // Pokoj 1 876 kcal pri poslednej váhe a deň posediačky bez zaznamenanej chôdze.
      expect(one<FormulaReason>(w)!.formula, closeTo(1876 * 1.2, 1));
      expect((one<SaltReason>(w)!.recent, one<SaltReason>(w)!.before), (14, 6));
    });
  });
}
