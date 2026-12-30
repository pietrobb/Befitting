import 'dart:io';

import 'package:befitting/app_data.dart';
import 'package:befitting/design.dart';
import 'package:befitting/meal_page.dart';
import 'package:befitting/reminders_page.dart';
import 'package:befitting/today_page.dart';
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
  late Map<String, Object?> sent;
  late bool allowed;

  setUp(() {
    dir = Directory.systemTemp.createTempSync('befitting');
    app = AppData(
      dir,
      BefittingDb(NativeDatabase.memory()),
      Voice(File('assets/voices/komornik.json').readAsStringSync()),
      keys: NoKeys(),
    );
    sent = {};
    allowed = false;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('befitting/tracking'),
      (call) async {
        sent[call.method] = call.arguments;
        return call.method == 'status' ? {'notifications': allowed, 'tracksDir': '${dir.path}/tracks'} : null;
      },
    );
  });

  tearDown(() async {
    await app.db.close();
    dir.deleteSync(recursive: true);
  });

  test('widget dostane dnešný súčet, odmietnuté váženie sa už nepripomína', () async {
    await app.tellPhone();
    final day = dayKey(app.today);
    expect(sent['today'], {
      'day': day,
      'kcal': 0,
      'goal': null,
      'weighed': false,
      'closed': false,
      'unconfirmed': 0,
      'favorites': <Object>[],
      'waiting': 0,
      'backupAt': null,
    });
    expect(sent['reminders'], {'weigh': null, 'close': null, 'confirm': 1200});
    app.skipWeight(DateTime.now());
    await app.db.setClosed(day, closed: true);
    await app.tellPhone();
    expect(sent['today'], containsPair('weighed', true));
    expect(sent['today'], containsPair('closed', true));
  });

  test('widget dostane prvé tri obľúbené jedlá', () async {
    final meal = await app.db.addMeal(DateTime.now(), status: MealStatus.confirmed);
    for (final name in ['A', 'B', 'C', 'D']) {
      await app.db.saveFavorite((await app.db.mealById(meal))!, name, DateTime.now());
    }
    final all = await app.db.favoriteMeals();
    await app.db.favoriteFirst(all.last.favorite.id);
    await app.tellPhone();
    expect(((sent['today']! as Map)['favorites'] as List).map((f) => (f as Map)['name']), ['D', 'A', 'B']);
  });

  test('cieľ vo widgete začína bez pohybu a zvýši ho celý pohyb', () async {
    await app.db.setWeight(100, DateTime.now());
    await app.db.saveProfile(
      (await app.db.profile()).copyWith(
        sex: const Value(Sex.male),
        heightCm: const Value(180),
        birthYear: Value(DateTime.now().year - 50),
        goalKcal: const Value(2000),
      ),
    );
    await app.tellPhone();
    expect(sent['today'], containsPair('goal', 2000 - 329));
    await app.db
        .into(app.db.activities)
        .insert(
          ActivitiesCompanion.insert(
            at: 0,
            endAt: 1,
            utcOffsetMin: 0,
            day: dayKey(app.today),
            kind: ActivityKind.walk,
            energyKcal: const Value(700),
          ),
        );
    await app.tellPhone();
    expect(sent['today'], containsPair('goal', 2000 + 700 - 329));
  });

  testWidgets('nepotvrdené jedlá: pripomienka je zapnutá, dá sa vypnúť a pri uzavretí dňa nemá vlastný čas', (
    tester,
  ) async {
    Future<void> tap(String text) async {
      await tester.tap(find.text(text));
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
      await tester.pumpAndSettle();
    }

    await tester.runAsync(() async {
      await app.db.addMeal(DateTime.now(), status: MealStatus.toConfirm);
      await app.tellPhone();
    });
    expect(sent['today'], containsPair('unconfirmed', 1));
    await tester.pumpWidget(MaterialApp(theme: befittingTheme(), home: RemindersPage(app)));
    expect(find.text('20:00'), findsOneWidget);
    await tap('Uzavretie dňa');
    expect(find.text('20:00'), findsNothing);
    await tap('Uzavretie dňa');
    await tap('Nepotvrdené jedlá');
    expect(sent['reminders'], {'weigh': null, 'close': null, 'confirm': null});
    final again = AppData(dir, app.db, app.voice, keys: NoKeys());
    expect(again.confirmReminder, isNull, reason: 'vypnutie prežije reštart');
  });

  testWidgets('pripomienka sa zapne s časom a vypýta si povolenie', (tester) async {
    app.confirmReminder = null;
    await tester.pumpWidget(MaterialApp(theme: befittingTheme(), home: RemindersPage(app)));
    expect(find.text('Čas'), findsNothing);
    await tester.tap(find.text('Uzavretie dňa'));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
    await tester.pumpAndSettle();
    expect(find.text('21:00'), findsOneWidget);
    expect(sent['reminders'], {'weigh': null, 'close': 1260, 'confirm': null});
    expect(sent['fix'], 'notifications');
    sent.remove('fix');
    await tester.tap(find.text('Uzavretie dňa'));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
    await tester.pumpAndSettle();
    expect(sent['reminders'], {'weigh': null, 'close': null, 'confirm': null});
    expect(sent, isNot(contains('fix')), reason: 'pri vypnutí sa nemá čo pýtať');
  });

  const blocked = 'Telefón má upozornenia z appky vypnuté, pripomienky neprídu.';

  testWidgets('zapnutá pripomienka bez povolenia sa priznáva a ponúkne opravu', (tester) async {
    await tester.pumpWidget(MaterialApp(theme: befittingTheme(), home: RemindersPage(app)));
    await tester.pumpAndSettle();
    expect(find.text(blocked), findsOneWidget);
    await tester.tap(find.text('Opraviť'));
    expect(sent['fix'], 'notifications');
    allowed = true; // Návrat z nastavení telefónu.
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(find.text(blocked), findsNothing);
  });

  testWidgets('bez zapnutej pripomienky niet čo hlásiť', (tester) async {
    app.confirmReminder = null;
    await tester.pumpWidget(MaterialApp(theme: befittingTheme(), home: RemindersPage(app)));
    await tester.pumpAndSettle();
    expect(find.text(blocked), findsNothing);
  });

  testWidgets('povolenie sa pýta, až keď jedlo zostane nepotvrdené, a jedlo je v dni hneď', (tester) async {
    Future<void> settle() async {
      for (var i = 0; i < 5; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
        await tester.pumpAndSettle();
      }
    }

    await tester.pumpWidget(
      MaterialApp(
        theme: befittingTheme(),
        home: Scaffold(body: TodayPage(app, onMovement: () {})),
      ),
    );
    await settle();
    expect(sent, isNot(contains('askNotifications')));
    // Ako z Pridať jedlo: obrazovka Jedlo o novom jedle ešte nevie.
    final meal = await tester.runAsync(
      () => app.db.addMeal(DateTime.now(), text: 'chlieb', status: MealStatus.toConfirm),
    );
    final navigator = tester.state<NavigatorState>(find.byType(Navigator));
    navigator.push(MaterialPageRoute<void>(builder: (_) => MealPage(app, meal!)));
    await settle();
    expect(find.byType(MealPage), findsOneWidget);
    app.changed();
    await settle();
    expect(sent, isNot(contains('askNotifications')), reason: 'rozpísané jedlo sa neprerušuje');
    navigator.pop();
    await settle();
    expect(find.textContaining('treba potvrdiť'), findsOneWidget);
    expect(sent, contains('askNotifications'));
  });
}
