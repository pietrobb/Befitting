import 'dart:convert';
import 'dart:typed_data';

import 'package:befitting_core/befitting_core.dart';
import 'package:befitting_core/database.dart';
import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:test/test.dart';

Map<String, Object?> food(
  String? name,
  num amount, {
  String? list,
  String by = 'user',
  String values = 'estimate',
  Map<String, num>? per100,
}) => {
  'name': name,
  'amount': amount,
  'unit': 'g',
  'state': 'as_eaten',
  'amount_source': by,
  'list_name': list,
  'per_100': per100 ?? {'kcal': 100, 'protein': 5, 'carbs': 10, 'fat': 4},
  'value_source': values,
  'confidence': 0.9,
};

String answer(List<Object?> items, {String? eatenAt, String? question, String? part}) =>
    'Tu je:\n```json\n${jsonEncode({'eaten_at': eatenAt, 'part': part, 'items': items, 'question': question})}\n```';

/// T1 zo špecifikácie, ako ho má vrátiť model.
final breakfast = [
  food('ovsené vločky', 50, list: 'Ovsené vločky'),
  food('ľanové semiačka', 5, list: 'Ľanové semiačka'),
  food('chia', 5, list: 'Chia semiačka'),
  food('slnečnicové semiačka', 20, list: 'Slnečnicové semiačka'),
  food('vajcia', 110, list: 'Vajce'),
  food('cherry paradajky', 90, list: 'Paradajky'),
  food('cesnak', 3, list: 'Cesnak', by: 'estimate'),
  food('olivový olej', 10, list: 'Olivový olej'),
  food('polievka', 282, values: 'packaging', per100: {'kcal': 42, 'protein': 1.8, 'carbs': 4, 'fat': 2}),
];

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  final noon = DateTime(2026, 5, 2, 12);

  group('odpoveď modelu', () {
    test('T1: raňajky z textu majú 735 kcal ± 10 %, 32 g ± 4 g bielkovín a 9 položiek', () {
      final items = parseMeal(answer(breakfast)).items;
      final total = items.fold(const Nutrients(), (s, i) => s + i.total);
      expect(items, hasLength(9));
      expect(total.kcal, closeTo(735, 73.5));
      expect(total.protein, closeTo(32, 4));
    });

    test('poradie zdrojov: obal, vlastné, tabuľka, odhad', () {
      const own = [(name: 'Maslo', per100: Nutrients(kcal: 740, fat: 82), source: ValueSource.own)];
      FoodDraft one(Map<String, Object?> f) => parseMeal(answer([f]), own: own).items.single;
      final label = one(food('maslo', 10, list: 'Maslo', values: 'packaging'));
      final mine = one(food('maslo', 10, list: 'Maslo'));
      final table = one(food('med', 10, list: 'Med'));
      final guess = one(food('koláč', 10, list: 'Taký v zozname nie je'));
      expect([label, mine, table, guess].map((d) => (d.source, d.per100.kcal)), [
        (ValueSource.packaging, 100),
        (ValueSource.own, 740),
        (ValueSource.table, 304),
        (ValueSource.aiEstimate, 100),
      ]);
    });

    test('soľ: z obalu len ak na ňom je, tabuľku doplní odhad, chyba v nej jedlo nezahodí', () {
      const own = [(name: 'Syr', per100: Nutrients(kcal: 300, salt: 2), source: ValueSource.own)];
      double? salt(String list, {num? said, String values = 'estimate'}) => parseMeal(
        answer([
          food(
            'x',
            200,
            list: list,
            values: values,
            per100: {'kcal': 100, 'protein': 5, 'carbs': 10, 'fat': 4, 'salt': ?said},
          ),
        ]),
        own: own,
      ).items.single.total.salt;
      expect(salt('', values: 'packaging'), isNull);
      expect(salt('', values: 'packaging', said: 1.5), 3);
      expect(salt('Syr', said: 9), 4);
      expect(salt('Zemiaky varené'), isNull, reason: 'koľko sa solilo, tabuľka nevie');
      expect(salt('Zemiaky varené', said: 0.5), 1);
      expect(salt('Horčica'), 5.5);
      expect(salt('', said: 400), isNull);
    });

    test('množstvo od používateľa nemá rozsah, odhad ho má vždy', () {
      final [said, guessed] = parseMeal(answer([food('syr', 50), food('syr', 50, by: 'estimate')])).items;
      expect((said.min, said.max), (null, null));
      expect(guessed.min, lessThan(50));
      expect(guessed.max, greaterThan(50));
    });

    test('obal, ktorý model nemohol vidieť, neplatí', () {
      final said = answer([food('mlieko', 200, list: 'Med', values: 'packaging')]);
      ValueSource source(String text, {bool photos = false}) =>
          parseMeal(said, text: text, photos: photos).items.single.source;
      expect(source('200 ml mlieka'), ValueSource.table);
      expect(source('200 ml mlieka', photos: true), ValueSource.packaging);
      expect(source('200 ml mlieka, 46 kcal na 100 ml'), ValueSource.packaging);
    });

    test('počet kusov nie sú gramy', () {
      final three = answer([food('vajcia', 3)]);
      final pieces = throwsA(isA<FormatException>().having((e) => e.message, 'dôvod', contains('count of pieces')));
      for (final text in [
        'praženica z troch vajec',
        '150 g ryže a 3 vajcia',
        '13 g masla, tri vajcia',
        '0,3 l piva, vajcia',
      ]) {
        expect(() => parseMeal(three, text: text), pieces, reason: text);
      }
      expect(
        parseMeal(answer([food('chia', 5)]), text: 'vločky 50 g, 5 chia').items.single.amount,
        5,
        reason: 'v zozname s gramami môže byť aj to v gramoch',
      );
      for (final text in ['3 g droždia', 'tri gramy chia', 'ryža 150 g, droždie 3g', 'päť gramov ľanu, tri chia']) {
        expect(parseMeal(three, text: text).items.single.amount, 3, reason: text);
      }
      expect(parseMeal(three, text: '', photos: true).items.single.amount, 3);
      expect(parseMeal(answer([food('cesnak', 3, by: 'estimate')]), text: 'strúčik cesnaku').items.single.amount, 3);
    });

    test('nezmysly sa odmietnu s dôvodom', () {
      final wrong = {
        'nič': 'JSON',
        answer([]): 'empty',
        answer([food('x', 0)]): 'amount',
        answer([food('x', -5)]): 'amount',
        answer([food('', 5)]): 'name',
        answer([food(null, 5)]): 'name',
        answer([
          food('x', 5, per100: {'kcal': 9000, 'protein': 0, 'carbs': 0, 'fat': 0}),
        ]): 'kcal',
        answer([
          food('x', 5, per100: {'kcal': 400, 'protein': 50, 'carbs': 50, 'fat': 50}),
        ]): 'add up',
        answer([
          food('x', 5, per100: {'kcal': 400}),
        ]): 'protein',
      };
      for (final MapEntry(:key, :value) in wrong.entries) {
        expect(
          () => parseMeal(key),
          throwsA(isA<FormatException>().having((e) => e.message, 'dôvod', contains(value))),
        );
      }
    });
  });

  test('tabuľka: názvy sú jedinečné a energia sedí so živinami', () {
    expect({for (final f in foodTable) f.name}, hasLength(foodTable.length));
    for (final f in foodTable.where((f) => f.per100.kcal > 100)) {
      expect(f.per100.macroKcal, closeTo(f.per100.kcal, 0.2 * f.per100.kcal), reason: f.name);
    }
  });

  test('zmenené gramy sa nájdu, hodnota na 100 g sa za množstvo nepovažuje', () {
    const text = 'vločky 50g, syr 12,5 gramov, polievka 282 g so 42 kcal na 100 g, víno 300 ml, 20 grilovaných';
    expect(lostAmounts(text, [50, 12.5, 282, 300]), isEmpty);
    expect(lostAmounts(text, [60, 282, 300]), ['50 g', '12,5 g']);
    const label = 'Tvaroh 250 g, bielkoviny 12 g, sacharidy: 4 g, tuk 3,5 g, 2 g vlákniny na 100 g';
    expect(lostAmounts(label, [250]), isEmpty);
    expect(lostAmounts(label, [200]), ['250 g']);
  });

  test('chýbajúci tuk (J5)', () {
    expect(fatMissing('dve volské oká', ['vajcia']), isTrue);
    expect(fatMissing('praženica z troch vajec', ['vajcia']), isTrue);
    expect(fatMissing('paradajkový šalát', ['paradajky']), isTrue);
    expect(fatMissing('praženica na masle', ['vajcia']), isFalse);
    expect(fatMissing('volské oko', ['vajce', 'olivový olej']), isFalse);
    expect(fatMissing('grilované prsia bez oleja', ['prsia']), isFalse);
    expect(fatMissing('chlieb so syrom', ['chlieb', 'syr']), isFalse);
  });

  test('do zadania nejde nič okrem jedla a času', () {
    final p = mealPrompt(
      'vločky "50 g"',
      now: noon,
      photos: false,
      own: [(name: 'Môj chlieb', per100: const Nutrients(), source: ValueSource.own)],
    );
    expect(p, contains('2026-05-02T12:00'));
    expect(p, contains('Môj chlieb'));
    expect(p, contains(r'MESSAGE: "vločky \"50 g\""'));
    expect(p, isNot(contains('kg')));
    expect(mealRules, allOf(isNot(contains('2026')), isNot(contains('Môj chlieb')), contains('Vajce')));
  });

  group('denník', () {
    late BefittingDb db;
    setUp(() => db = BefittingDb(NativeDatabase.memory()));
    tearDown(() => db.close());

    Future<void> analyze(String id, List<Object> replies, {List<String>? prompts}) => db.analyzeMeal(
      id,
      readPhoto: (_) async => Uint8List(3),
      ask: (_, prompt, _) async {
        prompts?.add(prompt);
        final r = replies.removeAt(0);
        if (r is Exception) throw r;
        return r as String;
      },
    );

    test('T12: tri jedlá bez internetu počkajú a potom sa spracujú', () async {
      final ids = [
        for (final t in ['chlieb', 'káva', 'jablko']) await db.addMeal(noon, text: t),
      ];
      for (final id in ids) {
        await expectLater(analyze(id, [const LlmException(LlmFailure.offline)]), throwsA(isA<LlmException>()));
      }
      expect(await db.waitingMeals(), unorderedEquals(ids));
      for (final id in ids) {
        await analyze(id, [
          answer([food('niečo', 40)]),
        ]);
      }
      expect(await db.waitingMeals(), isEmpty);
      final day = await db.mealsOn('2026-05-02');
      expect(day.map((e) => (e.meal.status, e.total.kcal)), everyElement((MealStatus.toConfirm, 40)));
      expect(day.map((e) => e.meal.originalText), unorderedEquals(['chlieb', 'káva', 'jablko']));
    });

    test('zlá odpoveď sa vráti modelu raz, potom jedlo počká', () async {
      final id = await db.addMeal(noon, text: 'chlieb');
      final prompts = <String>[];
      await analyze(id, [
        'neviem',
        answer([food('chlieb', 60)]),
      ], prompts: prompts);
      expect(prompts.last, contains('no JSON object'));
      expect((await db.mealById(id))!.items.single.grams, 60);

      final other = await db.addMeal(noon, text: 'syr');
      await expectLater(analyze(other, ['nie', 'ani teraz']), throwsA(isA<LlmException>()));
      expect(await db.waitingMeals(), [other]);
    });

    test('čas zo správy platí, budúcnosť a dávna minulosť nie', () async {
      Future<(String, DayPart)> at(String? eatenAt, {String? part}) async {
        final id = await db.addMeal(noon, text: 'x');
        await analyze(id, [
          answer([food('x', 50)], eatenAt: eatenAt, part: part),
        ]);
        final m = (await db.mealById(id))!.meal;
        return (m.day, m.part);
      }

      expect(await at('2026-05-01T19:00'), ('2026-05-01', DayPart.dinner));
      expect(await at('2026-05-02T18:00'), ('2026-05-02', DayPart.lunch));
      expect(await at('2020-05-02T18:00'), ('2026-05-02', DayPart.lunch));
      expect(await at(null, part: 'breakfast'), ('2026-05-02', DayPart.breakfast));
    });

    test('pri vybranom dni platí zo správy len hodina', () async {
      Future<(String, DateTime, DayPart)> at(String? eatenAt, {String? part}) async {
        final id = await db.addMeal(DateTime(2026, 5, 1, 10), text: 'x', dayChosen: true);
        await analyze(id, [
          answer([food('x', 50)], eatenAt: eatenAt, part: part),
        ]);
        final e = (await db.mealById(id))!;
        final t = DateTime.fromMillisecondsSinceEpoch(e.meal.at);
        return (e.meal.day, t, e.meal.part);
      }

      const day = '2026-05-01';
      final lunch = (day, DateTime(2026, 5, 1, 12, 30), DayPart.lunch);
      expect(await at('2026-04-30T12:30', part: 'lunch'), lunch);
      expect(await at('2026-05-01T12:30', part: 'lunch'), lunch);
      expect(await at('2026-05-02T12:30', part: 'lunch'), lunch);
      // Deň sa už skončil, večera teda nie je v budúcnosti, aj keď sa zapisuje ráno.
      expect(await at('2026-04-30T19:00'), (day, DateTime(2026, 5, 1, 19), DayPart.dinner));
      // Po polnoci je to ešte stále vybraný deň.
      expect(await at('2026-05-01T01:00'), (day, DateTime(2026, 5, 2, 1), DayPart.snack));
      expect(await at(null, part: 'lunch'), (day, DateTime(2026, 5, 1, 10), DayPart.lunch));
    });

    test('oprava množstva prepočíta hodnoty, zruší rozsah a nechá históriu (J9)', () async {
      final id = await db.addMeal(noon, text: 'x');
      await analyze(id, [
        answer([food('syr', 50, by: 'estimate')]),
      ]);
      await db.setAmount((await db.mealById(id))!.items.single, 80);
      final i = (await db.mealById(id))!.items.single;
      expect((i.grams, i.kcal, i.protein, i.gramsMin, i.gramsMax), (80, 80, 4, null, null));
      final log = await db.select(db.changeLogs).get();
      expect(log.where((l) => l.changedTable == 'meal_items').map((l) => jsonDecode(l.oldValue)['grams']), [50]);
    });

    test('hodnoty z obalu sa po potvrdení použijú nabudúce', () async {
      final id = await db.addMeal(noon, text: 'tvaroh 200 g, na obale 65 kcal a bielkoviny 12 g');
      const label = {'kcal': 65, 'protein': 12, 'carbs': 4, 'fat': 0};
      await analyze(id, [
        answer([food('Tvaroh', 200, values: 'packaging', per100: label)]),
      ]);
      expect(await db.ownFoods(), isEmpty);
      await db.confirmMeal(id);
      final next = await db.addMeal(noon, text: 'tvaroh');
      final prompts = <String>[];
      await analyze(next, [
        answer([food('tvaroh', 100, list: 'Tvaroh')]),
      ], prompts: prompts);
      expect(prompts.single, contains('OWN: ["Tvaroh"]'));
      final i = (await db.mealById(next))!.items.single;
      expect((i.source, i.kcal, i.protein), (ValueSource.own, 65, 12));
    });

    test('výrobky bez názvu na fotke sa navzájom neprepíšu, pomenovaný sa zapamätá', () async {
      Future<String> photo(num kcal) async {
        final id = await db.addMeal(noon, photoPaths: [('a.jpg', PhotoKind.plate)]);
        await analyze(id, [
          answer([
            food(null, 100, values: 'packaging', per100: {'kcal': kcal, 'protein': 5, 'carbs': 10, 'fat': 4}),
          ]),
        ]);
        return id;
      }

      final (first, second) = (await photo(100), await photo(120));
      expect((await db.mealById(first))!.items.single.name, unnamedFood);
      await db.confirmMeal(first);
      expect(await db.ownFoods(), isEmpty);
      await db.renameItem((await db.mealById(second))!.items.single.id, 'Keksy');
      await db.confirmMeal(second);
      expect((await db.ownFoods()).map((f) => (f.name, f.kcal)), [('Keksy', 120)]);
      expect((await db.mealById(first))!.items.single.kcal, 100);
    });

    test('odpoveď na otázku pošle jedlo znova a staré položky zmiznú', () async {
      final id = await db.addMeal(noon, text: 'káva');
      await analyze(id, [
        answer([food('káva', 200)], question: 'S mliekom?'),
      ]);
      final m = (await db.mealById(id))!.meal;
      expect(m.question, 'S mliekom?');
      await db.answerQuestion(m, 'áno, plnotučným');
      expect((await db.mealById(id))!.meal.originalText, 'káva\nS mliekom? áno, plnotučným');
      await analyze(id, [
        answer([food('káva', 200), food('mlieko', 50)]),
      ]);
      expect((await db.mealById(id))!.items.map((i) => i.name), ['káva', 'mlieko']);
    });

    group('„včera na obed“', () {
      /// Model, ktorý sa drží pokynu: včera je deň pred „Local time now“.
      Future<void> obedient(String id, {String? question, Future<void> Function()? meanwhile}) => db.analyzeMeal(
        id,
        readPhoto: (_) async => Uint8List(0),
        ask: (_, prompt, _) async {
          await meanwhile?.call();
          final now = DateTime.parse(RegExp(r'Local time now: (\S+)\.').firstMatch(prompt)![1]!);
          final eaten = DateTime(now.year, now.month, now.day - 1, 12, 30).toIso8601String();
          return answer([food('ryža', 200)], eatenAt: eaten, part: 'lunch', question: question);
        },
      );
      Future<Meal> meal(String id) async => (await db.mealById(id))!.meal;
      Future<String> add() => db.addMeal(noon, text: 'včera na obed ryža');
      final evening = DateTime(2026, 4, 28, 19);

      test('zostane včera aj po odpovedi na otázku, aj keď odpoveď čaká na internet', () async {
        final id = await add();
        await obedient(id, question: 'S maslom?');
        final first = await meal(id);
        expect(first.day, '2026-05-01');
        await db.answerQuestion(first, 'nie');
        await expectLater(analyze(id, [const LlmException(LlmFailure.offline)]), throwsA(isA<LlmException>()));
        await obedient(id);
        final last = await meal(id);
        expect((last.day, last.at, last.part), ('2026-05-01', first.at, DayPart.lunch));
      });

      test('čas opravený ručne platí aj po odpovedi', () async {
        final id = await add();
        await obedient(id, question: 'S maslom?');
        await db.setMealTime(id, evening);
        await db.answerQuestion(await meal(id), 'nie');
        await obedient(id);
        final m = await meal(id);
        expect((m.at, m.part), (evening.millisecondsSinceEpoch, DayPart.dinner));
      });

      test('čas opravený, kým jedlo čaká alebo sa práve spracúva, platí', () async {
        final waiting = await add();
        await db.setMealTime(waiting, evening);
        await obedient(waiting);
        final running = await add();
        await obedient(running, meanwhile: () => db.setMealTime(running, evening));
        for (final id in [waiting, running]) {
          final m = await meal(id);
          expect((m.at, m.part), (evening.millisecondsSinceEpoch, DayPart.dinner));
        }
      });

      test('otázka zo staršej verzie databázy jedlo tiež neposunie', () async {
        final id = await add();
        await obedient(id, question: 'S maslom?');
        await db.update(db.meals).write(const MealsCompanion(timeKnown: Value(false)));
        await db.answerQuestion(await meal(id), 'nie');
        await obedient(id);
        expect((await meal(id)).day, '2026-05-01');
      });
    });

    group('čo zadal používateľ, sa neprepíše', () {
      FoodDraft manual(String name, double amount, {double kcal = 100}) => FoodDraft(
        name: name,
        amount: amount,
        per100: Nutrients(kcal: kcal),
        source: ValueSource.manual,
      );
      Future<List<(String, double)>> items(String id) async => [
        for (final i in (await db.mealById(id))!.items) (i.name, i.grams),
      ];

      /// Počas čakania na odpoveď modelu používateľ urobí [meanwhile].
      Future<void> during(String id, Future<void> Function() meanwhile) => db.analyzeMeal(
        id,
        readPhoto: (_) async => Uint8List(0),
        ask: (_, _, _) async {
          await meanwhile();
          return answer([food('ryža', 200), food('soľ', 2, by: 'estimate')]);
        },
      );

      test('jedlo doplnené ručne, kým čakalo na internet', () async {
        final id = await db.addMeal(noon, text: 'ryža s olejom');
        await db.addItem(id, manual('ryža', 320));
        await analyze(id, [
          answer([food('Ryža', 200), food('olej', 10, by: 'estimate')]),
        ]);
        expect(await items(id), [('ryža', 320), ('olej', 10)]);
      });

      test('jedlo doplnené, potvrdené alebo zmazané, kým AI odpovedala', () async {
        final added = await db.addMeal(noon, text: 'ryža');
        await during(added, () => db.addItem(added, manual('ryža', 320)));
        expect(await items(added), [('ryža', 320), ('soľ', 2)]);

        final confirmed = await db.addMeal(noon, text: 'ryža');
        await during(confirmed, () async {
          await db.addItem(confirmed, manual('ryža', 320));
          await db.confirmMeal(confirmed);
        });
        expect(await items(confirmed), [('ryža', 320)]);
        expect((await db.mealById(confirmed))!.meal.status, MealStatus.confirmed);

        final deleted = await db.addMeal(noon, text: 'ryža');
        await during(deleted, () => db.trash(db.meals, deleted, noon));
        await db.restore(db.meals, deleted);
        expect(await items(deleted), isEmpty);
      });

      test('úpravy zostanú aj po odpovedi na otázku a AI o nich vie', () async {
        final id = await db.addMeal(noon, text: 'ryža');
        await analyze(id, [
          answer([food('ryža', 200)], question: 'S maslom?'),
        ]);
        await db.setAmount((await db.mealById(id))!.items.single, 320);
        await db.addItem(id, manual('olej', 10));
        await db.answerQuestion((await db.mealById(id))!.meal, 'nie');
        final prompts = <String>[];
        await analyze(id, [
          answer([food('ryža', 200), food('soľ', 2, by: 'estimate')]),
        ], prompts: prompts);
        expect(await items(id), [('ryža', 320), ('olej', 10), ('soľ', 2)]);
        expect(prompts.single, allOf(contains('320'), contains('olej')));
      });

      test('odobraná položka sa po odpovedi nevráti a prázdna odpoveď je v poriadku', () async {
        final id = await db.addMeal(noon, text: 'ryža so soľou');
        await analyze(id, [
          answer([food('ryža', 200), food('soľ', 2, by: 'estimate')], question: 'S maslom?'),
        ]);
        final [rice, salt] = (await db.mealById(id))!.items;
        await db.setAmount(rice, 320);
        await db.removeItem(salt.id, noon);
        await db.answerQuestion((await db.mealById(id))!.meal, 'nie');
        final prompts = <String>[];
        await analyze(id, [
          answer([food('soľ', 2, by: 'estimate')]),
        ], prompts: prompts);
        expect(await items(id), [('ryža', 320)]);
        expect(prompts.single, contains('REMOVED: ["soľ"]'));

        final own = await db.addMeal(noon, text: 'ryža');
        await db.addItem(own, manual('ryža', 320));
        await analyze(own, [answer([])]);
        expect((await db.mealById(own))!.meal.status, MealStatus.toConfirm);
      });

      test('zopakované jedlo nevráti opravenú hodnotu ani zmazanú potravinu', () async {
        final first = await db.addMeal(noon, text: 'x');
        await db.addItem(first, manual('Tvaroh', 200, kcal: 180));
        await db.confirmMeal(first);
        final f = (await db.ownFoods()).single;
        await db.saveFood(id: f.id, name: f.name, per100: const Nutrients(kcal: 98), source: ValueSource.manual);
        await db.confirmMeal(await db.copyMeal((await db.mealById(first))!, noon));
        expect((await db.ownFoods()).single.kcal, 98);

        await db.trash(db.foods, f.id, noon);
        await db.confirmMeal(await db.copyMeal((await db.mealById(first))!, noon));
        expect(await db.ownFoods(), isEmpty);
      });

      test('ručná položka neprepíše naskenovaný výrobok s rovnakým názvom', () async {
        await db.saveFood(
          name: 'Jogurt',
          per100: const Nutrients(kcal: 60),
          source: ValueSource.database,
          barcode: '96385074',
        );
        final id = await db.addMeal(noon, text: 'x');
        await db.addItem(id, manual('Jogurt', 100, kcal: 150));
        await db.confirmMeal(id);
        final product = (await db.foodByBarcode('96385074'))!;
        expect((product.kcal, product.source), (60, ValueSource.database));
        expect((await db.ownFoods()).map((f) => f.kcal), unorderedEquals([60, 150]));
      });
    });

    test('nepotvrdené jedlá: počet a najstarší deň, zmazané sa nerátajú', () async {
      expect(await db.unconfirmed(), (count: 0, oldest: null));
      final old = await db.addMeal(noon, text: 'x');
      await db.addMeal(noon.add(const Duration(days: 2)), status: MealStatus.toConfirm);
      await db.addMeal(noon.subtract(const Duration(days: 1)), status: MealStatus.confirmed);
      expect(await db.unconfirmed(), (count: 2, oldest: DateTime.utc(2026, 5, 2)));
      await db.trash(db.meals, old, noon);
      expect(await db.unconfirmed(), (count: 1, oldest: DateTime.utc(2026, 5, 4)));
    });

    test('opravené živiny položky: množstvo zostane, zapamätajú sa a AI ich neprepíše', () async {
      final id = await db.addMeal(noon, text: 'tvaroh');
      await analyze(id, [
        answer([food('tvaroh', 250, by: 'estimate')], question: 'Aký?'),
      ]);
      const right = FoodDraft(
        name: 'tvaroh',
        amount: 100,
        per100: Nutrients(kcal: 98, protein: 12, carbs: 4, fat: 3.5),
        source: ValueSource.manual,
      );
      await db.setItemValues((await db.mealById(id))!.items.single, right);
      final i = (await db.mealById(id))!.items.single;
      expect((i.grams, i.kcal, i.protein, i.source), (250, 245, 30, ValueSource.manual));
      expect(i.gramsMin, isNotNull, reason: 'množstvo je stále odhad');
      expect(await db.ownFoods(), isEmpty, reason: 'jedlo ešte nie je potvrdené');

      await db.answerQuestion((await db.mealById(id))!.meal, 'mäkký');
      await analyze(id, [
        answer([food('tvaroh', 250)]),
      ]);
      expect((await db.mealById(id))!.total.kcal, 245);
      await db.confirmMeal(id);
      expect((await db.ownFoods()).single.kcal, 98);

      // Oprava v už zapísanom jedle: staršia potravina zostane, prednosť má nová.
      await db.setItemValues(
        (await db.mealById(id))!.items.single,
        const FoodDraft(name: 'tvaroh', amount: 100, per100: Nutrients(kcal: 80), source: ValueSource.manual),
      );
      expect((await db.ownFoods()).map((f) => f.kcal), [80, 98]);
      expect((await db.ownList()).single.per100.kcal, 80);
      expect((await db.mealById(id))!.meal.status, MealStatus.confirmed);
    });

    test('zopakované jedlo je samostatné a rovnaké sa ponúkne raz (J8)', () async {
      final id = await db.addMeal(noon, text: 'x');
      await analyze(id, [
        answer([food('chlieb', 60), food('syr', 30)]),
      ]);
      await db.confirmMeal(id);
      final copy = await db.copyMeal((await db.eatenBefore()).meals.single, noon.add(const Duration(days: 1)));
      await db.setAmount((await db.mealById(copy))!.items.first, 90);
      await db.confirmMeal(copy);
      expect((await db.mealById(id))!.total.kcal, 90);
      expect((await db.mealById(copy))!.total.kcal, 120);
      expect((await db.eatenBefore()).meals, hasLength(1));
      expect(await db.mealsOn('2026-05-03'), hasLength(1));
    });

    test('kópia celého dňa: hodiny zostanú, budúce jedlá čakajú na potvrdenie (J8)', () async {
      for (final hour in [8, 12, 19, 26]) {
        final id = await db.addMeal(DateTime(2026, 5, 2, hour), text: 'x', status: MealStatus.toConfirm);
        await db.addItem(
          id,
          FoodDraft(
            name: '$hour',
            amount: 100,
            per100: Nutrients(kcal: hour * 10),
            source: ValueSource.table,
          ),
        );
        if (hour != 12) await db.confirmMeal(id);
      }
      await db.copyDay('2026-05-02', DateTime.utc(2026, 5, 5), now: DateTime(2026, 5, 5, 13));
      final copy = await db.mealsOn('2026-05-05');
      expect(copy.map((e) => (e.items.single.name, e.localTime.hour, e.meal.status)), [
        ('8', 8, MealStatus.confirmed),
        ('19', 19, MealStatus.toConfirm),
        ('26', 2, MealStatus.toConfirm),
      ]);
      expect(await db.mealsOn('2026-05-02'), hasLength(4));
    });

    test('uzavretie dňa a zmazané jedlo', () async {
      Future<bool> closed({int today = 2}) => db.isClosed('2026-05-02', today: DateTime.utc(2026, 5, today));
      expect(await closed(), isFalse);
      await db.setClosed('2026-05-02', closed: true);
      expect(await closed(), isTrue);
      await db.setClosed('2026-05-02', closed: false);
      expect(await closed(), isFalse);
      final id = await db.addMeal(noon, text: 'x');
      await db.trash(db.meals, id, noon);
      expect(await db.mealsOn('2026-05-02'), isEmpty);
      expect(await db.waitingMeals(), isEmpty);
    });

    test('skončený deň s jedlom sa uzavrie sám, znova otvorený zostane otvorený', () async {
      Future<bool> closed(int today) => db.isClosed('2026-05-02', today: DateTime.utc(2026, 5, today));
      expect(await closed(3), isFalse, reason: 'bez jedla sa nevie, či sa nejedlo alebo nezapisovalo');
      final id = await db.addMeal(noon, text: 'x');
      expect([await closed(2), await closed(3)], [false, true]);
      await db.trash(db.meals, id, noon);
      expect(await closed(3), isFalse);
      await db.addMeal(noon, text: 'y');
      await db.setClosed('2026-05-02', closed: false);
      expect(await closed(3), isFalse);
    });

    test('poznámka ku dňu nezastaví jeho samočinné uzavretie', () async {
      Future<bool> closed(int today) => db.isClosed('2026-05-02', today: DateTime.utc(2026, 5, today));
      await db.addMeal(noon, text: 'x');
      await db.into(db.days).insert(DaysCompanion.insert(day: '2026-05-02', note: const Value('dlhý deň')));
      expect([await closed(2), await closed(3)], [false, true]);
      await db.setClosed('2026-05-02', closed: false);
      expect(await closed(3), isFalse);
      expect((await db.select(db.days).getSingle()).note, 'dlhý deň');
    });

    test('pás a váha sa nemiešajú, profil je jeden', () async {
      await db.setWeight(98.4, noon);
      await db.setMeasure(MeasureKind.waist, 101, noon);
      expect((await db.measures(MeasureKind.weight)).single.value, 98.4);
      expect((await db.measures(MeasureKind.waist)).single.value, 101);
      await db.saveProfile((await db.profile()).copyWith(goalKcal: const Value(2000)));
      expect((await db.profile()).goalKcal, 2000);
      expect(await db.select(db.profiles).get(), hasLength(1));
    });
  });
}
