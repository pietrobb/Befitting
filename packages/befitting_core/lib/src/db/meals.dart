import 'package:drift/drift.dart';

import '../day.dart';
import '../food_groups.dart';
import '../i18n.dart';
import '../llm.dart';
import '../meal_ai.dart';
import '../nutrition.dart';
import 'database.dart';
import 'foods.dart';
import 'habits.dart';
import 'stats.dart';
import 'tables.dart';

/// Jedlo so svojimi položkami.
class MealEntry {
  const MealEntry(this.meal, this.items);

  final Meal meal;
  final List<MealItem> items;

  Nutrients get total => items.fold(const Nutrients(), (s, i) => s + i.nutrients);

  DateTime get localTime =>
      DateTime.fromMillisecondsSinceEpoch(meal.at, isUtc: true).add(Duration(minutes: meal.utcOffsetMin));

  String get title {
    if (items.isEmpty) return meal.originalText?.split('\n').first ?? tr('Jedlo z fotky');
    final byKcal = [...items]..sort((a, b) => b.kcal.compareTo(a.kcal));
    return byKcal.take(3).map((i) => i.name).join(', ');
  }
}

extension MealItemValues on MealItem {
  Nutrients get nutrients =>
      Nutrients(kcal: kcal, protein: protein, carbs: carbs, fat: fat, fiber: fiber, alcohol: alcohol, salt: salt);
}

/// Časť dňa podľa hodiny, ak ju používateľ nepovedal.
DayPart partAt(DateTime local) => switch (local.hour * 60 + local.minute) {
  >= 240 && < 690 => DayPart.breakfast,
  >= 690 && < 900 => DayPart.lunch,
  >= 900 && < 1050 => DayPart.snack,
  >= 1050 && < 1320 => DayPart.dinner,
  _ => DayPart.snack,
};

typedef AskLlm = Future<String> Function(String system, String prompt, List<Uint8List> jpegs);

extension MealsDb on BefittingDb {
  static String _day(DateTime t) => dayKey(dayOf(t.toUtc(), t.timeZoneOffset));

  /// Hodina [t] v dni [day]. Pred 4:00 je jedlo ešte z predošlého dňa, v kalendári o deň neskôr.
  static DateTime _onDay(DateTime day, DateTime t) =>
      DateTime(day.year, day.month, day.day + (t.hour < 4 ? 1 : 0), t.hour, t.minute);

  /// Uloží vstup skôr, než sa čokoľvek posiela, aby sa bez internetu ani pri páde nestratil.
  ///
  /// [dayChosen] = [at] je v staršom dni, ktorý si používateľ vybral. „Včera“ v správe ho neposunie.
  Future<String> addMeal(
    DateTime at, {
    String? text,
    MealStatus status = MealStatus.waiting,
    bool dayChosen = false,
    List<(String, PhotoKind)> photoPaths = const [],
  }) => transaction(() async {
    final m = await into(meals).insertReturning(
      MealsCompanion.insert(
        at: at.millisecondsSinceEpoch,
        utcOffsetMin: at.timeZoneOffset.inMinutes,
        day: _day(at),
        part: partAt(at),
        originalText: Value(text),
        status: status,
        dayChosen: Value(dayChosen),
      ),
    );
    for (final (path, kind) in photoPaths) {
      await into(photos).insert(PhotosCompanion.insert(meal: m.id, path: path, kind: kind));
    }
    return m.id;
  });

  Future<List<MealEntry>> _entries(SimpleSelectStatement<$MealsTable, Meal> q) async {
    final found = await q.get();
    final all =
        await (select(mealItems)
              ..where((i) => i.meal.isIn([for (final m in found) m.id]) & i.deletedAt.isNull())
              ..orderBy([(i) => OrderingTerm.asc(i.rowId)]))
            .get();
    return [
      for (final m in found) MealEntry(m, [...all.where((i) => i.meal == m.id)]),
    ];
  }

  Future<List<MealEntry>> mealsOn(String day) => _entries(
    select(meals)
      ..where((m) => m.day.equals(day) & m.deletedAt.isNull())
      ..orderBy([(m) => OrderingTerm.asc(m.at)]),
  );

  Future<MealEntry?> mealById(String id) async =>
      (await _entries(select(meals)..where((m) => m.id.equals(id) & m.deletedAt.isNull()))).firstOrNull;

