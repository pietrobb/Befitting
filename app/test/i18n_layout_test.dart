import 'dart:convert';
import 'dart:io';
import 'dart:ui' show ImageByteFormat;

import 'package:befitting/about_page.dart';
import 'package:befitting/add_meal_page.dart';
import 'package:befitting/ai_consent.dart';
import 'package:befitting/ai_page.dart';
import 'package:befitting/alcohol.dart';
import 'package:befitting/app_data.dart';
import 'package:befitting/cloche.dart';
import 'package:befitting/commentator.dart';
import 'package:befitting/data_page.dart';
import 'package:befitting/day_note.dart';
import 'package:befitting/design.dart';
import 'package:befitting/draft.dart';
import 'package:befitting/facts_account.dart';
import 'package:befitting/favorites.dart';
import 'package:befitting/food_picker.dart';
import 'package:befitting/food_values.dart';
import 'package:befitting/goal_card.dart';
import 'package:befitting/health_page.dart';
import 'package:befitting/heart_page.dart';
import 'package:befitting/history_page.dart';
import 'package:befitting/language.dart';
import 'package:befitting/look.dart';
import 'package:befitting/manual_page.dart';
import 'package:befitting/meal_page.dart';
import 'package:befitting/meal_search_page.dart';
import 'package:befitting/measures_page.dart';
import 'package:befitting/outbox.dart';
import 'package:befitting/product_page.dart';
import 'package:befitting/profile_page.dart';
import 'package:befitting/recipes_page.dart';
import 'package:befitting/reminders_page.dart';
import 'package:befitting/review_page.dart';
import 'package:befitting/routes_page.dart';
import 'package:befitting/split_page.dart';
import 'package:befitting/sport.dart';
import 'package:befitting/stats_page.dart';
import 'package:befitting/today_page.dart';
import 'package:befitting/track_view.dart';
import 'package:befitting/tracking_page.dart';
import 'package:befitting/tracking.dart';
import 'package:befitting/tracking_settings_page.dart';
import 'package:befitting/trash_page.dart';
import 'package:befitting/trim_page.dart';
import 'package:befitting/trouble_page.dart';
import 'package:befitting/voice.dart';
import 'package:befitting/weigh_page.dart';
import 'package:befitting/weight_why_page.dart';
import 'package:befitting_core/befitting_core.dart';
import 'package:befitting_core/database.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:maplibre_gl/maplibre_gl.dart';

import 'day_test.dart' show FakeMap;

class NoKeys extends KeyStore {
  @override
  Future<String?> read(LlmProvider p) async => null;
}

Map<String, Object?> _texts(String language) => language == 'sk'
    ? const {}
    : jsonDecode(File('assets/i18n/$language.json').readAsStringSync()) as Map<String, Object?>;

/// Dialóg otvorený hneď po zobrazení.
class _Opened extends StatefulWidget {
  const _Opened(this.open);
  final Future<void> Function(BuildContext) open;

  @override
  State<_Opened> createState() => _OpenedState();
}

class _OpenedState extends State<_Opened> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => widget.open(context));
  }

  @override
  Widget build(BuildContext context) => const SizedBox();
}

