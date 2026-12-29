import 'dart:io';

import 'package:befitting/app_data.dart';
import 'package:befitting/design.dart';
import 'package:befitting/health.dart';
import 'package:befitting/health_page.dart';
import 'package:befitting/stats_page.dart';
import 'package:befitting/voice.dart';
import 'package:befitting_core/befitting_core.dart';
import 'package:befitting_core/database.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

class NoKeys extends KeyStore {
  @override
  Future<String?> read(LlmProvider p) async => null;
}

void main() {
  late Directory dir;
  late AppData app;
  late List<String> calls;
  late String state;
  late List<String> granted;
  late bool broken;
  late int phoneSteps;

  setUp(() {
    dir = Directory.systemTemp.createTempSync('befitting');
    app = AppData(
      dir,
      BefittingDb(NativeDatabase.memory()),
      Voice(File('assets/voices/komornik.json').readAsStringSync()),
      keys: NoKeys(),
    );
    calls = [];
    state = 'ready';
    granted = [];
    broken = false;
    phoneSteps = 4000;
    final today = dayKey(app.today);
    final weighed = DateTime(app.today.year, app.today.month, app.today.day, 7);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('befitting/tracking'),
      (call) async {
        calls.add(call.method);
        switch (call.method) {
          case 'status':
            return {
              'enabled': true,
              'activity': true,
              'stepCounter': true,
              'today': today,
              'stepDays': {today: phoneSteps},
              'tracksDir': '${dir.path}/tracks',
            };
          case 'healthState' || 'healthAsk':
            return {'state': state, 'granted': granted};
          case 'healthRead':
            if (broken) throw PlatformException(code: 'health');
            expect(call.arguments, {'from': dayKey(app.today.subtract(const Duration(days: 28))), 'to': today});
            return {
              'weights': [
                {'at': weighed.millisecondsSinceEpoch, 'offsetMin': weighed.timeZoneOffset.inMinutes, 'kg': 80.4},
              ],
              'days': [
                {'day': today, 'steps': 9000, 'sleepMin': 435, 'restingBpm': 58, 'minBpm': 49, 'maxBpm': 141},
              ],
            };
        }
        return null;
      },
    );
  });

  tearDown(() async {
    await app.db.close();
    dir.deleteSync(recursive: true);
  });

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 10; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
      await tester.pump(const Duration(milliseconds: 60));
    }
  }

  test('bez zapnutia sa Health Connect vôbec neosloví', () async {
    await app.syncHealth();
    expect(calls.where((c) => c.startsWith('health')), isEmpty);
    expect(await app.db.hasHealth(), isFalse);
  });

  test('kroky z hodiniek a telefónu sa nesčítajú ani po opakovanom načítaní', () async {
    app.healthOn = true;
    expect(await app.syncHealth(), isTrue);
    expect(await app.syncHealth(), isTrue);
    expect(app.movement.stepsOn(app.today), 9000);
    phoneSteps = 9500;
    await app.movement.refresh();
    expect(app.movement.stepsOn(app.today), 9500);
    expect(await app.db.measures(MeasureKind.weight), hasLength(1));
    expect(await app.weightDue(DateTime.now()), isFalse, reason: 'váha dnes už vážila');
  });

  test('výpadok nič nezmaže a nespadne', () async {
    app.healthOn = true;
    await app.syncHealth();
    broken = true;
    expect(await app.syncHealth(), isFalse);
    expect(app.movement.stepsOn(app.today), 9000);
  });

  testWidgets('zapne sa len so súhlasom, vypnutie vie prevzaté zmazať', (tester) async {
    tester.view.physicalSize = const Size(400, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(theme: befittingTheme(), home: HealthPage(app)));
    await settle(tester);
    expect(app.healthOn, isFalse);
    expect(calls, isNot(contains('healthAsk')), reason: 'otázka príde až po zapnutí');

    await tester.tap(find.byType(Switch));
    await settle(tester);
    expect(app.healthOn, isFalse, reason: 'nič nepovolil');
    expect(find.textContaining('Nič nie je povolené'), findsOneWidget);

    granted = ['steps', 'weight'];
    await tester.tap(find.byType(Switch));
    await settle(tester);
    expect(app.healthOn, isTrue);
    expect(find.byIcon(Icons.check_rounded), findsNWidgets(2));
    expect(find.text('Nie je povolené.'), findsNWidgets(2));
    expect(await tester.runAsync(app.db.hasHealth), isTrue);

    await tester.tap(find.byType(Switch));
    await settle(tester);
    await tester.tap(find.text('Zrušiť'));
    await settle(tester);
    expect(app.healthOn, isTrue);
    await tester.tap(find.byType(Switch));
    await settle(tester);
    await tester.tap(find.text('Zmazať prevzaté'));
    await settle(tester);
    expect(app.healthOn, isFalse);
    expect(await tester.runAsync(app.db.hasHealth), isFalse);
    expect(app.movement.stepsOn(app.today), 4000);
  });

  testWidgets('telefón bez Health Connect nemá čo zapnúť', (tester) async {
    state = 'missing';
    await tester.pumpWidget(MaterialApp(theme: befittingTheme(), home: HealthPage(app)));
    await settle(tester);
    expect(find.text('Tento telefón Health Connect nemá.'), findsOneWidget);
    expect(find.byType(Switch), findsNothing);
  });

  group('iPhone', () {
    setUp(() => Health.apple = true);
    tearDown(() => Health.apple = false);

    Future<void> show(WidgetTester tester) async {
      tester.view.physicalSize = const Size(400, 1600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp(theme: befittingTheme(), home: HealthPage(app)));
      await settle(tester);
    }

    testWidgets('netvrdí, čo je povolené, a poradí, kde to skontrolovať', (tester) async {
      await show(tester);
      expect(find.text('Zdravie'), findsOneWidget);
      expect(find.textContaining('Health Connect'), findsNothing);
      expect(calls, isNot(contains('healthAsk')));

      granted = ['steps', 'weight', 'heart', 'sleep'];
      await tester.tap(find.byType(Switch));
      await settle(tester);
      expect(app.healthOn, isTrue);
      expect(await tester.runAsync(app.db.hasHealth), isTrue);
      expect(find.byIcon(Icons.check_rounded), findsNothing);
      expect(find.textContaining('iPhone appkám neprezradí'), findsOneWidget);
      await tester.tap(find.text('Otvoriť Zdravie'));
      expect(calls.last, 'healthSettings');
    });

    testWidgets('po obnove zálohy na inom telefóne sa vie opýtať znova', (tester) async {
      app.healthOn = true;
      await show(tester);
      expect(find.text('Nie je povolené.'), findsNWidgets(4));
      granted = ['steps', 'weight', 'heart', 'sleep'];
      await tester.tap(find.text('Zmeniť povolenia'));
      await settle(tester);
      expect(calls, containsAllInOrder(['healthAsk', 'healthRead']));
      expect(find.text('Nie je povolené.'), findsNothing);
    });
  });

  testWidgets('spánok a tep sú v štatistikách, len keď sú', (tester) async {
    tester.view.physicalSize = const Size(390, 2600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    Future<void> show() async {
      await tester.pumpWidget(
        MaterialApp(
          key: UniqueKey(),
          theme: befittingTheme(),
          home: Scaffold(body: StatsPage(app)),
        ),
      );
      await settle(tester);
    }

    await show();
    expect(find.text('Pokojový tep'), findsNothing);
    app.healthOn = true;
    app.syncHealth();
    await settle(tester);
    await show();
    expect(find.text('Spánok, priemer za noc'), findsOneWidget);
    expect(find.textContaining('7 h 15 min', findRichText: true), findsOneWidget);
    expect(find.text('Pokojový tep'), findsOneWidget);
    expect(find.text('Najnižší 49, najvyšší 141'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