  /// Koľko jedál čaká na potvrdenie alebo spracovanie a deň najstaršieho z nich.
  Future<({int count, DateTime? oldest})> unconfirmed() async {
    final (n, day) = (countAll(), meals.day.min());
    final q = selectOnly(meals)
      ..addColumns([n, day])
      ..where(meals.deletedAt.isNull() & meals.status.equalsValue(MealStatus.confirmed).not());
    final r = await q.getSingle();
    final oldest = r.read(day);
    return (count: r.read(n) ?? 0, oldest: oldest == null ? null : dayFromKey(oldest));
  }

  /// Zmazané jedlá. Prázdne, ktoré appka zahodila sama, medzi ne nepatria.
  Future<List<MealEntry>> trashedMeals() async {
    final withPhoto = {for (final p in await select(photos).get()) p.meal};
    return [
      for (final e in await _entries(select(meals)..where((m) => m.deletedAt.isNotNull())))
        if (e.items.isNotEmpty || e.meal.originalText != null || withPhoto.contains(e.meal.id)) e,
    ];
  }

  /// Jedlá v poradí [ids].
  Future<List<MealEntry>> mealsByIds(List<String> ids) async {
    final found = {
      for (final e in await _entries(select(meals)..where((m) => m.id.isIn(ids) & m.deletedAt.isNull()))) e.meal.id: e,
    };
    return [for (final id in ids) ?found[id]];
  }

  Future<bool> hasPhotos(String meal) async =>
      await photos.count(where: (p) => p.meal.equals(meal) & p.deletedAt.isNull()).getSingle() > 0;

  /// Jedlá, ktoré sa majú poslať modelu samy. Jedlo s trvalou chybou čaká na používateľa.
  Future<List<String>> waitingMeals() async => [
    for (final m
        in await (select(meals)
              ..where((m) => m.status.equalsValue(MealStatus.waiting) & m.failure.isNull() & m.deletedAt.isNull())
              ..orderBy([(m) => OrderingTerm.asc(m.at)]))
            .get())
      m.id,
  ];

  Future<int> confirmedMeals() =>
      meals.count(where: (m) => m.status.equalsValue(MealStatus.confirmed) & m.deletedAt.isNull()).getSingle();

  /// Rôzne jedlá a potraviny z posledných tisíc potvrdených jedál, naposledy zjedené prvé (J8).
  ///
  /// Potravina má množstvo z posledného razu a hodnoty, ktoré používateľ medzitým mohol opraviť. Tá, ktorú zmazal, sa
  /// už neponúka.
  Future<({List<MealEntry> meals, List<MealItem> foods})> eatenBefore() async {
    final last = await _entries(
      select(meals)
        ..where((m) => m.status.equalsValue(MealStatus.confirmed) & m.deletedAt.isNull())
        ..orderBy([(m) => OrderingTerm.desc(m.at)])
        ..limit(1000),
    );
    final byId = {for (final f in await (select(foods)..where((f) => f.deletedAt.isNull())).get()) f.id: f};
    final byName = {for (final f in (await ownFoods()).reversed) (plain(f.name), f.unit): f};
    final seen = <String>{};
    final eaten = <(String, FoodUnit), MealItem>{};
    for (final i in last.expand((e) => e.items)) {
      final key = (plain(i.name), i.unit);
      if (eaten.containsKey(key) || i.name == unnamedFood || i.grams <= 0) continue;
      final id = i.food;
      if (id != null && byId[id] == null) continue;
      final chosen = (i.source == ValueSource.database || i.source == ValueSource.own) && i.state != FoodState.cooked;
      eaten[key] = _current(i, id != null ? byId[id] : (chosen ? byName[key] : null));
    }
    return (
      meals: [
        for (final e in last)
          if (e.items.isNotEmpty && seen.add(([for (final i in e.items) i.name]..sort()).join('|'))) e,
      ],
      foods: [...eaten.values],
    );
  }

  static MealItem _current(MealItem i, Food? f) {
    if (f == null || f.unit != i.unit) return i;
    final n = f.per100.portion(i.grams);
    return i.copyWith(
      kcal: n.kcal,
      protein: n.protein,
      carbs: n.carbs,
      fat: n.fat,
      fiber: n.fiber,
      alcohol: n.alcohol,
      salt: Value(n.salt),
    );
  }