/// Dlhšie preklady nesmú na úzkom displeji pretiecť.
void main() {
  late Directory dir;
  late AppData app;
  var heart = const <String, Object?>{};

  setUpAll(() async {
    for (final (family, file) in [
      ('Figtree', 'Figtree.ttf'),
      ('Bricolage Grotesque', 'BricolageGrotesque.ttf'),
      ('Playfair Display', 'PlayfairDisplay-Italic.ttf'),
    ]) {
      final bytes = File('assets/fonts/$file').readAsBytesSync();
      await (FontLoader(family)..addFont(Future.value(ByteData.sublistView(bytes)))).load();
    }
  });

  setUp(() {
    dir = Directory.systemTemp.createTempSync('befitting');
    Directory('${dir.path}/tracks').createSync();
    File('${dir.path}/map_off').createSync();
    app = AppData(
      dir,
      BefittingDb(NativeDatabase.memory()),
      Voice(File('assets/voices/komornik.json').readAsStringSync(), {
        for (final p in [Persona.hrdina, Persona.krcmar, Persona.kazatel])
          p: File('assets/voices/${p.name}.json').readAsStringSync(),
      }),
      keys: NoKeys(),
    );
    MapLibrePlatform.createInstance = FakeMap.new;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('befitting/tracking'),
      (call) async => call.method == 'healthState'
          ? {
              'state': 'ready',
              'granted': ['steps', 'heart', 'sleep'],
            }
          : call.method == 'heart'
          ? heart
          : call.method == 'status'
          ? {
              'stepCounter': true,
              'today': dayKey(app.today),
              'stepDays': {dayKey(app.today): 14321},
              'tracksDir': '${dir.path}/tracks',
            }
          : null,
    );
  });

  tearDown(() async {
    I18n.use('sk', const {});
    await app.db.close();
    dir.deleteSync(recursive: true);
  });

  Future<String> fill() async {
    late String last;
    for (var i = 8; i >= 0; i--) {
      final day = app.today.subtract(Duration(days: i));
      DateTime at(int hour) => DateTime(day.year, day.month, day.day, hour);
      await app.db.setWeight(98.4 - i / 10, at(7));
      await app.db.setMeasure(MeasureKind.waist, 101.5, at(7));
      last = await app.db.addMeal(at(8), status: MealStatus.toConfirm);
      await app.db.addItem(
        last,
        FoodDraft(name: 'Ovsené vločky', amount: 1250, per100: const Nutrients(kcal: 372), source: ValueSource.table),
      );
      await app.db.addItem(
        last,
        FoodDraft(name: 'Víno', amount: 200, per100: drinkPer100(percent: 12.5), source: ValueSource.manual),
      );
      if (i > 0) {
        await app.db.confirmMeal(last);
        await app.db.setClosed(dayKey(day), closed: true);
      }
      final start = day.add(const Duration(hours: 9)).millisecondsSinceEpoch;
      File('${dir.path}/tracks/$start.track').writeAsStringSync(
        [
          'S;$start;0;0',
          for (var s = 0; s <= 4200; s += 5) 'P;${start + s * 1000};${10 + s * 1.4 / 111194.93};20.0;5;;1.4',
          for (var s = 0; s < 4200; s += 5) 'K;${start + s * 1000};9',
          'E;${start + 4200000};WALK;still',
        ].join('\n'),
      );
    }
    await app.db.saveHealthDays([
      for (var i = 0; i < 9; i++)
        HealthDay(
          day: dayKey(app.today.subtract(Duration(days: i))),
          sleepMin: 440 + i,
          restingBpm: 58,
          minBpm: 48,
          maxBpm: 150,
        ),
    ]);
    await app.db.saveDayNote(dayKey(app.today), sleep: Feeling.good, mood: Feeling.bad);
    app.healthOn = true;
    final oats = (await app.db.mealById(last))!;
    await app.db.saveFavorite(MealEntry(oats.meal, [oats.items.first]), 'Ovsené vločky', DateTime.now());
    final before = DateTime.now().subtract(const Duration(days: 5));
    await app.db.addMeal(before, text: '1', status: MealStatus.toConfirm);
    // Aby mal aj kôš čo ukázať.
    await app.db.trash(
      app.db.meals,
      (await app.db.mealsOn(dayKey(app.today.subtract(const Duration(days: 3))))).first.meal.id,
      DateTime.now(),
    );
    final waist = (await app.db.measures(MeasureKind.waist)).last;
    await app.db.trash(app.db.bodyMeasures, waist.id, DateTime.now());
    await app.db.saveFood(
      name: 'Víno',
      per100: drinkPer100(percent: 12.5),
      source: ValueSource.manual,
      unit: FoodUnit.ml,
    );
    await app.db.saveProfile(
      (await app.db.profile()).copyWith(
        sex: const Value(Sex.male),
        heightCm: const Value(180),
        birthYear: Value(app.today.year - 50),
        targetWeightKg: const Value(85),
        goalKcal: const Value(2050),
        goalProteinG: const Value(150),
      ),
    );
    return last;
  }

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 12; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 10)));
      await tester.pump(const Duration(milliseconds: 60));
    }
  }

  for (final (language, dark) in [for (final l in languages.keys) (l, false), ('sk', true)]) {
    testWidgets('$language${dark ? ' v tmavom' : ''}: obrazovky sa zmestia na šírku 320 a sú preložené', (
      tester,
    ) async {
      Palette.look.value = dark;
      addTearDown(() => Palette.look.value = false);
      I18n.use(language, _texts(language), english: _texts('en'));
      tester.view.physicalSize = const Size(320, 3000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final meal = (await tester.runAsync(fill))!;
      final choices = (await tester.runAsync(() => ownChoices(app.db)))!;

      final found = <String>[];
      var page = '';
      // Potraviny v údajoch testu sú slovenské naozaj.
      final own = {'Ovsené vločky', 'Víno'};
      final translated = I18n.language == 'sk' ? const <String, Object?>{} : _texts(language);
      final fine = {...own, ...translated.values.whereType<String>()};
      void slovak() {
        for (final t in tester.widgetList<RichText>(find.byType(RichText))) {
          final text = t.text.toPlainText();
          if (translated.containsKey(text) && !fine.contains(text)) found.add('$page: po slovensky „$text“');
        }
      }

      final before = FlutterError.onError;
      FlutterError.onError = (e) => found.add('$page: ${e.exceptionAsString().split('\n').first} ${e.context ?? ''}');
      Track track() => app.movement.tracks.first;
      for (final (name, build) in [
        ('Dnes', () => TodayPage(app, onMovement: () {})),
        (
          'Poznámka ku dňu',
          () => _Opened((context) async => askDayNote(context, await app.db.dayNote(dayKey(app.today)))),
        ),
        ('Pohyb', () => TrackingPage(app)),
        ('Štatistiky', () => StatsPage(app)),
        (
          'Prečo váha stojí',
          () => WeightWhyPage(
            WeightWhy(
              weighings: 28,
              days: 28,
              kg: 0.3,
              errorKg: 0.9,
              reasons: [
                IntakeReason(2350, Expenditure(kcal: 2300, errorKcal: 126, days: 28, to: app.today), goal: 2050),
                const FormulaReason(formula: 2900, measured: 2300),
                LowDaysReason([app.today], eatenWithout: 2400),
                const OpenDaysReason(4, 28),
                const SaltReason(recent: 14, before: 8),
                const AlcoholReason(kcalPerDay: 120, gramsPerWeek: 120),
                const MovementReason(before: 300, after: 100),
                const MovementReason(before: 100, after: 300),
                const WaistReason(2),
              ],
              unknowns: const [FewClosedDays(20, 28), SaltUnknown(0.4)],
            ),
          ),
        ),
        ('Prehľad', () => ReviewPage(app)),
        ('Pridať jedlo', () => AddMealPage(app)),
        (
          'Rozpísané jedlo',
          () {
            MealDraft(dir).write(app.today, '1', const []);
            return AddMealPage(app);
          },
        ),
        ('Jedlo', () => MealPage(app, meal)),
        (
          'Bežná porcia',
          () => _Opened((context) => askAmount(context, app, choices.firstWhere((c) => c.name == 'Víno'))),
        ),
        (
          'Názov obľúbeného',
          () => _Opened((context) async => addFavorite(context, app, (await app.db.mealById(meal))!)),
        ),
        ('Potravina', () => FoodPicker(app, choices)),
        (
          'Potraviny',
          () {
            app.outbox.add('1', const ProductLabel(), const {});
            return FoodsPage(app);
          },
        ),
        (
          'Nový výrobok',
          () {
            app.shareProducts = true;
            return ProductPage(
              app,
              '1',
              message: '',
              known: const Product('1', name: '1', drink: true),
            );
          },
        ),
        ('Účet databázy', () => _Opened((context) => askFactsAccount(context, app))),
        ('Údaje', () => ProfilePage(app)),
        ('Komentátor', () => CommentatorPage(app)),
        for (final (name, state) in const [
          ('nájdený', {'state': 'ready', 'name': 'HW9', 'connected': true, 'bpm': 124}),
          ('stratený', {'state': 'ready', 'name': 'HW9'}),
          ('bez tepu', {'state': 'ready', 'name': 'HW9', 'connected': true}),
          ('hľadanie', {'state': 'ready', 'searching': true}),
          ('žiadny', {'state': 'ready'}),
          ('bez povolenia', {'state': 'denied'}),
          ('vypnuté Bluetooth', {'state': 'off'}),
          ('bez Bluetooth', {'state': 'missing'}),
        ])
          (
            'Snímač tepu $name',
            () {
              heart = state;
              return const HeartPage();
            },
          ),
        (
          'Trasa s tepom',
          () => SingleChildScrollView(
            child: TrackDetail(
              Track.parse('x', 'S;0;1;60\nR;0;120\nR;5000;124\nE;600000;INDOOR;x\n'),
              heartEnergyKcal: 1240,
              onDelete: () {},
              onDecide: (_) {},
              onWeight: (_) {},
            ),
          ),
        ),
        ('Merania', () => MeasuresPage(app)),
        ('Váha dňa', () => MeasuresPage(app, day: app.today)),
        ('Váženie', () => WeighPage(app, daily: true)),
        ('História', () => HistoryPage(app)),
        ('Hľadanie jedál', () => MealSearchPage(app)),
        ('Ručný pohyb', () => ManualPage(app)),
        (
          'Pohyb z opisu',
          () => ManualPage(
            app,
            track: Track.parse(
              'h',
              handTrack(
                start: DateTime(2026, 12, 27, 10),
                duration: const Duration(minutes: 30),
                sport: Sport.other,
                described: (name: 'odhadzovanie snehu', met: 6),
              ),
            ),
          ),
        ),
        ('AI', () => AiPage(app)),
        ('Súhlas s AI', () => _Opened((context) => askAiConsent(context, app))),
        ('Poloha na pozadí', () => _Opened((context) => fixProblem(context, const TrackingProblem('', 'background')))),
        ('O appke', () => const AboutPage()),
        ('Zálohy', () => DataPage(app)),
        ('Poškodené dáta', () => TroublePage(dir, 'SqliteException(26)', onRetry: () async {})),
        ('Pripomienky', () => RemindersPage(app)),
        ('Sledovanie', () => TrackingSettingsPage(app)),
        ('Health Connect', () => HealthPage(app)),
        ('Jazyk', () => LanguagePage(app)),
        ('Vzhľad', () => LookPage(app)),
        ('Kôš', () => TrashPage(app)),
        ('Podrobnosti', () => RoutesPage(app, day: app.today)),
        (
          'Trasa',
          () => SingleChildScrollView(
            child: TrackDetail(track(), energyKcal: 250, onDelete: () {}, onDecide: (_) {}, onWeight: (_) {}),
          ),
        ),
        for (final sport in ['BIKE', 'OTHER'])
          (
            'Jazda $sport',
            () => SingleChildScrollView(
              child: TrackDetail(
                Track.parse('x', 'S;0;1;60\nA;$sport\nP;0;10.0;20.0;5;;\nP;600000;10.009;20.0;5;;\nE;600000;WALK;x\n'),
                onDelete: () {},
                onDecide: (_) {},
                onWeight: (_) {},
              ),
            ),
          ),
        ('Rozdelenie', () => SplitPage(app, track())),
        ('Orezanie', () => TrimPage(app, track())),
        ('Vlastné hodnoty', () => const FoodValuesDialog(drink: true)),
        (
          'Nesediace hodnoty',
          () => const FoodValuesDialog(name: '1', askAmount: false, per100: Nutrients(kcal: 137, carbs: 80, fat: 7)),
        ),
        ('Nápoje', () => const _Opened(askDrink)),
        ('Ako idete', () => const _Opened(askSport)),
        ('Body', () => const _Opened(showGoalInfo)),
      ]) {
        page = name;
        final widget = build();
        await tester.pumpWidget(
          MaterialApp(
            key: UniqueKey(),
            theme: befittingTheme(),
            home: Scaffold(body: widget),
          ),
        );
        await settle(tester);
        // Prázdna obrazovka pred načítaním trás by prešla vždy.
        final content = switch (widget) {
          TodayPage() => find.byType(Cloche),
          TrackingPage() => find.byType(GoalCard),
          _ => null,
        };
        if (content != null) {
          for (var i = 0; i < 20 && content.evaluate().isEmpty; i++) {
            await settle(tester);
          }
          expect(content, findsOneWidget);
        }
        slovak();
        if (dark) {
          // Linux aj macOS vyhladzujú písmo tak, že meranie za farbu tenkého textu vezme len jeho okraje.
          if (Platform.isWindows) {
            final read = await textContrastGuideline.evaluate(tester);
            // To isté sa všade stane tenkému znaku %.
            final thin = read.reason?.contains('label: "%"') ?? false;
            if (!read.passed && !thin) found.add('$page: ${read.reason}');
          }
          // Na pozretie: priečinok v premennej SNIMKY dostane obrázok každej obrazovky.
          if (Platform.environment['SNIMKY'] case final to?) {
            final image = await tester.runAsync(() => captureImage(tester.allElements.first));
            final png = await tester.runAsync(() => image!.toByteData(format: ImageByteFormat.png));
            File('$to/$name.png').writeAsBytesSync(png!.buffer.asUint8List());
          }
        }
        if (widget is HeartPage && heart['state'] == 'ready' && heart['searching'] != true) {
          await tester.tap(find.byIcon(Icons.bluetooth_searching_rounded));
          await settle(tester);
          slovak();
        }
        if (widget is StatsPage) {
          await tester.tap(find.text(tr('Týždeň')));
          await settle(tester);
          slovak();
        }
      }
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));
      FlutterError.onError = before;
      expect(found.toSet(), isEmpty);
    });
  }
}
