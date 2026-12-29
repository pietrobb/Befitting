import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:befitting/app_data.dart';
import 'package:befitting/charts.dart';
import 'package:befitting/design.dart';
import 'package:befitting/profile_page.dart';
import 'package:befitting/meal_page.dart';
import 'package:befitting/review_page.dart';
import 'package:befitting/stats_page.dart';
import 'package:befitting/today_page.dart';
import 'package:befitting/track_view.dart';
import 'package:befitting/voice.dart';
import 'package:befitting/weight_why_page.dart';
import 'package:befitting_core/befitting_core.dart';
import 'package:befitting_core/database.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

class NoKeys extends KeyStore {
  @override
  Future<String?> read(LlmProvider p) async => null;
}

void main() {
  final pack = File('assets/voices/komornik.json').readAsStringSync();
  late Directory dir;
  late AppData app;
  late DateTime today;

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
    app = AppData(dir, BefittingDb(NativeDatabase.memory()), Voice(pack), keys: NoKeys());
    today = app.today;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('befitting/tracking'),
      (call) async => {'enabled': true, 'serviceRunning': true, 'tracksDir': '${dir.path}/tracks'},
    );
  });

  tearDown(() async {
    await app.db.close();
    dir.deleteSync(recursive: true);
  });

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 20; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 15)));
      await tester.pump(const Duration(milliseconds: 60));
    }
  }

  final frame = GlobalKey();
  Future<void> show(WidgetTester tester, Widget page, {double width = 320}) async {
    tester.view.physicalSize = Size(width, 2600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: befittingTheme(),
        home: RepaintBoundary(
          key: frame,
          child: Scaffold(body: page),
        ),
      ),
    );
    // Prvé načítanie trás a dní trvá dlhšie než jedno prekreslenie.
    for (var i = 0; i < 10 && find.byType(TextButton).evaluate().isEmpty; i++) {
      await settle(tester);
    }
    await settle(tester);
    await settle(tester);
    expect(tester.takeException(), isNull);
  }

  /// Obrázok na prezretie, len keď si ho niekto vypýta premennou BEFITTING_SHOTS.
  Future<void> shot(WidgetTester tester, String name) async {
    final to = Platform.environment['BEFITTING_SHOTS'];
    if (to == null) return;
    await tester.runAsync(() async {
      final image = await (frame.currentContext!.findRenderObject()! as RenderRepaintBoundary).toImage(pixelRatio: 1.5);
      final png = await image.toByteData(format: ui.ImageByteFormat.png);
      File('$to/$name.png').writeAsBytesSync(png!.buffer.asUint8List());
    });
  }

  /// Uzavreté dni od včera dozadu, príjem 2 350 kcal a váha klesá o 0,05 kg denne.
  Future<void> diary(int days) async {
    final r = Random(3);
    for (var i = 1; i <= days; i++) {
      final day = today.subtract(Duration(days: i));
      DateTime at(int hour) => DateTime(day.year, day.month, day.day, hour);
      await app.db.setWeight(95 + 0.05 * i + (r.nextDouble() - 0.5) * 0.8, at(7));
      if (i % 7 == 0) await app.db.setMeasure(MeasureKind.waist, 100 + 0.1 * i, at(7));
      for (final (name, kcal, hour) in [
        ('Ovsené vločky', 450.0, 8),
        ('Kuracie prsia', 600.0, 12),
        ('Olivový olej', 500.0, 13),
        ('Koláč', 300.0, 16),
        ('Syr', 500.0, 19),
      ]) {
        final id = await app.db.addMeal(at(hour), status: MealStatus.toConfirm);
        await app.db.addItem(
          id,
          FoodDraft(
            name: name,
            amount: 100,
            per100: Nutrients(kcal: kcal),
            source: ValueSource.table,
          ),
        );
        if (i % 6 == 0 && hour == 19) {
          await app.db.addItem(
            id,
            FoodDraft(name: 'Víno', amount: 200, per100: drinkPer100(percent: 12.5), source: ValueSource.manual),
          );
        }
        await app.db.confirmMeal(id);
      }
      await app.db.setClosed(dayKey(day), closed: true);
    }
  }

  void walk(int daysAgo, {int minutes = 40}) {
    final start = today.subtract(Duration(days: daysAgo)).add(const Duration(hours: 9)).millisecondsSinceEpoch;
    File('${dir.path}/tracks/$start.track').writeAsStringSync(
      [
        'S;$start;0;0',
        for (var s = 0; s <= minutes * 60; s += 5) 'P;${start + s * 1000};${10 + s * 1.4 / 111194.93};20.0;5;;1.4',
        for (var s = 0; s < minutes * 60; s += 5) 'K;${start + s * 1000};9',
        'E;${start + minutes * 60000};WALK;still',
      ].join('\n'),
    );
  }

  testWidgets('prázdny denník povie, čo treba, a nič si nevymýšľa', (tester) async {
    await show(tester, StatsPage(app));
    expect(find.text('V tomto období nie je žiadne váženie.'), findsOneWidget);
    expect(find.text('čoskoro'), findsOneWidget);
    expect(find.textContaining('uzavretých dní 0 a vážení 0'), findsOneWidget);
    expect(find.text('Príjem po dňoch'), findsNothing);
    expect(find.text('0,0 km', findRichText: true), findsOneWidget);
  });

  testWidgets('mesiac: váha, príjem, skutočná spotreba, zdroje, alkohol, pás a trasy', (tester) async {
    await tester.runAsync(() => diary(32));
    for (final d in [1, 3, 4, 9, 15, 16, 22]) {
      walk(d, minutes: 20 + 7 * d % 30);
    }
    await show(tester, StatsPage(app), width: 390);
    expect(find.textContaining('kcal denne, 27 uzavretých dní'), findsOneWidget);
    expect(find.textContaining('za 32 dní'), findsOneWidget);
    expect(find.text('Traja podozriví. Jeden z nich je koláč.'), findsNothing, reason: 'koláč nie je v prvej trojke');
    expect(find.text('Najväčšie zdroje kalórií'), findsOneWidget);
    expect(find.text('Mäso a údeniny'), findsOneWidget);
    expect(find.text('Olej, maslo a iné tuky'), findsOneWidget);
    expect(find.text('Pás'), findsOneWidget);
    expect(find.text('Alkohol po týždňoch'), findsOneWidget);
    expect(find.text('Pešo vonku po týždňoch'), findsOneWidget);
    await shot(tester, 'mesiac');

    for (final (label, bars) in [('Týždeň', 7), ('Rok', 52)]) {
      await tester.tap(find.text(label));
      await settle(tester);
      expect(tester.takeException(), isNull);
      expect(tester.widgetList<BarChart>(find.byType(BarChart)).first.bars, hasLength(bars));
      await shot(tester, label);
    }
  });

  testWidgets('prečo váha stojí: dôvody s číslami a čo sa povedať nedá', (tester) async {
    await tester.runAsync(() async {
      for (var i = 28; i >= 1; i--) {
        final day = today.subtract(Duration(days: i));
        DateTime at(int hour) => DateTime(day.year, day.month, day.day, hour);
        await app.db.setWeight(i.isEven ? 90.4 : 89.6, at(7));
        final id = await app.db.addMeal(at(12), status: MealStatus.toConfirm);
        await app.db.addItem(
          id,
          FoodDraft(
            name: 'Obed',
            amount: 100,
            per100: Nutrients(kcal: 2200, salt: i <= 4 ? 14 : 8),
            source: ValueSource.aiEstimate,
          ),
        );
        await app.db.confirmMeal(id);
      }
      await app.db.saveProfile((await app.db.profile()).copyWith(goalKcal: const Value(1900)));
    });
    await show(tester, StatsPage(app), width: 390);
    expect(find.textContaining('nedá odlíšiť od bežného kolísania'), findsOneWidget);
    expect(find.text('Príjem a výdaj · Soľ'), findsOneWidget);
    await shot(tester, 'preco-karta');
    await tester.tap(find.text('Prečo váha stojí'));
    await settle(tester);
    expect(tester.takeException(), isNull);
    expect(find.textContaining('zjedli ste o 300 kcal viac'), findsOneWidget);
    expect(find.textContaining('asi 14 g soli denne, predtým 8 g'), findsOneWidget);
    expect(find.text('Čo sa povedať nedá'), findsNothing);
    final why = (await tester.runAsync(() => app.db.weightWhy(today)))!;
    await tester.pumpWidget(const SizedBox());
    await show(tester, WeightWhyPage(why), width: 390);
    await shot(tester, 'preco');
  });

  testWidgets('prečo váha stojí: z pár vážení appka nič netvrdí', (tester) async {
    await tester.runAsync(() => diary(8));
    await show(tester, StatsPage(app));
    expect(find.textContaining('Za 4 týždne ich máte 8'), findsOneWidget);
    await tester.tap(find.text('Prečo váha stojí'));
    await settle(tester);
    expect(find.textContaining('Za 4 týždne ich máte 8'), findsOneWidget, reason: 'nie je čo otvoriť');
  });

  testWidgets('týždenný prehľad: porovnanie, staršie obdobia a cieľ, ktorý zmení až používateľ', (tester) async {
    await tester.runAsync(() async {
      await diary(42);
      await app.db.saveProfile(
        (await app.db.profile()).copyWith(
          sex: const Value(Sex.male),
          heightCm: const Value(180),
          birthYear: Value(today.year - 50),
          targetWeightKg: const Value(85),
          goalKcal: const Value(2700),
        ),
      );
    });
    Future<double?> goal() async => (await tester.runAsync(app.db.profile))!.goalKcal;
    final advice = (await tester.runAsync(() => app.db.goalAdvice(today)))!;
    final offered = grouped(advice.goalKcal!.round());
    await show(tester, StatsPage(app), width: 390);
    expect(find.text('Návrh nového cieľa: $offered kcal'), findsOneWidget);
    await tester.tap(find.text('Týždenný prehľad'));
    await settle(tester);
    expect(tester.takeException(), isNull);
    expect(find.textContaining('Uzavretých dní je 7 z 7, vážení 7'), findsOneWidget);
    expect(find.text('Priemerná váha'), findsOneWidget);
    expect(find.textContaining('v rámci bežného kolísania'), findsOneWidget);
    expect(find.textContaining('pomalšie, než zodpovedá miernemu'), findsOneWidget);
    expect(await goal(), 2700, reason: 'návrh sám nič nemení');

    await tester.tap(find.text('Nastaviť $offered kcal'));
    await settle(tester);
    expect(await goal(), advice.goalKcal);
    expect(find.textContaining('rozumné tempo'), findsOneWidget);
    expect(find.text('Nastaviť $offered kcal'), findsNothing);
    await tester.tap(find.text('Vrátiť'));
    await settle(tester);
    expect(await goal(), 2700);

    final from = ReviewSpan.week.startBefore(today);
    expect(find.textContaining('${dayMonth(from)} – '), findsOneWidget);
    await tester.tap(find.byTooltip('Predchádzajúce obdobie'));
    await settle(tester);
    expect(find.textContaining('${dayMonth(from)} – '), findsNothing);
    await tester.tap(find.text('4 týždne'));
    await settle(tester);
    expect(find.textContaining('Uzavretých dní je 28 z 28'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    await show(tester, ReviewPage(app), width: 390);
    await shot(tester, 'prehlad');
  });

  testWidgets('prázdny prehľad: bez údajov namiesto núl, veľké písmo sa zmestí', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await show(tester, ReviewPage(app));
    expect(find.text('bez údajov'), findsNWidgets(3));
    expect(find.text('Zadajte cieľovú váhu a ukážem, kedy ju dosiahnete.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('sacharidy, tuky a vláknina sú pri jedle, v dni aj v štatistikách', (tester) async {
    late String meal;
    await tester.runAsync(() async {
      for (final day in [1, 0]) {
        final t = today.subtract(Duration(days: day));
        meal = await app.db.addMeal(DateTime(t.year, t.month, t.day, 12), status: MealStatus.toConfirm);
        await app.db.addItem(
          meal,
          const FoodDraft(
            name: 'Obed',
            amount: 100,
            per100: Nutrients(kcal: 1980, protein: 100, carbs: 200, fat: 80, fiber: 30),
            source: ValueSource.table,
          ),
        );
        await app.db.confirmMeal(meal);
      }
    });
    await show(tester, StatsPage(app));
    for (final text in ['Bielkoviny\n100 g', 'Sacharidy\n200 g', 'Tuky\n80 g', 'Vláknina\n30 g', '40 %', '36 %']) {
      expect(find.text(text), findsOneWidget, reason: text);
    }
    await shot(tester, 'ziviny-stat');
    for (final (name, page) in [('jedlo', MealPage(app, meal)), ('den', TodayPage(app, onMovement: () {}))]) {
      await show(tester, page);
      for (final text in ['Sacharidy', '200 g', 'Tuky', '80 g', 'Vláknina', '30 g']) {
        expect(find.text(text), findsOneWidget, reason: '$name $text');
      }
      await shot(tester, 'ziviny-$name');
    }
  });

  testWidgets('úzky displej unesie rok aj veľké písmo', (tester) async {
    await tester.runAsync(() => diary(20));
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await show(tester, StatsPage(app));
    expect(find.textContaining('zatiaľ hrubý výsledok'), findsOneWidget);
    await tester.tap(find.text('Rok'));
    await settle(tester);
    expect(tester.takeException(), isNull);
  });

  testWidgets('po štyroch týždňoch nahradí odhad v profile meranie', (tester) async {
    await tester.runAsync(() => diary(30));
    await show(tester, ProfilePage(app));
    expect(find.textContaining('Z vašich údajov za 30 dní denne naozaj spálite'), findsOneWidget);
  });

  group('kedy príde cieľová váha', () {
    Future<void> profile(WidgetTester tester, {double? target, double? goal}) => tester.runAsync(() async {
      await app.db.setWeight(100, DateTime.now());
      await app.db.saveProfile(
        (await app.db.profile()).copyWith(
          sex: const Value(Sex.male),
          heightCm: const Value(180),
          birthYear: Value(DateTime.now().year - 50),
          targetWeightKg: Value(target),
          goalKcal: Value(goal),
        ),
      );
    });

    testWidgets('dátum pri dennom cieli a výber tempa, aj s veľkým písmom', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.5;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await profile(tester, target: 85, goal: 2400);
      await show(tester, ProfilePage(app));
      expect(find.textContaining('sa váha zastaví asi na 86,5 kg'), findsOneWidget);
      await tester.ensureVisible(find.text('Primerane'));
      await tester.tap(find.text('Primerane'));
      await settle(tester);
      expect((await tester.runAsync(app.db.profile))!.goalKcal, 2050);
      expect(
        find.textContaining(RegExp(r'Pri 2\u00A0050 kcal denne budete mať 85,0 kg asi vo? .* teda o \d+ mesiac')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('vyzerá dobre na bežnom displeji', (tester) async {
      await profile(tester, target: 85, goal: 2050);
      await show(tester, ProfilePage(app), width: 390);
      await shot(tester, 'ciel');
    });

    testWidgets('priveľa jedla, podváha a priberanie', (tester) async {
      await profile(tester, target: 85, goal: 2800);
      await show(tester, ProfilePage(app));
      expect(find.textContaining('je to viac, než spálite'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await profile(tester, target: 55, goal: 2050);
      await show(tester, ProfilePage(app));
      expect(find.textContaining('už podváha'), findsOneWidget);
      expect(find.text('Primerane'), findsNothing);

      await tester.pumpWidget(const SizedBox());
      await profile(tester, target: 105, goal: 3000);
      await show(tester, ProfilePage(app));
      expect(find.textContaining('budete mať 105,0 kg'), findsOneWidget);
      expect(find.text('Primerane'), findsNothing);
    });
  });
}