  /// Koľko sa z potraviny zjedlo naposledy.
  Future<double?> lastPortion(String name, FoodUnit unit) async {
    final q = select(mealItems).join([innerJoin(meals, meals.id.equalsExp(mealItems.meal), useColumns: false)])
      ..where(
        meals.status.equalsValue(MealStatus.confirmed) &
            meals.deletedAt.isNull() &
            mealItems.deletedAt.isNull() &
            mealItems.name.equals(name) &
            mealItems.unit.equalsValue(unit),
      )
      ..orderBy([OrderingTerm.desc(meals.at)])
      ..limit(1);
    return (await q.getSingleOrNull())?.readTable(mealItems).grams;
  }

  /// Pridá do jedla [meal] potraviny z minula. Vybral ich používateľ, model ich nenahradí.
  Future<void> copyItems(List<MealItem> items, String meal) => batch(
    (b) => b.insertAll(mealItems, [
      for (final i in items)
        i
            .toCompanion(false)
            .copyWith(
              id: const Value.absent(),
              meal: Value(meal),
              edited: const Value(true),
              deletedAt: const Value(null),
            ),
    ]),
  );

  Future<String> copyMeal(MealEntry from, DateTime at) => transaction(() async {
    final id = await addMeal(at, status: MealStatus.toConfirm);
    for (final i in from.items) {
      await into(
        mealItems,
      ).insert(i.toCompanion(false).copyWith(id: const Value.absent(), meal: Value(id), deletedAt: const Value(null)));
    }
    return id;
  });

  /// Skopíruje potvrdené jedlá dňa [from] do dňa [to] v rovnakých hodinách (J8).
  /// Čo by podľa hodín ešte len malo prísť, čaká na potvrdenie.
  Future<void> copyDay(String from, DateTime to, {required DateTime now}) => transaction(() async {
    for (final e in await mealsOn(from)) {
      if (e.meal.status != MealStatus.confirmed) continue;
      final at = _onDay(to, e.localTime);
      final id = await copyMeal(e, at);
      if (!at.isAfter(now)) await confirmMeal(id);
    }
  });

  Future<void> setMealFailure(String id, LlmFailure? failure) =>
      (update(meals)..where((m) => m.id.equals(id))).write(MealsCompanion(failure: Value(failure)));

  /// [byUser] = položku zadal používateľ, model ju už nenahradí.
  Future<void> addItem(String meal, FoodDraft d, {bool byUser = true}) {
    final n = d.total;
    return into(mealItems).insert(
      MealItemsCompanion.insert(
        meal: meal,
        name: d.name,
        grams: d.amount,
        unit: Value(d.unit),
        gramsMin: Value(d.min),
        gramsMax: Value(d.max),
        state: Value(d.state),
        kcal: n.kcal,
        protein: n.protein,
        carbs: n.carbs,
        fat: n.fat,
        fiber: Value(n.fiber),
        alcohol: Value(n.alcohol),
        salt: Value(n.salt),
        source: d.source,
        confidence: Value(d.confidence),
        edited: Value(byUser),
        foodGroup: Value(d.group ?? groupOf(d.name)),
      ),
    );
  }

  /// Odoberie položku z jedla. Model ju pri ďalšom spracovaní nevráti.
  Future<void> removeItem(String id, DateTime now) => transaction(() async {
    await (update(mealItems)..where((i) => i.id.equals(id))).write(const MealItemsCompanion(edited: Value(true)));
    await trash(mealItems, id, now);
  });

  /// Množstvo od používateľa je presné, rozsah odhadu preto zmizne. Hodnoty sa prepočítajú.
  Future<void> setAmount(MealItem i, double amount) {
    final n = i.nutrients.portion(amount, of: i.grams);
    return (update(mealItems)..where((o) => o.id.equals(i.id))).write(
      MealItemsCompanion(
        grams: Value(amount),
        gramsMin: const Value(null),
        gramsMax: const Value(null),
        kcal: Value(n.kcal),
        protein: Value(n.protein),
        carbs: Value(n.carbs),
        fat: Value(n.fat),
        fiber: Value(n.fiber),
        alcohol: Value(n.alcohol),
        salt: Value(n.salt),
        edited: const Value(true),
      ),
    );
  }

