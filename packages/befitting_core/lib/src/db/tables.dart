import 'package:drift/drift.dart';

import '../expenditure.dart';
import '../llm.dart';
import 'ids.dart';

/// Odkiaľ je hodnota jedla.
enum ValueSource { packaging, own, database, table, aiEstimate, manual }

/// Stav, v akom sa jedlo vážilo.
enum FoodState { raw, cooked, asEaten }

enum FoodUnit { g, ml }

/// Skupina medzi zdrojmi kalórií. [other] = určite do žiadnej nepatrí.
enum FoodGroup { sweets, nuts, cheese, bread, fats, meat, fish, other }

enum DayPart { breakfast, lunch, dinner, snack }

enum MealStatus { waiting, toConfirm, confirmed }

enum PhotoKind { packaging, plate }

enum MeasureKind { weight, waist }

/// Odkiaľ je miera alebo počet krokov.
enum RecordSource { manual, phone, health, imported }

enum ActivityKind { walk, run, indoor, exercise, unplaced, bike, scooter, skates, other }

enum HeightMethod { barometer, terrain }

/// Spoločné pre všetky záznamy, ktoré používateľ vidí a môže zmazať.
///
/// Kľúč je UUID, aby sa dali neskôr spojiť dáta z viacerých zariadení. Časy sú v ms UTC.
mixin Record on Table {
  TextColumn get id => text().clientDefault(newId)();
  IntColumn get deletedAt => integer().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Okamih s posunom pásma a dňom, do ktorého patrí (`2026-03-09`, deň sa končí o 4:00).
mixin Moment on Table {
  IntColumn get at => integer()();
  IntColumn get utcOffsetMin => integer()();
  TextColumn get day => text()();
}

/// Kalórie a živiny. Sacharidy sú bez vlákniny.
mixin NutrientColumns on Table {
  RealColumn get kcal => real()();
  RealColumn get protein => real()();
  RealColumn get carbs => real()();
  RealColumn get fat => real()();
  RealColumn get fiber => real().withDefault(const Constant(0))();
  RealColumn get alcohol => real().withDefault(const Constant(0))();

  /// Gramy soli, `null` = nevie sa.
  RealColumn get salt => real().nullable()();
}

class Profiles extends Table with Record {
  RealColumn get heightCm => real().nullable()();
  IntColumn get birthYear => integer().nullable()();
  TextColumn get sex => textEnum<Sex>().nullable()();
  RealColumn get targetWeightKg => real().nullable()();
  RealColumn get goalKcal => real().nullable()();
  RealColumn get goalProteinG => real().nullable()();
  RealColumn get activityFactor => real().withDefault(const Constant(1.375))();
  IntColumn get dayEndHour => integer().withDefault(const Constant(4))();
}

/// Potravina s hodnotami na 100 g alebo 100 ml.
@TableIndex(name: 'foods_barcode', columns: {#barcode})
class Foods extends Table with Record, NutrientColumns {
  TextColumn get name => text()();
  TextColumn get brand => text().nullable()();
  TextColumn get barcode => text().nullable()();
  TextColumn get unit => textEnum<FoodUnit>().withDefault(const Constant('g'))();
  TextColumn get state => textEnum<FoodState>().withDefault(const Constant('asEaten'))();
  TextColumn get source => textEnum<ValueSource>()();

  /// Obsah celého balenia v [unit].
  RealColumn get pack => real().nullable()();

  /// `null` = nevie sa, skúsi sa podľa názvu.
  TextColumn get foodGroup => textEnum<FoodGroup>().nullable()();
}

class Recipes extends Table with Record {
  TextColumn get name => text()();
  RealColumn get cookedGrams => real()();
}

@TableIndex(name: 'recipe_items_recipe', columns: {#recipe})
@TableIndex(name: 'recipe_items_food', columns: {#food})
class RecipeItems extends Table with Record {
  TextColumn get recipe => text().references(Recipes, #id, onDelete: KeyAction.cascade)();
  TextColumn get food => text().references(Foods, #id)();
  RealColumn get grams => real()();
}

@TableIndex(name: 'meals_day', columns: {#day})
class Meals extends Table with Record, Moment {
  TextColumn get part => textEnum<DayPart>()();
  TextColumn get originalText => text().nullable()();
  TextColumn get status => textEnum<MealStatus>()();

  /// Otázka modelu, na ktorú používateľ ešte neodpovedal.
  TextColumn get question => text().nullable()();

  /// Čas jedla už určil model alebo používateľ, ďalšie spracovanie ho nemení.
  BoolColumn get timeKnown => boolean().withDefault(const Constant(false))();

  /// Deň vybral používateľ pri zápise staršieho dňa, zo správy sa berie len hodina.
  BoolColumn get dayChosen => boolean().withDefault(const Constant(false))();

  /// Chyba, pre ktorú sa čakajúce jedlo samo znova neposiela. Skúsi to až používateľ.
  TextColumn get failure => textEnum<LlmFailure>().nullable()();
}

/// Hodnoty sú uložené priamo tu, takže oprava potraviny nezmení históriu.
@TableIndex(name: 'meal_items_meal', columns: {#meal})
class MealItems extends Table with Record, NutrientColumns {
  TextColumn get meal => text().references(Meals, #id, onDelete: KeyAction.cascade)();
  TextColumn get name => text()();

  /// Množstvo v [unit].
  RealColumn get grams => real()();
  TextColumn get unit => textEnum<FoodUnit>().withDefault(const Constant('g'))();
  RealColumn get gramsMin => real().nullable()();
  RealColumn get gramsMax => real().nullable()();
  TextColumn get state => textEnum<FoodState>().withDefault(const Constant('asEaten'))();
  TextColumn get source => textEnum<ValueSource>()();
  RealColumn get confidence => real().nullable()();

  /// Položku pridal, opravil alebo odobral používateľ, ďalšie spracovanie ju nemení.
  BoolColumn get edited => boolean().withDefault(const Constant(false))();

  /// Potravina, do ktorej sa hodnoty položky už uložili. Bez cudzieho kľúča: zmazaná potravina sa nemá vrátiť.
  TextColumn get food => text().nullable()();

  /// Skupinu určila AI, databáza výrobkov alebo názov v čase zápisu, preto platí aj po zmene jazyka.
  /// `null` = nevie sa, skúsi sa podľa názvu.
  TextColumn get foodGroup => textEnum<FoodGroup>().nullable()();
}

/// Obľúbené jedlo na zápis jedným ťuknutím. Má vlastnú kópiu položiek, úprava ani zmazanie jedla v denníku ho nezmení.
class Favorites extends Table with Record {
  TextColumn get name => text()();

  /// Menšie je v zozname vyššie, pri rovnakom rozhoduje poradie pridania.
  IntColumn get position => integer().withDefault(const Constant(0))();
}

@TableIndex(name: 'favorite_items_favorite', columns: {#favorite})
class FavoriteItems extends Table with Record, NutrientColumns {
  TextColumn get favorite => text().references(Favorites, #id, onDelete: KeyAction.cascade)();
  TextColumn get name => text()();
  RealColumn get grams => real()();
  TextColumn get unit => textEnum<FoodUnit>().withDefault(const Constant('g'))();

  /// Rozsah odhadu. Jedlo s odhadom treba pri každom zápise potvrdiť.
  RealColumn get gramsMin => real().nullable()();
  RealColumn get gramsMax => real().nullable()();
  TextColumn get state => textEnum<FoodState>().withDefault(const Constant('asEaten'))();
  TextColumn get source => textEnum<ValueSource>()();
  RealColumn get confidence => real().nullable()();

  /// Potravina, z ktorej sa berú aktuálne hodnoty, kým nie je zmazaná. Bez cudzieho kľúča ako pri položke jedla.
  TextColumn get food => text().nullable()();
  TextColumn get foodGroup => textEnum<FoodGroup>().nullable()();
}

@TableIndex(name: 'photos_meal', columns: {#meal})
class Photos extends Table with Record {
  TextColumn get meal => text().references(Meals, #id, onDelete: KeyAction.cascade)();
  TextColumn get path => text()();
  TextColumn get kind => textEnum<PhotoKind>()();
}

/// Váha v kg alebo pás v cm.
@TableIndex(name: 'body_measures_day', columns: {#kind, #day})
class BodyMeasures extends Table with Record, Moment {
  TextColumn get kind => textEnum<MeasureKind>()();
  RealColumn get value => real()();
  TextColumn get source => textEnum<RecordSource>()();
}

/// Ako sa človek vyspal alebo cítil.
enum Feeling { bad, fair, good }

/// Uzavretie dňa a poznámky k nemu.
class Days extends Table {
  TextColumn get day => text()();

  /// `null` = používateľ o uzavretí nerozhodol, deň má len poznámku.
  BoolColumn get closed => boolean().nullable()();
  TextColumn get sleep => textEnum<Feeling>().nullable()();
  TextColumn get mood => textEnum<Feeling>().nullable()();
  TextColumn get note => text().nullable()();

  @override
  Set<Column> get primaryKey => {day};
}

/// [at] je začiatok aktivity.
@TableIndex(name: 'activities_day', columns: {#day})
@TableIndex(name: 'activities_route', columns: {#route})
class Activities extends Table with Record, Moment {
  IntColumn get endAt => integer()();
  TextColumn get kind => textEnum<ActivityKind>()();
  RealColumn get distanceM => real().nullable()();
  RealColumn get ascentM => real().nullable()();
  RealColumn get descentM => real().nullable()();
  RealColumn get energyKcal => real().nullable()();
  IntColumn get steps => integer().nullable()();

  /// `null` = výška sa nezmerala.
  TextColumn get heightMethod => textEnum<HeightMethod>().nullable()();
  TextColumn get route => text().nullable().references(KnownRoutes, #id, onDelete: KeyAction.setNull)();

  /// Záznam v pôvodnom zdroji, napríklad `track:1798355400000`. Ten istý sa nevloží dvakrát.
  TextColumn get origin => text().nullable().unique()();
}

/// Body nemajú vlastné UUID, je ich veľa a samostatne sa nemenia.
class TrackPoints extends Table {
  TextColumn get activity => text().references(Activities, #id, onDelete: KeyAction.cascade)();
  IntColumn get at => integer()();
  RealColumn get lat => real()();
  RealColumn get lon => real()();
  RealColumn get accuracyM => real()();
  RealColumn get pressureHpa => real().nullable()();

  /// Výška nad začiatkom trasy.
  RealColumn get heightM => real().nullable()();

  @override
  Set<Column> get primaryKey => {activity, at};

  @override
  bool get withoutRowId => true;
}

class KnownRoutes extends Table with Record {
  TextColumn get name => text()();

  /// Vzorová trasa, zakódovaná poloha bodov.
  TextColumn get shape => text()();
  RealColumn get averageAscentM => real().nullable()();
}

class StepDays extends Table {
  TextColumn get day => text()();
  IntColumn get steps => integer()();
  TextColumn get source => textEnum<RecordSource>()();

  @override
  Set<Column> get primaryKey => {day};
}

/// Údaje dňa prevzaté z Health Connect, `null` = nie sú. Sú mimo vlastných údajov, aby sa s nimi nesčítali a dali sa
/// naraz zmazať.
class HealthDays extends Table {
  TextColumn get day => text()();
  IntColumn get steps => integer().nullable()();

  /// Noc patrí dňu, v ktorom sa človek zobudil.
  IntColumn get sleepMin => integer().nullable()();
  IntColumn get restingBpm => integer().nullable()();
  IntColumn get meanBpm => integer().nullable()();
  IntColumn get minBpm => integer().nullable()();
  IntColumn get maxBpm => integer().nullable()();

  @override
  Set<Column> get primaryKey => {day};
}

/// Pôvodné hodnoty zmenených záznamov ako JSON. Zapisujú ich spúšťače v databáze.
@TableIndex(name: 'change_logs_record', columns: {#changedTable, #record})
class ChangeLogs extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get changedTable => text()();
  TextColumn get record => text()();
  IntColumn get at => integer()();
  TextColumn get oldValue => text()();
}