  Future<void> renameItem(String id, String name) => (update(mealItems)..where((i) => i.id.equals(id))).write(
    MealItemsCompanion(
      name: Value(name),
      edited: const Value(true),
      food: const Value(null),
      foodGroup: Value.absentIfNull(groupOf(name)),
    ),
  );

  Future<void> setMealTime(String id, DateTime at) => (update(meals)..where((m) => m.id.equals(id))).write(
    MealsCompanion(
      at: Value(at.millisecondsSinceEpoch),
      utcOffsetMin: Value(at.timeZoneOffset.inMinutes),
      day: Value(_day(at)),
      part: Value(partAt(at)),
      timeKnown: const Value(true),
    ),
  );

  Future<void> clearQuestion(String id) =>
      (update(meals)..where((m) => m.id.equals(id))).write(const MealsCompanion(question: Value(null)));

  /// Odpoveď na otázku sa pripojí k správe a jedlo sa spracuje znova.
  Future<void> answerQuestion(Meal m, String answer) => (update(meals)..where((o) => o.id.equals(m.id))).write(
    MealsCompanion(
      originalText: Value('${m.originalText ?? ''}\n${m.question} $answer'.trim()),
      question: const Value(null),
      status: const Value(MealStatus.waiting),
      failure: const Value(null),
      timeKnown: const Value(true),
    ),
  );

  /// Potvrdí jedlo a hodnoty z obalov si zapamätá ako vlastné potraviny. Zopakované jedlo má položky už zapamätané,
  /// potravinu, ktorú používateľ medzitým opravil alebo zmazal, preto nezmení.
  Future<void> confirmMeal(String id) => transaction(() async {
    await (update(meals)..where((m) => m.id.equals(id))).write(
      const MealsCompanion(status: Value(MealStatus.confirmed), question: Value(null)),
    );
    await _rememberFoods(id);
  });

  /// Opraví názov, jednotku a živiny položky na 100 g alebo 100 ml. Množstvo zostane, rozsah odhadu tiež.
  ///
  /// Potravina, z ktorej položka vznikla, sa nezmení. Opravené hodnoty sa zapamätajú ako nová, tá má pri ďalšom
  /// zápise prednosť.
  Future<void> setItemValues(MealItem i, FoodDraft d) => transaction(() async {
    final n = d.per100.portion(i.grams);
    await (update(mealItems)..where((o) => o.id.equals(i.id))).write(
      MealItemsCompanion(
        name: Value(d.name),
        unit: Value(d.unit),
        kcal: Value(n.kcal),
        protein: Value(n.protein),
        carbs: Value(n.carbs),
        fat: Value(n.fat),
        fiber: Value(n.fiber),
        alcohol: Value(n.alcohol),
        salt: Value(n.salt),
        source: const Value(ValueSource.manual),
        confidence: const Value(null),
        edited: const Value(true),
        food: const Value(null),
        foodGroup: d.name == i.name ? const Value.absent() : Value.absentIfNull(groupOf(d.name)),
      ),
    );
    if ((await mealById(i.meal))?.meal.status == MealStatus.confirmed) await _rememberFoods(i.meal);
  });

  Future<void> _rememberFoods(String meal) async {
    for (final i in (await mealById(meal))!.items) {
      if (i.source != ValueSource.packaging && i.source != ValueSource.manual || i.name == unnamedFood) continue;
      if (i.food != null) continue;
      final f = await saveFood(
        name: i.name,
        per100: i.nutrients.portion(100, of: i.grams),
        source: i.source,
        unit: i.unit,
        state: i.state,
        group: i.foodGroup,
      );
      await (update(mealItems)..where((o) => o.id.equals(i.id))).write(MealItemsCompanion(food: Value(f.id)));
    }
  }

  /// Gramy čistého alkoholu v potvrdených jedlách od dňa [from] po [to] vrátane.
  Future<double> alcoholBetween(String from, String to) async {
    final sum = mealItems.alcohol.sum();
    final q = selectOnly(mealItems).join([innerJoin(meals, meals.id.equalsExp(mealItems.meal))])
      ..addColumns([sum])
      ..where(
        meals.day.isBetweenValues(from, to) &
            meals.status.equalsValue(MealStatus.confirmed) &
            meals.deletedAt.isNull() &
            mealItems.deletedAt.isNull(),
      );
    return (await q.getSingle()).read(sum) ?? 0;
  }

  /// Položky, na ktoré model nesmie siahnuť: platné a tie, ktoré používateľ odobral.
  Future<({List<MealItem> kept, List<String> removed})> _byUser(String meal) async {
    final all = await (select(mealItems)..where((i) => i.meal.equals(meal) & i.edited.equals(true))).get();
    return (
      kept: [...all.where((i) => i.deletedAt == null)],
      removed: [
        for (final i in all)
          if (i.deletedAt != null) i.name,
      ],
    );
  }

  /// Pošle čakajúce jedlo modelu a výsledok uloží na potvrdenie. Pri chybe jedlo čaká ďalej.
  ///
  /// Čo zadal, opravil alebo odobral používateľ, zostane, aj keď to urobil až počas čakania na odpoveď.
  Future<void> analyzeMeal(
    String id, {
    required AskLlm ask,
    required Future<Uint8List> Function(String path) readPhoto,
  }) async {
    final m = (await mealById(id))?.meal;
    if (m == null || m.status != MealStatus.waiting) return;
    final paths = [for (final p in await (select(photos)..where((p) => p.meal.equals(id))).get()) p.path];
    final jpegs = [for (final p in paths) await readPhoto(p)];
    final own = await ownList();
    final recorded = DateTime.fromMillisecondsSinceEpoch(m.at);
    final text = m.originalText ?? '';
    final before = await _byUser(id);
    final prompt = mealPrompt(
      text,
      now: recorded,
      photos: jpegs.isNotEmpty,
      own: own,
      kept: [for (final i in before.kept) (name: i.name, amount: i.grams, unit: i.unit)],
      removed: before.removed,
      usual: usualIn(text, await usualPortions()),
    );
    MealAnalysis parse(String answer) =>
        parseMeal(answer, own: own, text: text, photos: jpegs.isNotEmpty, mayBeEmpty: before.kept.isNotEmpty);

    MealAnalysis result;
    try {
      result = parse(await ask(mealRules, prompt, jpegs));
    } on FormatException catch (e) {
      final again = '$prompt\nYour previous answer was rejected: ${e.message}. Return the corrected JSON only.';
      try {
        result = parse(await ask(mealRules, again, jpegs));
      } on FormatException catch (e) {
        throw LlmException(LlmFailure.badAnswer, e.message);
      }
    }
    final at = switch (result.eatenAt) {
      null => recorded,
      final said when m.dayChosen => _onDay(dayFromKey(m.day), said),
      // Jedlo z budúcnosti alebo spred mesiacov je omyl modelu, platí čas zápisu.
      final said => !said.isAfter(recorded) && recorded.difference(said).inDays <= 31 ? said : recorded,
    };
    await transaction(() async {
      final now = DateTime.now();
      final current = await mealById(id);
      if (current == null || current.meal.status != MealStatus.waiting) return;
      for (final old in current.items) {
        if (!old.edited) await trash(mealItems, old.id, now);
      }
      final mine = await _byUser(id);
      final taken = {for (final i in mine.kept) plain(i.name), ...mine.removed.map(plain)};
      for (final d in result.items) {
        if (!taken.contains(plain(d.name))) await addItem(id, d, byUser: false);
      }
      // Po odpovedi na otázku by „včera“ posunulo jedlo o ďalší deň. Čas mohol používateľ opraviť aj počas čakania.
      final timeKnown = current.meal.timeKnown;
      if (!timeKnown) await setMealTime(id, at);
      await (update(meals)..where((m) => m.id.equals(id))).write(
        MealsCompanion(
          part: timeKnown || result.part == null ? const Value.absent() : Value(result.part!),
          status: const Value(MealStatus.toConfirm),
          question: Value(result.question),
        ),
      );
    });
  }

  Future<bool> isClosed(String day, {required DateTime today}) async => (await customSelect(
    'SELECT 1 WHERE ? IN (${closedDays(today)})',
    variables: [Variable(day)],
    readsFrom: {days, meals},
  ).get()).isNotEmpty;

  /// Otvorený deň zostane otvorený, aj keď sa skončí.
  Future<void> setClosed(String day, {required bool closed}) => into(days).insert(
    DaysCompanion.insert(day: day, closed: Value(closed)),
    onConflict: DoUpdate((_) => DaysCompanion(closed: Value(closed))),
  );
}
