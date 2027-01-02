import 'dart:convert';
import 'dart:io';

import 'package:befitting/add_meal_page.dart';
import 'package:befitting/ai_page.dart';
import 'package:befitting/app_data.dart';
import 'package:befitting/design.dart';
import 'package:befitting/draft.dart';
import 'package:befitting/food_picker.dart';
import 'package:befitting/food_values.dart';
import 'package:befitting/inbox.dart';
import 'package:befitting/manual_page.dart';
import 'package:befitting/meal_page.dart';
import 'package:befitting/meal_search_page.dart';
import 'package:befitting/outbox.dart';
import 'package:befitting/photos.dart';
import 'package:befitting/profile_page.dart';
import 'package:befitting/recipes_page.dart';
import 'package:befitting/today_page.dart';
import 'package:befitting/track_view.dart' show grouped;
import 'package:befitting/tracking.dart';
import 'package:befitting/trash_page.dart';
import 'package:befitting/voice.dart';
import 'package:befitting/weigh_page.dart';
import 'package:befitting_core/befitting_core.dart';
import 'package:befitting_core/database.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

class FakeKeys extends KeyStore {
  FakeKeys([this.key]);
  String? key;

  @override
  Future<String?> read(LlmProvider p) async => key;
  @override
  Future<void> write(LlmProvider p, String? key) async => this.key = key;

  String? facts;
  @override
  Future<String?> readFacts() async => facts;
  @override
  Future<void> writeFacts(String? account) async => facts = account;
}

class FakeLlm extends LlmClient {
  FakeLlm(this.answer);
  Object answer;

  @override
  Future<LlmReply> ask(
    LlmProvider provider,
    String key,
    String prompt, {
    String? system,
    String? model,
    List<Uint8List> jpegs = const [],
  }) async => switch (answer) {
    final LlmException e => throw e,
    final String Function(String) f => LlmReply(f(prompt), model: 'novy-model'),
    final a => LlmReply(a as String, model: 'novy-model', inputTokens: 900, cachedTokens: 600, outputTokens: 100),
  };

  @override
  Future<List<String>> models(LlmProvider provider, String key) async => provider == LlmProvider.local
      ? server.contains('192.168.1.10')
            ? ['gemma3:4b', 'qwen3:14b']
            : throw const LlmException(LlmFailure.offline)
      : key == 'dobry'
      ? ['novy-model']
      : throw const LlmException(LlmFailure.unauthorized);
}

/// Prihlásenie bez prehliadača a bez OpenAI.
class FakeChatGpt extends ChatGptAuth {
  Object? signInError, refreshError;
  final known = <ChatGptAccount?>[];
  int refreshes = 0, signOuts = 0;
  Duration life = const Duration(hours: 1);

  ChatGptAccount account(String access) => ChatGptAccount(
    clientId: 'oaiapp_1',
    subject: 'user-1',
    email: 'niekto.s.dlhou.adresou@example.com',
    access: access,
    refresh: 'obnova',
    expires: DateTime.now().add(life),
  );

  @override
  Future<ChatGptAccount> signIn({
    required String hostId,
    required Future<void> Function(Uri url) openBrowser,
    ChatGptAccount? known,
    String donePage = '',
    Duration timeout = Duration.zero,
  }) async {
    this.known.add(known);
    if (signInError case final e?) throw e;
    return account('dobry');
  }

  @override
  Future<ChatGptAccount> refresh(ChatGptAccount a) async {
    refreshes++;
    await Future<void>.delayed(const Duration(milliseconds: 5));
    if (refreshError case final e?) throw e;
    life = const Duration(hours: 1);
    return account('dobry');
  }

  @override
  Future<bool> signOut(ChatGptAccount a) async => ++signOuts > 0;
}

class FakeFacts extends FoodFacts {
  Object? answer;
  final asked = <String>[];

  @override
  Future<Product?> product(String code) async {
    asked.add(code);
    return switch (answer) {
      final LookupException e => throw e,
      final a => a as Product?,
    };
  }

  /// Čo prišlo do databázy. Po [failAfter] zápisoch vypadne sieť.
  final written = <String>[];
  int? failAfter;

  void _write(String what) {
    if (written.length == failAfter) throw const LookupException(LookupFailure.offline);
    written.add(what);
  }

  @override
  Future<void> signIn(FactsAccount a) async {
    if (a.password != 'dobre') throw const LookupException(LookupFailure.unauthorized);
  }

  @override
  Future<void> saveProduct(
    FactsAccount a,
    String code,
    ProductLabel label, {
    required Product? known,
    required String install,
  }) async => _write('$code ${label.name} ${label.values[LabelValue.salt]}');

  @override
  Future<void> savePhoto(FactsAccount a, String code, LabelPhoto kind, String language, Uint8List jpeg) async =>
      _write('$code ${kind.name}_$language');
}

final eggs = jsonEncode({
  'eaten_at': null,
  'items': [
    {
      'name': 'vajcia',
      'amount': 110,
      'unit': 'g',
      'amount_source': 'estimate',
      'amount_min': 90,
      'amount_max': 130,
      'list_name': 'Vajce',
    },
  ],
  'question': null,
});

void main() {
  final pack = File('assets/voices/komornik.json').readAsStringSync();
  late Directory dir;
  late FakeKeys keys;
  late FakeLlm llm;
  late FakeFacts facts;
  late FakeChatGpt chatGpt;
  String? scanned;
  late AppData app;

  AppData open() => AppData(
    dir,
    BefittingDb(NativeDatabase.memory()),
    Voice(pack),
    keys: keys,
    llm: llm,
    facts: facts,
    chatGpt: chatGpt,
  );

  // Skutočné písma: s náhradným písmom testov by šírka textov nič nedokazovala.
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

  setUp(() async {
    dir = Directory.systemTemp.createTempSync('befitting');
    keys = FakeKeys('dobry');
    llm = FakeLlm(eggs);
    facts = FakeFacts();
    chatGpt = FakeChatGpt();
    scanned = null;
    app = open();
    await app.loadKey();
    app.aiConsent = true;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('befitting/tracking'),
      (call) async => call.method == 'status'
          ? {
              'enabled': true,
              'serviceRunning': true,
              for (final k in ['location', 'background', 'activity', 'notifications', 'battery', 'gpsOn']) k: true,
              'stepCounter': true,
              'barometer': true,
              'tracksDir': '${dir.path}/tracks',
            }
          : call.method == 'scan'
          ? scanned
          : null,
    );
  });

  tearDown(() async {
    await app.db.close();
    dir.deleteSync(recursive: true);
  });

  /// Databáza beží mimo falošného času testu, preto sa na ňu čaká naozaj.
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 12; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
      await tester.pump(const Duration(milliseconds: 60));
    }
  }

  Future<void> show(WidgetTester tester, Widget Function() page, {Size size = const Size(320, 640)}) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        key: UniqueKey(),
        theme: befittingTheme(),
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => page())),
              child: const Text('otvoriť'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('otvoriť'));
    await settle(tester);
  }

  group('denná otázka na váhu', () {
    final morning = DateTime(2026, 5, 1, 7);

    test('príde raz denne, kým sa váha nezapíše alebo neodmietne', () async {
      expect(await app.weightDue(morning), isTrue);
      app.skipWeight(morning);
      expect(await app.weightDue(morning.add(const Duration(hours: 9))), isFalse);
      final next = morning.add(const Duration(days: 1));
      expect(await app.weightDue(next), isTrue);
      await app.db.setWeight(98.4, next);
      expect(await app.weightDue(next), isFalse);
      expect(await app.weightDue(next.add(const Duration(days: 1))), isTrue);
    });

    test('vypnutie prežije reštart', () async {
      app.askWeight = false;
      final again = open();
      expect(await again.weightDue(morning), isFalse);
      await again.db.close();
    });

    testWidgets('„Dnes nie“ aj „Už sa nepýtať“ sa zmestia a fungujú', (tester) async {
      await show(tester, () => WeighPage(app, daily: true));
      expect(tester.takeException(), isNull);
      await tester.ensureVisible(find.text('Dnes nie'));
      await tester.tap(find.text('Dnes nie'));
      await settle(tester);
      expect(await tester.runAsync(() => app.weightDue(DateTime.now())), isFalse);
      expect(app.askWeight, isTrue);

      await tester.tap(find.text('otvoriť'));
      await settle(tester);
      await tester.ensureVisible(find.text('Už sa nepýtať'));
      await tester.tap(find.text('Už sa nepýtať'));
      await settle(tester);
      expect(app.askWeight, isFalse);
    });

    testWidgets('váha sa dá doladiť po desatinách a zapísať', (tester) async {
      await tester.runAsync(() => app.db.setWeight(98.4, DateTime.now().subtract(const Duration(days: 1))));
      await show(tester, () => WeighPage(app, daily: true), size: const Size(390, 844));
      await tester.tap(find.byTooltip('Ubrať 0,1 kg'));
      await tester.tap(find.byTooltip('Ubrať 0,1 kg'));
      await tester.pump();
      await tester.tap(find.text('Zapísať'));
      await settle(tester);
      final all = await tester.runAsync(() => app.db.measures(MeasureKind.weight));
      expect(all!.map((m) => m.value), [98.2, 98.4]);
    });
  });

  test('z fotky zmizne poloha, otočí sa a zmenší', () {
    final photo = img.Image(width: 2400, height: 1200);
    photo.exif.gpsIfd['GPSLatitude'] = img.IfdValueRational(48, 1);
    photo.exif.imageIfd['Orientation'] = 6;
    final raw = img.encodeJpg(photo);
    expect(img.decodeJpg(raw)!.exif.gpsIfd.isEmpty, isFalse);
    final clean = img.decodeJpg(cleanPhoto(raw))!;
    expect((clean.width, clean.height), (800, 1600));
    expect(clean.exif.isEmpty, isTrue);
  });

  test('hľadanie potravín nepotrebuje diakritiku', () {
    expect(searchFoods('slnecnicove', const []).map((f) => f.name), ['Slnečnicové semiačka']);
    expect(searchFoods('olej oliv', const []).map((f) => f.name), ['Olivový olej']);
    expect(searchFoods('', const []), hasLength(foodTable.length));
  });

  test('kľúč sa uloží až po overení a do nastavení sa nedostane', () async {
    await app.forgetKey();
    await expectLater(app.saveKey('zly'), throwsA(isA<LlmException>()));
    expect((app.hasAi, keys.key), (false, null));
    await app.saveKey('dobry');
    final meal = await app.db.addMeal(DateTime.now(), text: 'vajcia');
    expect(await app.analyze(meal), isNull);
    expect((app.usage.calls, app.usage.input, app.usage.cached, app.model), (1, 900, 600, 'novy-model'));
    final settings = File('${dir.path}/settings.json').readAsStringSync();
    expect(settings, isNot(contains('dobry')));
  });

  group('predplatné ChatGPT', () {
    setUp(() async {
      keys.key = null;
      await app.setProvider(LlmProvider.chatgpt);
      app.aiConsent = true;
    });

    test('token sa pred vypršaním obnoví raz aj pri dvoch jedlách naraz a do nastavení sa nedostane', () async {
      chatGpt.life = const Duration(minutes: 1);
      expect(app.hasAi, isFalse);
      await app.signInChatGpt((_) async {}, donePage: '');
      expect((app.hasAi, app.model, chatGpt.refreshes), (true, 'novy-model', 1));

      chatGpt.life = const Duration(minutes: 1);
      keys.key = jsonEncode({'host': 'h', 'account': chatGpt.account('stary').toJson()});
      await app.loadKey();
      final meals = [
        for (final t in ['vajcia', 'káva']) await app.db.addMeal(DateTime.now(), text: t),
      ];
      expect(await Future.wait(meals.map(app.analyze)), [null, null]);
      expect(chatGpt.refreshes, 2);
      expect(File('${dir.path}/settings.json').readAsStringSync(), isNot(contains('obnova')));

      final again = open();
      await again.loadKey();
      expect((again.hasAi, again.chatGptAccount?.clientId), (true, 'oaiapp_1'));
      await again.db.close();
    });

    test('po skončení prihlásenia jedlo čaká a ďalšie prihlásenie použije tú istú registráciu', () async {
      chatGpt.life = Duration.zero;
      keys.key = jsonEncode({'host': 'h', 'account': chatGpt.account('stary').toJson()});
      await app.loadKey();
      chatGpt.refreshError = const LlmException(LlmFailure.offline);
      final meal = await app.db.addMeal(DateTime.now(), text: 'vajcia');
      expect((await app.analyze(meal))?.failure, LlmFailure.offline);
      expect(app.hasAi, isTrue, reason: 'výpadok siete neodhlasuje');
      chatGpt.refreshError = const LlmException(LlmFailure.unauthorized);
      expect((await app.analyze(meal))?.failure, LlmFailure.unauthorized);
      expect(app.hasAi, isFalse);
      expect(await app.db.waitingMeals(), [meal]);
      await app.signInChatGpt((_) async {}, donePage: '');
      expect(chatGpt.known.single?.clientId, 'oaiapp_1');
    });

    testWidgets('prihlásenie, chyba aj odhlásenie sa zmestia na malý telefón', (tester) async {
      tester.view.physicalSize = const Size(320, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp(theme: befittingTheme(), home: AiPage(app)));
      Future<void> press(String text) async {
        await tester.tap(find.text(text));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }

      chatGpt.signInError = const SignInException(SignInFailure.planNotAllowed);
      await press('Pokračovať cez ChatGPT');
      expect(find.textContaining('bez povolenia používať predplatné'), findsOneWidget);
      chatGpt.signInError = null;
      await press('Pokračovať cez ChatGPT');
      await press('Rozumiem');
      expect(find.textContaining('niekto.s.dlhou.adresou@example.com'), findsOneWidget);
      expect(app.hasAi, isTrue);

      await press('Odhlásiť');
      expect((app.hasAi, chatGpt.signOuts), (false, 1));
      await press('Použiť iný účet než niekto.s.dlhou.adresou@example.com');
      await press('Pokračovať cez ChatGPT');
      expect(chatGpt.known.last, isNull);
    });
  });

  testWidgets('vlastný server stačí zadať adresou, zlá sa neuloží a prežije reštart', (tester) async {
    keys.key = null;
    await tester.runAsync(() => app.setProvider(LlmProvider.local));
    expect(app.hasAi, isFalse);
    tester.view.physicalSize = const Size(320, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(theme: befittingTheme(), home: AiPage(app)));

    Future<void> save(String address) async {
      await tester.enterText(find.byType(TextField).first, address);
      await tester.pump();
      await tester.tap(find.text('Overiť a uložiť'));
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await tester.pump();
      expect(tester.takeException(), isNull);
    }

    await save('http://example.com');
    expect(find.textContaining('domácej sieti'), findsOneWidget);
    await save('192.168.1.99:11434');
    expect(find.textContaining('Server neodpovedá'), findsOneWidget);
    expect((app.hasAi, llm.server), (false, ''));

    await save('192.168.1.10:11434');
    expect(find.text('http://192.168.1.10:11434/v1'), findsOneWidget);
    expect((app.hasAi, app.model, keys.key), (true, 'gemma3:4b', null));

    llm.server = '';
    final again = open();
    await tester.runAsync(again.loadKey);
    expect((again.provider, again.hasAi, llm.server), (LlmProvider.local, true, 'http://192.168.1.10:11434/v1'));
    await tester.runAsync(again.db.close);

    await tester.tap(find.text('Odstrániť'));
    await tester.pump();
    expect(app.hasAi, isFalse);
    expect(find.text('Adresa servera'), findsOneWidget);
  });

  test('jedlá zapísané bez internetu sa po pripojení spracujú samy (T12)', () async {
    llm.answer = const LlmException(LlmFailure.offline);
    for (final text in ['chlieb', 'káva', 'jablko']) {
      await app.analyze(await app.db.addMeal(DateTime.now(), text: text));
    }
    await app.processWaiting();
    expect(await app.db.waitingMeals(), hasLength(3));
    llm.answer = eggs;
    await app.processWaiting();
    expect(await app.db.waitingMeals(), isEmpty);
    expect(app.failures, isEmpty);
  });

  test('telefón má čakajúce jedlá poslať sám, len kým AI kľúč neodmietla', () async {
    final meal = await app.db.addMeal(DateTime.now(), text: 'vajcia');
    expect(await app.mealsForAi(), 1);
    llm.answer = const LlmException(LlmFailure.offline);
    await app.analyze(meal);
    expect(await app.mealsForAi(), 1);
    llm.answer = const LlmException(LlmFailure.unauthorized);
    await app.analyze(meal);
    expect(await app.mealsForAi(), 0);
    app.setModel('iny');
    expect(await app.mealsForAi(), 1, reason: 'po zmene sa skúsi znova');
    await app.forgetKey();
    expect(await app.mealsForAi(), 0);
  });

  test('kto sa pridá k spracúvanému jedlu, počká na jeho výsledok a AI sa volá raz', () async {
    var calls = 0;
    llm.answer = (String _) {
      calls++;
      return eggs;
    };
    final meal = await app.db.addMeal(DateTime.now(), text: 'vajcia');
    await Future.wait([app.analyze(meal), app.processWaiting()]);
    expect(calls, 1);
    expect(app.busy, isEmpty);
    expect((await app.db.mealById(meal))!.meal.status, MealStatus.toConfirm);
  });

  test('jedlo, ktoré AI nevie spracovať, sa samo znova neposiela ani po reštarte', () async {
    var calls = 0;
    llm.answer = (String _) {
      calls++;
      return 'neviem';
    };
    final now = DateTime.now();
    final meals = [
      for (final text in ['a', 'b', 'c']) await app.db.addMeal(now, text: text),
    ];
    for (var i = 0; i < 5; i++) {
      await app.processWaiting();
    }
    expect(calls, 6, reason: 'každé jedlo raz a raz s vysvetlením chyby');
    app.failures.clear(); // Po reštarte appky je pamäť prázdna.
    await app.processWaiting();
    expect(calls, 6);

    llm.answer = eggs;
    expect(await app.analyze(meals.first), isNull, reason: 'ťuknutím sa skúsi znova');
    expect((await app.db.mealById(meals.first))!.meal.status, MealStatus.toConfirm);
  });

  test('bez súhlasu sa AI nepošle nič, ani čakajúce jedlo, a súhlas platí len pre jedného príjemcu', () async {
    var calls = 0;
    llm.answer = (String _) {
      calls++;
      return eggs;
    };
    app.aiConsent = false;
    final meal = await app.db.addMeal(DateTime.now(), text: 'vajcia');
    await app.processWaiting();
    expect((await app.mealsForAi(), calls), (0, 0));
    await expectLater(app.analyze(meal), throwsStateError);
    await expectLater(app.readLabel([Uint8List(1)]), throwsStateError);
    expect(calls, 0);
    expect(await app.db.waitingMeals(), [meal]);

    app.aiConsent = true;
    final again = open();
    expect(again.aiConsent, isTrue, reason: 'prežije reštart');
    await again.db.close();
    await app.setProvider(LlmProvider.openai);
    expect(app.aiConsent, isFalse, reason: 'iný príjemca, nový súhlas');
    await app.setProvider(LlmProvider.gemini);
    await app.processWaiting();
    expect(calls, 1);
    expect(await app.db.waitingMeals(), isEmpty);
  });

  testWidgets('pred prvým odoslaním sa appka spýta, „Teraz nie“ nechá jedlo rozpísané', (tester) async {
    var calls = 0;
    llm.answer = (String _) {
      calls++;
      return eggs;
    };
    app.aiConsent = false;
    await show(tester, () => AddMealPage(app));
    await tester.enterText(find.byType(TextField), 'dve vajcia');
    await tester.pump();
    await tester.tap(find.text('Rozpoznať'));
    await settle(tester);
    expect(find.text('Jedlo rozpozná Google Gemini.'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Teraz nie'));
    await settle(tester);
    expect((calls, app.aiConsent), (0, false));
    expect(find.text('dve vajcia'), findsOneWidget);
    expect(await tester.runAsync(app.db.waitingMeals), isEmpty);

    await tester.tap(find.text('Rozpoznať'));
    await settle(tester);
    await tester.tap(find.text('Súhlasím'));
    await settle(tester);
    await settle(tester);
    expect((calls, app.aiConsent), (1, true));
    expect(find.text('Sedí to takto?'), findsOneWidget);
  });

  testWidgets('pri jedle, ktoré AI nezvládla, je to napísané', (tester) async {
    llm.answer = 'neviem';
    await tester.runAsync(() async => app.analyze(await app.db.addMeal(DateTime.now(), text: 'vajcia')));
    await show(tester, () => Scaffold(body: TodayPage(app, onMovement: () {})));
    expect(find.textContaining('AI to nezvládla'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('jedlo s chýbajúcou fotkou nezastaví ostatné', () async {
    final now = DateTime.now();
    final broken = await app.db.addMeal(
      now.subtract(const Duration(hours: 1)),
      photoPaths: [('photos/nie-je.jpg', PhotoKind.plate)],
    );
    final good = await app.db.addMeal(now, text: 'vajcia');
    await app.processWaiting();
    expect((await app.db.mealById(good))!.meal.status, MealStatus.toConfirm);
    expect((await app.db.mealById(broken))!.meal.status, MealStatus.waiting);
    expect(app.failures.keys, [broken]);
  });

  testWidgets('od textu po denník: otázka na tuk, oprava množstva, potvrdenie', (tester) async {
    await show(tester, () => AddMealPage(app));
    expect(tester.takeException(), isNull);
    await tester.enterText(find.byType(TextField), 'praženica z dvoch vajec');
    await tester.pump();
    await tester.tap(find.text('Rozpoznať'));
    await settle(tester);
    await settle(tester);

    expect(find.text('Sedí to takto?'), findsOneWidget);
    expect(find.text('z tabuľky'), findsOneWidget);
    expect(find.text('množstvo je odhad'), findsOneWidget);
    expect(tester.takeException(), isNull);
    expect(await tester.runAsync(() => app.db.confirmedMeals()), 0);

    await tester.ensureVisible(find.text('Lyžica, 10 g'));
    await tester.tap(find.text('Lyžica, 10 g'));
    await settle(tester);
    expect(find.text('Olej na prípravu'), findsOneWidget);
    expect(find.text('Lyžica, 10 g'), findsNothing);

    await tester.drag(find.byType(ListView), const Offset(0, 400));
    await tester.pump();
    await tester.tap(find.text('≈ 110 g'));
    await settle(tester);
    await tester.enterText(find.byType(TextField), '100');
    await tester.pump();
    await tester.tap(find.text('Uložiť'));
    await settle(tester);
    expect(find.text('100 g'), findsOneWidget);

    await tester.tap(find.text('Potvrdiť jedlo'));
    await settle(tester);
    final meal = (await tester.runAsync(() => app.db.eatenBefore()))!.meals.single;
    expect(meal.total.kcal, closeTo(143 + 88.4, 0.01));
  });

  testWidgets('„včera na obed“ pri prezeraní včerajška zostane včera, aj bez internetu', (tester) async {
    // Model, ktorý sa drží pokynu: včera je deň pred „Local time now“.
    String obedient(String prompt) {
      final now = DateTime.parse(RegExp(r'Local time now: (\S+)\.').firstMatch(prompt)![1]!);
      final eaten = DateTime(now.year, now.month, now.day - 1, 12, 30).toIso8601String();
      return jsonEncode({...jsonDecode(eggs) as Map, 'eaten_at': eaten, 'part': 'lunch'});
    }

    final yesterday = app.today.subtract(const Duration(days: 1));
    app.showDay(yesterday);
    for (final offline in [false, true]) {
      llm.answer = offline ? const LlmException(LlmFailure.offline) : obedient;
      await show(tester, () => AddMealPage(app));
      expect(find.text('Čo ste jedli včera?'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'včera na obed vajcia');
      await tester.pump();
      await tester.tap(find.text('Rozpoznať'));
      await settle(tester);
      await settle(tester);
    }
    expect(await tester.runAsync(app.db.waitingMeals), hasLength(1));
    llm.answer = obedient;
    await tester.runAsync(app.processWaiting);

    final meals = (await tester.runAsync(() => app.db.select(app.db.meals).get()))!;
    final at = DateTime(yesterday.year, yesterday.month, yesterday.day, 12, 30).millisecondsSinceEpoch;
    expect(meals.map((m) => (m.day, m.at, m.part)), List.filled(2, (dayKey(yesterday), at, DayPart.lunch)));
    expect(meals.map((m) => m.status), everyElement(MealStatus.toConfirm));
  });

  testWidgets('výrobok bez názvu na fotke sa dá pomenovať a zapamätá sa', (tester) async {
    llm.answer = jsonEncode({
      'items': [
        {
          'name': null,
          'amount': 100,
          'unit': 'g',
          'amount_source': 'user',
          'value_source': 'packaging',
          'per_100': {'kcal': 193, 'protein': 11, 'carbs': 33, 'fat': 0.5},
        },
      ],
    });
    final id = await tester.runAsync(() async {
      File('${dir.path}/a.jpg').writeAsBytesSync([1, 2, 3]);
      final id = await app.db.addMeal(DateTime.now(), text: '100 g', photoPaths: [('a.jpg', PhotoKind.plate)]);
      expect(await app.analyze(id), isNull);
      return id;
    });
    await show(tester, () => MealPage(app, id!));
    expect(find.text(unnamedFood), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.ensureVisible(find.text('Pomenovať'));
    await tester.tap(find.text('Pomenovať'));
    await settle(tester);
    await tester.enterText(find.byType(TextField), 'Celozrnný chlieb');
    await tester.tap(find.text('Uložiť'));
    await settle(tester);
    expect(find.text('Celozrnný chlieb'), findsOneWidget);
    expect(find.text('Pomenovať'), findsNothing);
    await tester.tap(find.text('Potvrdiť jedlo'));
    await settle(tester);
    final own = await tester.runAsync(() => app.db.ownFoods());
    expect(own!.map((f) => (f.name, f.kcal)), [('Celozrnný chlieb', 193)]);
  });

  testWidgets('pri odchode bez položiek sa zahodí len jedlo bez fotky', (tester) async {
    for (final photos in [
      const <(String, PhotoKind)>[],
      const [('a.jpg', PhotoKind.plate)],
    ]) {
      final id = await tester.runAsync(
        () => app.db.addMeal(DateTime.now(), status: MealStatus.toConfirm, photoPaths: photos),
      );
      await show(tester, () => MealPage(app, id!));
      await tester.tap(find.byTooltip('Späť'));
      await settle(tester);
      expect(await tester.runAsync(() => app.db.mealById(id!)), photos.isEmpty ? isNull : isNotNull);
    }
  });

  testWidgets('bez kľúča AI sa jedlo dá zapísať ručne z tabuľky', (tester) async {
    await app.forgetKey();
    await show(tester, () => AddMealPage(app));
    expect(find.text('Nastaviť AI'), findsOneWidget);
    await tester.tap(find.text('Ručne'));
    await settle(tester);
    await tester.enterText(find.byType(TextField), 'banan');
    await tester.pump();
    await tester.tap(find.text('Banán'));
    await settle(tester);
    await tester.enterText(find.byType(TextField).last, '120');
    await tester.pump();
    await tester.tap(find.text('Uložiť'));
    await settle(tester);
    expect(find.text('120 g'), findsOneWidget);
    await tester.tap(find.text('Potvrdiť jedlo'));
    await settle(tester);
    expect(await tester.runAsync(() => app.db.confirmedMeals()), 1);
  });

  group('obľúbené jedlá', () {
    Future<String> eat(String names, double amount, {bool guess = false}) async {
      final id = await app.db.addMeal(DateTime.now(), status: MealStatus.toConfirm);
      for (final name in names.split(', ')) {
        await app.db.addItem(
          id,
          FoodDraft(
            name: name,
            amount: amount,
            per100: const Nutrients(kcal: 100),
            source: ValueSource.table,
            min: guess ? amount / 2 : null,
            max: guess ? amount * 2 : null,
          ),
        );
      }
      await app.db.confirmMeal(id);
      return id;
    }

    Future<List<MealEntry>> meals() => app.db.mealsOn(dayKey(app.today));

    testWidgets('hviezdička pri zopakovaní, zápis jedným ťuknutím a vrátenie', (tester) async {
      await tester.runAsync(() => eat('Vločky, Mlieko', 50));
      await show(tester, () => AddMealPage(app), size: const Size(320, 1200));
      expect(find.text('Zopakovať'), findsOneWidget);
      await tester.tap(find.byTooltip('Pridať medzi obľúbené'));
      await settle(tester);
      await tester.enterText(find.byType(TextField).last, 'Moje raňajky');
      await tester.tap(find.text('Uložiť'));
      await settle(tester);
      expect(find.text('Obľúbené'), findsOneWidget);
      expect(find.text('Zopakovať'), findsNothing, reason: 'to isté jedlo sa neponúka dvakrát');
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('Moje raňajky'));
      await tester.tap(find.text('Moje raňajky'), warnIfMissed: false);
      await settle(tester);
      expect(find.byType(AddMealPage), findsNothing);
      expect(find.text('Zapísané: Moje raňajky, 100 kcal'), findsOneWidget);
      final eaten = (await tester.runAsync(meals))!;
      expect(eaten.map((e) => e.meal.status), [MealStatus.confirmed, MealStatus.confirmed]);

      await tester.tap(find.text('Zrušiť zápis'));
      await settle(tester);
      expect(await tester.runAsync(meals), hasLength(1));
    });

    testWidgets('s odhadom sa otvorí na potvrdenie, dá sa premenovať a odobrať', (tester) async {
      await tester.runAsync(() async {
        final e = await app.db.mealById(await eat('Ryža', 200, guess: true));
        await app.db.saveFavorite(e!, 'Ryža', DateTime.now());
      });
      Future<void> choose(String what) async {
        await tester.tap(find.byIcon(Icons.adaptive.more));
        await settle(tester);
        await tester.tap(find.text(what));
        await settle(tester);
      }

      await show(tester, () => AddMealPage(app), size: const Size(320, 1200));
      await choose('Premenovať');
      await tester.enterText(find.byType(TextField).last, 'Miska ryže');
      await tester.tap(find.text('Uložiť'));
      await settle(tester);
      await tester.tap(find.text('Miska ryže'));
      await settle(tester);
      expect(find.text('Sedí to takto?'), findsOneWidget);
      await tester.tap(find.byTooltip('Späť'));
      await settle(tester);

      await tester.tap(find.text('otvoriť'));
      await settle(tester);
      await choose('Odobrať z obľúbených');
      expect(find.text('Miska ryže'), findsNothing);
      await tester.tap(find.text('Vrátiť'));
      await settle(tester);
      expect(find.text('Miska ryže'), findsOneWidget);
    });

    testWidgets('hviezdička v zapísanom jedle ukazuje, či je obľúbené', (tester) async {
      final id = (await tester.runAsync(() => eat('Vločky', 50)))!;
      await show(tester, () => MealPage(app, id));
      await tester.tap(find.byTooltip('Pridať medzi obľúbené'));
      await settle(tester);
      await tester.tap(find.text('Uložiť'));
      await settle(tester);
      expect(tester.takeException(), isNull);
      await tester.tap(find.byTooltip('Odobrať z obľúbených'));
      await settle(tester);
      expect(find.byTooltip('Pridať medzi obľúbené'), findsOneWidget);
      expect(await tester.runAsync(app.db.favoriteMeals), isEmpty);
    });

    testWidgets('bežná porcia sa ponúkne pri výbere aj pri úprave množstva', (tester) async {
      await tester.runAsync(() async {
        for (final grams in [120.0, 130.0, 125.0]) {
          await eat('Banán', grams);
        }
      });
      await show(tester, () => AddMealPage(app), size: const Size(320, 1200));
      await tester.tap(find.text('Ručne'));
      await settle(tester);
      await tester.enterText(find.byType(TextField), 'banan');
      await tester.pump();
      await tester.tap(find.text('Banán').last);
      await settle(tester);
      await tester.tap(find.text('Vaša bežná porcia, 125 g'));
      await settle(tester);
      await tester.tap(find.text('125 g'));
      await settle(tester);
      expect(find.textContaining('Vaša bežná porcia'), findsNothing, reason: 'už je zadaná');
      await tester.enterText(find.byType(TextField), '300');
      await tester.pump();
      await tester.tap(find.text('Uložiť'));
      await settle(tester);
      await tester.tap(find.text('300 g'));
      await settle(tester);
      await tester.tap(find.text('Vaša bežná porcia, 125 g'));
      await settle(tester);
      expect(find.text('125 g'), findsOneWidget);
    });
  });

  testWidgets('iný pohyb odhadne AI z opisu, kalórie počíta appka podľa váhy', (tester) async {
    Directory('${dir.path}/tracks').createSync();
    await tester.runAsync(() => app.db.setWeight(80, DateTime.now()));
    final asked = <String>[];
    llm.answer = (String prompt) {
      asked.add(prompt);
      return '{"items": [{"name": "odhadzovanie snehu", "minutes": 30, "met": 6}]}';
    };
    app.showDay(app.today.subtract(const Duration(days: 1)));
    await tester.runAsync(app.movement.refresh);
    await show(tester, () => ManualPage(app), size: const Size(320, 1000));
    expect(find.text('Odhadnúť s AI'), findsNothing);
    await tester.tap(find.text('Iný pohyb'));
    await settle(tester);
    // Android mení klávesnicu až s novým spojením, samotná zmena nastavenia mu nestačí.
    final opened = tester.testTextInput.log.lastWhere((c) => c.method == 'TextInput.setClient');
    final keyboard = ((opened.arguments as List)[1] as Map)['inputType'] as Map;
    expect(keyboard['name'], 'TextInputType.multiline', reason: 'opis nesmie zdediť číselnú klávesnicu po trvaní');
    await tester.enterText(find.widgetWithText(TextField, 'Čo ste robili?'), 'pol hodinu som odhadzoval sneh');
    await tester.pump();
    await tester.tap(find.text('Odhadnúť s AI'));
    await settle(tester);
    expect(asked.single, allOf(contains('sneh'), isNot(contains('80'))), reason: 'váha sa neposiela');
    expect(find.textContaining('odhadzovanie snehu: asi 200 kcal'), findsOneWidget);
    expect(find.text('Dĺžka, ak ju poznáte'), findsNothing);
    expect(tester.takeException(), isNull);

    await tester.enterText(find.widgetWithText(TextField, 'Trvanie'), '60');
    await tester.pump();
    expect(find.textContaining('asi 400 kcal'), findsOneWidget, reason: 'opravené trvanie zmení kalórie');
    await tester.ensureVisible(find.text('Uložiť pohyb'));
    await tester.tap(find.text('Uložiť pohyb'));
    await settle(tester);
    await settle(tester);
    final t = app.movement.tracks.single;
    expect((t.sport, t.described?.name, t.duration.inMinutes), (Sport.other, 'odhadzovanie snehu', 60));
    expect(app.movement.energyOn(t.day), closeTo(400, 0.1));
  });

  testWidgets('opis bez pohybu a výpadok AI nič nezapíšu', (tester) async {
    llm.answer = '{"items": []}';
    await show(tester, () => ManualPage(app), size: const Size(320, 1000));
    await tester.tap(find.text('Iný pohyb'));
    await settle(tester);
    await tester.enterText(find.widgetWithText(TextField, 'Čo ste robili?'), 'bol som v kine');
    await tester.pump();
    await tester.tap(find.text('Odhadnúť s AI'));
    await settle(tester);
    expect(find.textContaining('V opise nie je žiadny pohyb'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await settle(tester);
    llm.answer = const LlmException(LlmFailure.offline);
    await tester.tap(find.text('Odhadnúť s AI'));
    await settle(tester);
    expect(find.textContaining('Odhad sa nepodaril'), findsOneWidget);
    expect(find.textContaining('Jedlo je uložené'), findsNothing);
    expect(find.text('Dĺžka, ak ju poznáte'), findsOneWidget);
  });

  testWidgets('živiny položky sa dajú opraviť a nesediace kalórie appka vyčíta', (tester) async {
    final id = (await tester.runAsync(() async {
      final id = await app.db.addMeal(DateTime.now(), status: MealStatus.toConfirm);
      await app.db.addItem(
        id,
        const FoodDraft(
          name: 'Vločky',
          amount: 50,
          per100: Nutrients(kcal: 137, protein: 13, carbs: 59, fat: 7, fiber: 10),
          source: ValueSource.packaging,
        ),
      );
      return id;
    }))!;
    await show(tester, () => MealPage(app, id));
    expect(find.text('kalórie nesedia so živinami'), findsOneWidget);
    await tester.tap(find.text('50 g'));
    await settle(tester);
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Upraviť hodnoty'));
    await settle(tester);
    expect(find.textContaining('Zo živín vychádza 371 kcal, zadané je 137.'), findsOneWidget);
    await tester.ensureVisible(find.text('Použiť 371 kcal'));
    await tester.tap(find.text('Použiť 371 kcal'));
    await tester.pump();
    expect(find.textContaining('Zo živín vychádza'), findsNothing);
    await tester.tap(find.text('Uložiť'));
    await settle(tester);
    expect(find.text('kalórie nesedia so živinami'), findsNothing);
    expect(find.text('zadané ručne'), findsOneWidget);
    expect((await tester.runAsync(() => app.db.mealById(id)))!.total.kcal, 185.5);
  });

  testWidgets('na nepotvrdené jedlo zo staršieho dňa Jedlo upozorní a otvorí ten deň', (tester) async {
    final day = app.today.subtract(const Duration(days: 3));
    await tester.runAsync(() => app.db.addMeal(app.timeOn(day), text: 'guláš', status: MealStatus.toConfirm));
    await show(
      tester,
      () => Scaffold(body: TodayPage(app, onMovement: () {})),
      size: const Size(320, 1400),
    );
    await tester.tap(find.text('Nepotvrdené jedlá: 1'));
    await settle(tester);
    expect(app.day, day);
    expect(find.text('Nepotvrdené jedlá: 1'), findsNothing);
    expect(find.text('guláš'), findsOneWidget);
  });

  testWidgets('kôš vráti zmazané jedlo a staršie než 30 dní neukáže', (tester) async {
    await tester.runAsync(() async {
      for (final (name, days) in [('Guláš', 2), ('Starý guláš', 31)]) {
        final id = await app.db.addMeal(DateTime.now(), status: MealStatus.toConfirm);
        await app.db.addItem(
          id,
          FoodDraft(name: name, amount: 300, per100: const Nutrients(kcal: 100), source: ValueSource.table),
        );
        await app.db.trash(app.db.meals, id, DateTime.now().subtract(Duration(days: days)));
      }
    });
    await show(tester, () => TrashPage(app));
    expect(find.text('Starý guláš'), findsNothing);
    await tester.tap(find.byTooltip('Obnoviť Guláš'));
    await settle(tester);
    expect(find.text('Obnovené: Guláš'), findsOneWidget);
    expect(find.textContaining('Kôš je prázdny'), findsOneWidget);
    expect((await tester.runAsync(() => app.db.mealsOn(dayKey(app.today))))!.single.title, 'Guláš');
  });

  testWidgets('úprava množstva sa zmestí aj nad klávesnicu', (tester) async {
    final id = (await tester.runAsync(() async {
      final id = await app.db.addMeal(DateTime.now(), status: MealStatus.toConfirm);
      await app.db.addItem(
        id,
        const FoodDraft(
          name: 'Ryža',
          amount: 180,
          per100: Nutrients(kcal: 130),
          source: ValueSource.table,
          min: 150,
          max: 220,
        ),
      );
      return id;
    }))!;
    await show(tester, () => MealPage(app, id));
    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    await tester.tap(find.text('≈ 180 g'));
    await settle(tester);
    expect(tester.takeException(), isNull);
    await tester.ensureVisible(find.text('Uložiť'));
    await tester.tap(find.text('Uložiť'));
    await settle(tester);
    expect(find.text('180 g'), findsOneWidget);
  });

  testWidgets('hľadanie v histórii: bez diakritiky, po častiach, otvorenie aj zopakovanie do prezeraného dňa', (
    tester,
  ) async {
    await tester.runAsync(() async {
      for (var i = 1; i <= 40; i++) {
        final id = await app.db.addMeal(DateTime.now().subtract(Duration(days: i)), status: MealStatus.confirmed);
        await app.db.addItem(
          id,
          FoodDraft(
            name: i == 40 ? 'Šošovica' : 'Ryža $i',
            amount: 100,
            per100: const Nutrients(kcal: 116),
            source: ValueSource.table,
          ),
        );
      }
    });
    final yesterday = app.today.subtract(const Duration(days: 1));
    app.showDay(yesterday);
    await show(tester, () => MealSearchPage(app), size: const Size(320, 1700));
    expect(find.text('Ryža 1'), findsOneWidget);
    expect(find.text('Ryža 39'), findsNothing);
    for (var i = 0; i < 2; i++) {
      await tester.drag(find.byType(ListView), const Offset(0, -3000));
      await settle(tester);
    }
    expect(find.text('Ryža 39'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'sosov');
    await settle(tester);
    expect(find.text('Šošovica'), findsOneWidget);
    expect(find.textContaining('Ryža'), findsNothing);

    await tester.tap(find.text('Šošovica'));
    await settle(tester);
    expect(find.text('Zapísané jedlo'), findsOneWidget);
    await tester.tap(find.byTooltip('Späť'));
    await settle(tester);
    await tester.tap(find.byTooltip('Zopakovať'));
    await settle(tester);
    await tester.tap(find.text('Potvrdiť jedlo'));
    await settle(tester);
    expect(find.text('otvoriť'), findsOneWidget, reason: 'po potvrdení späť na úvod');
    final meals = (await tester.runAsync(() => app.db.mealsOn(dayKey(yesterday))))!;
    expect(meals.map((e) => e.title), unorderedEquals(['Ryža 1', 'Šošovica']));

    await show(tester, () => MealSearchPage(app));
    await tester.enterText(find.byType(TextField), 'pizza');
    await settle(tester);
    expect(find.text('Také jedlo v denníku nie je.'), findsOneWidget);
  });

  group('čo už bolo zjedené', () {
    Future<void> eat(Map<String, double> items, int daysAgo) async {
      final id = await app.db.addMeal(DateTime.now().subtract(Duration(days: daysAgo)), status: MealStatus.toConfirm);
      for (final MapEntry(:key, :value) in items.entries) {
        await app.db.addItem(
          id,
          FoodDraft(name: key, amount: value, per100: const Nutrients(kcal: 100), source: ValueSource.database),
        );
      }
      await app.db.confirmMeal(id);
    }

    Future<void> history(WidgetTester tester) => tester.runAsync(() async {
      await eat({'Mysli čokoláda, Emco': 80, 'Tatranské Mlieko, Tami': 270}, 9);
      for (var i = 8; i > 0; i--) {
        await eat({'Potravina $i': 10}, i);
      }
    });

    testWidgets('samostatné potraviny nevytlačia raňajky zo zopakovania', (tester) async {
      await history(tester);
      await show(tester, () => AddMealPage(app), size: const Size(411, 2400));
      expect(find.text('Zopakovať'), findsOneWidget);
      await tester.tap(find.text('Tatranské Mlieko, Tami, Mysli čokoláda, Emco'));
      await settle(tester);
      expect(find.text('Sedí to takto?'), findsOneWidget);
    });

    testWidgets('pár písmen, dve ťuknutia a jedlo je zapísané bez skenovania', (tester) async {
      await history(tester);
      await show(tester, () => AddMealPage(app), size: const Size(320, 640));
      tester.view.viewInsets = const FakeViewPadding(bottom: 260);
      final field = find.byType(TextField).first;
      await tester.enterText(field, 'müsli');
      await tester.pump();
      expect(find.textContaining('Potravina'), findsNothing);
      expect(find.text('Naposledy 80 g'), findsOneWidget);
      await tester.tap(find.text('Mysli čokoláda, Emco').first);
      await tester.pump();
      expect(find.text('Pridať · 80 kcal'), findsOneWidget);
      expect(tester.widget<TextField>(field).controller!.selection.textInside('müsli'), 'müsli');

      await tester.enterText(field, 'mlie');
      await tester.pump();
      await tester.ensureVisible(find.text('Naposledy 270 g'));
      await tester.tap(find.text('Naposledy 270 g'));
      await tester.pump();
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('Pridať · 350 kcal'));
      await settle(tester);
      tester.view.resetViewInsets();
      await tester.pump();
      expect(find.text('Sedí to takto?'), findsOneWidget);
      await tester.tap(find.text('Potvrdiť jedlo'));
      await settle(tester);
      final eaten = (await tester.runAsync(() => app.db.mealsOn(dayKey(app.today))))!.single;
      expect(eaten.items.map((i) => (i.name, i.grams)), [
        ('Mysli čokoláda, Emco', 80),
        ('Tatranské Mlieko, Tami', 270),
      ]);
    });

    testWidgets('vybraná potravina sa dá odobrať a k textu ju dostane aj AI', (tester) async {
      await history(tester);
      await show(tester, () => AddMealPage(app), size: const Size(411, 2400));
      await tester.enterText(find.byType(TextField).first, 'pizza');
      await tester.pump();
      expect(find.text('Také jedlo v denníku nie je.'), findsOneWidget);
      await tester.tap(find.byTooltip('Zavrieť'));
      await tester.pump();
      await tester.tap(find.text('Potravina 1'));
      await tester.tap(find.text('Potravina 2'));
      await tester.pump();
      await tester.tap(find.byTooltip('Odobrať Potravina 2'));
      await tester.pump();
      expect(find.text('Pridať · 10 kcal'), findsOneWidget);

      await tester.enterText(find.byType(TextField).last, 'dve vajcia');
      await tester.pump();
      await tester.tap(find.text('Rozpoznať'));
      await settle(tester);
      final eaten = (await tester.runAsync(() => app.db.mealsOn(dayKey(app.today))))!.single;
      expect(eaten.items.map((i) => i.name), unorderedEquals(['Potravina 1', 'vajcia']));
    });

    testWidgets('pri ručnom výbere sú zjedené potraviny prvé a ponúknu posledné množstvo', (tester) async {
      await history(tester);
      await show(tester, () => AddMealPage(app), size: const Size(320, 1200));
      await tester.tap(find.text('Ručne'));
      await settle(tester);
      await tester.enterText(find.byType(TextField), 'müsli');
      await tester.pump();
      await tester.tap(find.text('Mysli čokoláda, Emco'));
      await settle(tester);
      await tester.tap(find.text('Naposledy 80 g'));
      await settle(tester);
      expect(find.text('80 g'), findsOneWidget);
    });
  });

  group('čiarový kód', () {
    const yogurt = Product(
      '3017620422003',
      name: 'Jogurt biely',
      brand: 'Rajo',
      pack: 150,
      per100: Nutrients(kcal: 60, protein: 4, carbs: 5, fat: 3),
    );

    Future<void> fillIn(WidgetTester tester, Map<String, String> values) async {
      for (final MapEntry(:key, :value) in values.entries) {
        final field = find.widgetWithText(TextField, key);
        await tester.ensureVisible(field);
        await tester.enterText(field, value);
        await tester.pump();
      }
      expect(tester.takeException(), isNull);
    }

    Future<void> press(WidgetTester tester, String text) async {
      await tester.ensureVisible(find.text(text));
      await tester.pump();
      await tester.tap(find.text(text));
      await settle(tester);
      expect(tester.takeException(), isNull);
    }

    Future<void> scan(WidgetTester tester, String code) async {
      scanned = code;
      await show(tester, () => AddMealPage(app), size: const Size(320, 1700));
      await tester.tap(find.text('Kód'));
      await settle(tester);
    }

    testWidgets('od skenu po jedlo stačí ťuknúť na celé balenie, druhýkrát netreba internet', (tester) async {
      facts.answer = yogurt;
      await scan(tester, '3017620422003');
      expect(find.textContaining('Open Food Facts'), findsOneWidget);
      await tester.tap(find.text('Celé balenie, 150 g'));
      await settle(tester);
      expect(find.text('Jogurt biely, Rajo'), findsOneWidget);
      expect(find.text('z databázy'), findsOneWidget);
      expect(find.text('Poznám človeka, ktorý pozná tento jogurt.'), findsOneWidget);
      await tester.tap(find.text('Potvrdiť jedlo'));
      await settle(tester);
      expect((await tester.runAsync(() => app.db.eatenBefore()))!.meals.single.total.kcal, 90);

      facts.answer = const LookupException(LookupFailure.offline);
      await tester.tap(find.text('otvoriť'));
      await settle(tester);
      await tester.tap(find.text('Kód'));
      await settle(tester);
      expect(find.text('Celé balenie, 150 g'), findsOneWidget);
      expect(facts.asked, ['3017620422003']);
      expect(tester.takeException(), isNull);
    });

    testWidgets('neznámy výrobok sa opíše z obalu a nabudúce sa spozná', (tester) async {
      await scan(tester, '96385074');
      expect(find.textContaining('v databáze nie je'), findsOneWidget);
      await fillIn(tester, {'Názov': 'Sušienka', 'Obsah balenia, napríklad 250 g': '4 x 25 g', 'Kalórie': '480'});
      await press(tester, 'Uložiť');
      expect(app.outbox.length, 0, reason: 'bez súhlasu sa nič neposiela');
      await tester.tap(find.text('Celé balenie, 100 g'));
      await settle(tester);
      expect(find.text('Sušienka'), findsOneWidget);
      expect((await tester.runAsync(() => app.db.foodByBarcode('96385074')))!.kcal, 480);
    });

    testWidgets('odfotený obal vyplní AI, po prihlásení sa odošle a po výpadku sa dokončí', (tester) async {
      final jpeg = File('${dir.path}/obal.jpg')..writeAsBytesSync(img.encodeJpg(img.Image(width: 8, height: 8)));
      const picker = MethodChannel('plugins.flutter.io/image_picker');
      final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(picker, (_) async => jpeg.path);
      addTearDown(() => messenger.setMockMethodCallHandler(picker, null));
      llm.answer = jsonEncode({
        'name': 'Tvaroh',
        'language': 'sk',
        'brand': 'Rajo',
        'quantity': '250 g',
        'drink': false,
        'per_100': {'kcal': 98, 'fat': 3.5, 'carbs': 4, 'protein': 12, 'salt': 0.1, 'fiber': null},
      });
      await scan(tester, '96385074');
      for (final photo in ['Predná strana', 'Tabuľka hodnôt']) {
        await tester.tap(find.text(photo));
        await settle(tester);
        await settle(tester);
      }
      String value(String label) => tester.widget<TextField>(find.widgetWithText(TextField, label)).controller!.text;
      expect(['Názov', 'Značka', 'Tuky', 'Soľ', 'Vláknina'].map(value), ['Tvaroh', 'Rajo', '3,5', '0,1', '']);
      expect(app.usage.calls, 1);

      await press(tester, 'Pridať aj do verejnej databázy');
      facts.failAfter = 2;
      await press(tester, 'Uložiť a odoslať');
      await fillIn(tester, {'Používateľské meno, nie e-mail': 'jano', 'Heslo': 'zle'});
      await press(tester, 'Prihlásiť');
      expect(
        [
          for (final f in tester.widgetList<TextField>(
            find.descendant(of: find.byType(AutofillGroup), matching: find.byType(TextField)),
          ))
            ...?f.autofillHints,
        ],
        [AutofillHints.username, AutofillHints.password],
        reason: 'správca hesiel musí vedieť, čo je meno a čo heslo',
      );
      expect(find.text('Meno alebo heslo nesedí.'), findsOneWidget);
      await fillIn(tester, {'Heslo': 'dobre'});
      await press(tester, 'Prihlásiť');
      await settle(tester);
      expect(facts.written, ['96385074 Tvaroh 0.1', '96385074 front_sk']);
      expect(app.outbox.length, 1);
      expect(find.text('Celé balenie, 250 g'), findsOneWidget, reason: 'jedlo na sieť nečaká');
      expect(File('${dir.path}/settings.json').readAsStringSync(), isNot(contains('dobre')));

      facts.failAfter = null;
      expect(await tester.runAsync(app.sendProducts), isNull);
      expect(facts.written.last, '96385074 nutrition_sk');
      expect(facts.written.where((w) => w.contains('front')), hasLength(1));
      expect(app.outbox.length, 0);
      expect(tester.takeException(), isNull);
    });

    testWidgets('do databázy nejde neúplný výrobok a na čudné čísla sa upozorní', (tester) async {
      app.shareProducts = true;
      await scan(tester, '96385074');
      await fillIn(tester, {'Názov': 'Tvaroh', 'Kalórie': '890'});
      expect(find.textContaining('Do databázy treba'), findsOneWidget);
      await fillIn(tester, {'Tuky': '3,5', 'Sacharidy': '4', 'Bielkoviny': '12'});
      expect(find.textContaining('Do databázy treba'), findsNothing);
      expect(find.textContaining('Čísla spolu nesedia'), findsOneWidget);
      await fillIn(tester, {'Kalórie': '98'});
      expect(find.textContaining('Čísla spolu nesedia'), findsNothing);
    });

    testWidgets('ručne zadaná potravina sa pošle bez jedla: kód sa naskenuje, nuly sa neposielajú', (tester) async {
      await tester.runAsync(() async {
        await app.signInFacts((user: 'jano', password: 'dobre'));
        await app.db.saveFood(
          name: 'Tvaroh, Rajo',
          brand: 'Rajo',
          per100: const Nutrients(kcal: 98, protein: 12, carbs: 4),
          source: ValueSource.manual,
        );
      });
      scanned = '96385074';
      await show(tester, () => FoodsPage(app), size: const Size(320, 1700));
      await tester.tap(find.byTooltip('Poslať Tvaroh, Rajo do verejnej databázy'));
      await settle(tester);
      String value(String label) => tester.widget<TextField>(find.widgetWithText(TextField, label)).controller!.text;
      expect(['Názov', 'Značka', 'Kalórie', 'Tuky', 'Bielkoviny'].map(value), ['Tvaroh', 'Rajo', '98', '', '12']);
      expect(find.textContaining('Do databázy treba'), findsOneWidget);
      await fillIn(tester, {'Tuky': '3,5', 'Soľ': '0,1'});
      await press(tester, 'Uložiť a odoslať');
      await settle(tester);
      expect(facts.written, ['96385074 Tvaroh 0.1']);
      expect(app.shareProducts, isFalse, reason: 'jedno odoslanie nemení predvoľbu pri skenovaní');
      final own = (await tester.runAsync(app.db.ownFoods))!.single;
      expect((own.name, own.barcode, own.fat), ('Tvaroh, Rajo', '96385074', 3.5));
      expect(await tester.runAsync(app.db.waitingMeals), isEmpty);
      expect(find.byType(FoodsPage), findsOneWidget);

      await tester.pump(const Duration(seconds: 5)); // Kým zmizne poďakovanie.
      await settle(tester);
      facts.answer = yogurt;
      await tester.tap(find.byTooltip('Poslať Tvaroh, Rajo do verejnej databázy'));
      await settle(tester);
      expect(find.text('Výrobok už vo verejnej databáze je.'), findsOneWidget);
      expect(facts.written, hasLength(1));
    });

    testWidgets('známy výrobok sa dá pridať medzi potraviny bez jedla', (tester) async {
      facts.answer = yogurt;
      scanned = '3017620422003';
      await show(tester, () => FoodsPage(app), size: const Size(320, 1700));
      await press(tester, 'Pridať výrobok');
      expect(find.text('Jogurt biely, Rajo'), findsOneWidget);
      expect(find.textContaining('Pribudol medzi vaše potraviny'), findsOneWidget);
      expect(find.byTooltip('Poslať Jogurt biely, Rajo do verejnej databázy'), findsNothing);
      expect(await tester.runAsync(app.db.waitingMeals), isEmpty);
    });

    test('odmietnutý výrobok nezablokuje ďalšie a bez prihlásenia všetko počká', () async {
      const label = ProductLabel(name: 'Tvaroh', language: 'sk');
      app.outbox.add('1', label, const {});
      app.outbox.add('2', label, {LabelPhoto.front: Uint8List(3)});
      expect((await app.sendProducts())?.failure, LookupFailure.unauthorized);
      expect(app.outbox.length, 2);
      await app.signInFacts((user: 'jano', password: 'dobre'));
      facts.answer = const LookupException(LookupFailure.rejected, 'x');
      expect((await app.sendProducts())?.failure, LookupFailure.rejected);
      expect(app.outbox.length, 0);
    });

    testWidgets('kód predajne sa nehľadá a výpadok ponúkne ručný zápis', (tester) async {
      await scan(tester, '2000000000008');
      expect(find.textContaining('vlastný kód predajne'), findsOneWidget);
      expect(facts.asked, isEmpty);
      facts.answer = const LookupException(LookupFailure.offline);
      scanned = '3017620422003';
      await tester.tap(find.text('Kód'));
      await settle(tester);
      expect(find.textContaining('Bez internetu'), findsOneWidget);
      await tester.pageBack();
      await settle(tester);
      expect(await tester.runAsync(() => app.db.mealsOn(AppData.dayKeyOf(DateTime.now()))), isEmpty);
    });

    testWidgets('číslo kódu sa dá napísať do hľadania', (tester) async {
      facts.answer = yogurt;
      final own = await tester.runAsync(() => ownChoices(app.db));
      await show(tester, () => FoodPicker(app, own!));
      await tester.enterText(find.byType(TextField), '3017620422003');
      await tester.pump();
      await tester.tap(find.text('Vyhľadať kód 3017620422003'));
      await settle(tester);
      expect(find.text('Jogurt biely, Rajo'), findsOneWidget);
    });
  });

  testWidgets('zdieľaný text a fotka sa predvyplnia a po odchode zmiznú', (tester) async {
    final share = Directory('${dir.path}/inbox/1')..createSync(recursive: true);
    Directory('${dir.path}/inbox/2.part').createSync();
    File('${share.path}/text.txt').writeAsStringSync('dve vajcia');
    File('${share.path}/0.img').writeAsBytesSync(img.encodeJpg(img.Image(width: 8, height: 8)));
    final inbox = readInbox(dir);
    expect(inbox, hasLength(1), reason: 'nedokopírované zdieľanie sa ešte neukáže');
    await show(tester, () => AddMealPage(app, shared: inbox.single));
    expect(find.text('dve vajcia'), findsOneWidget);
    expect(find.byTooltip('Odobrať fotku'), findsOneWidget);
    await tester.tap(find.byTooltip('Späť'));
    await settle(tester);
    expect(share.existsSync(), isFalse);
    expect(await tester.runAsync(() => app.db.waitingMeals()), isEmpty);
    expect(tester.takeException(), isNull);
  });

  testWidgets('rozpísané jedlo s fotkou počká po odchode a po uložení zmizne', (tester) async {
    final yesterday = app.today.subtract(const Duration(days: 1));
    final photo = File('${dir.path}/z_fotoaparatu.jpg')
      ..writeAsBytesSync(img.encodeJpg(img.Image(width: 8, height: 8)));
    await tester.runAsync(() async {
      final draft = MealDraft(dir);
      draft.write(yesterday, '', [await draft.addPhoto(photo.path, 'a')]);
    });
    photo.deleteSync(); // Dočasný priečinok vyprázdnil systém.

    await show(tester, () => AddMealPage(app));
    expect(find.text('Čo ste jedli včera?'), findsOneWidget);
    expect(find.byTooltip('Odobrať fotku'), findsOneWidget);
    expect(find.textContaining('Dopíšte, čo z fotky nevidno'), findsOneWidget);
    await tester.enterText(find.byType(TextField), '217 g jelenia lopatka');
    await tester.tap(find.byTooltip('Späť'));
    await settle(tester);

    await tester.tap(find.text('otvoriť'));
    await settle(tester);
    expect(find.text('217 g jelenia lopatka'), findsOneWidget);
    expect(find.byTooltip('Odobrať fotku'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Ručne'));
    await settle(tester);
    await settle(tester);
    expect(find.byType(MealPage), findsOneWidget);
    expect(MealDraft(dir).read(), isNull);
    final saved = (await tester.runAsync(() => app.db.mealsOn(dayKey(yesterday))))!.single;
    expect(saved.meal.originalText, '217 g jelenia lopatka');
    expect(await tester.runAsync(() => app.db.select(app.db.photos).get()), hasLength(1));
  });

  testWidgets('rozpísané jedlo sa dá zahodiť', (tester) async {
    MealDraft(dir).write(app.today.subtract(const Duration(days: 1)), 'vajcia', const []);
    await show(tester, () => AddMealPage(app));
    await tester.tap(find.text('Začať odznova'));
    await tester.pump();
    expect(find.text('Čo ste jedli?'), findsOneWidget);
    expect(find.text('vajcia'), findsNothing);
    expect(MealDraft(dir).read(), isNull);
  });

  testWidgets('víno na obrazovke Pridať jedlo: k textu sa pripíše, samotné je hotová položka', (tester) async {
    await show(tester, () => AddMealPage(app), size: const Size(320, 900));
    Future<void> wine() async {
      await tester.tap(find.text('Alkohol'));
      await settle(tester);
      await tester.tap(find.text('Suché víno'));
      await tester.pump();
      await tester.enterText(find.widgetWithText(TextField, 'Množstvo'), '1,7');
      await tester.pump();
      await tester.tap(find.text('Pridať'));
      await settle(tester);
      expect(tester.takeException(), isNull);
    }

    await tester.enterText(find.byType(TextField), '187 g batáty');
    await tester.pump();
    await wine();
    expect(find.text('187 g batáty, 170 ml Suché víno 12,5 %'), findsOneWidget);

    await tester.enterText(find.byType(TextField), '');
    await tester.pump();
    await wine();
    expect(find.byType(MealPage), findsOneWidget);
    expect(find.text('Suché víno 12,5 %'), findsOneWidget);
    expect(find.text('170 ml'), findsOneWidget);
  });

  testWidgets('víno sa nájde aj medzi potravinami a vlastné hodnoty nápoja majú percentá', (tester) async {
    final own = await tester.runAsync(() => ownChoices(app.db));
    await show(tester, () => FoodPicker(app, own!), size: const Size(320, 900));
    await tester.enterText(find.byType(TextField), 'suche vino');
    await tester.pump();
    await tester.tap(find.text('Suché víno'));
    await settle(tester);
    expect(tester.widget<TextField>(find.widgetWithText(TextField, 'Alkohol')).controller!.text, '12,5');
    await tester.tap(find.text('Zrušiť'));
    await settle(tester);

    FoodDraft? got;
    await show(
      tester,
      () => Builder(
        builder: (context) => TextButton(
          onPressed: () async => got = await showDialog(
            context: context,
            builder: (_) => const FoodValuesDialog(name: '19 Crimes', drink: true),
          ),
          child: const Text('zadať'),
        ),
      ),
      size: const Size(320, 900),
    );
    await tester.tap(find.text('zadať'));
    await settle(tester);
    for (final (label, text) in [('Zjedené množstvo', '170'), ('Kalórie na 100 ml', '75'), ('Alkohol', '12,5')]) {
      await tester.enterText(find.widgetWithText(TextField, label), text);
      await tester.pump();
    }
    await tester.tap(find.text('Pridať'));
    await settle(tester);
    expect(got!.unit, FoodUnit.ml);
    expect(got!.total.alcohol, closeTo(16.8, 0.05));
  });

  testWidgets('alkohol v decilitroch a percentách, na Dnes aj týždenný súčet', (tester) async {
    final own = await tester.runAsync(() => ownChoices(app.db));
    FoodDraft? got;
    await show(
      tester,
      () => Builder(
        builder: (context) => TextButton(
          onPressed: () async =>
              got = await Navigator.push(context, MaterialPageRoute(builder: (_) => FoodPicker(app, own!))),
          child: const Text('vybrať'),
        ),
      ),
    );
    await tester.tap(find.text('vybrať'));
    await settle(tester);
    await tester.tap(find.text('Alkohol'));
    await settle(tester);
    await tester.tap(find.text('Suché víno'));
    await tester.pump();
    await tester.enterText(find.widgetWithText(TextField, 'Množstvo'), '3');
    await tester.enterText(find.widgetWithText(TextField, 'Cukor a iné sacharidy v 1 dl'), '0');
    await tester.pump();
    expect(find.text('207 kcal, 29,6 g čistého alkoholu'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Pridať'));
    await settle(tester);
    expect((got!.name, got!.amount, got!.unit), ('Suché víno 12,5 %', 300, FoodUnit.ml));

    await tester.runAsync(() async {
      final id = await app.db.addMeal(DateTime.now(), status: MealStatus.toConfirm);
      await app.db.addItem(id, got!);
      await app.db.confirmMeal(id);
    });
    await show(
      tester,
      () => Scaffold(body: TodayPage(app, onMovement: () {})),
      size: const Size(320, 900),
    );
    expect(find.text('Alkohol 30 g, od pondelka 30 g'), findsOneWidget);
  });

  testWidgets('hrniec: zo surovín vznikne recept a v jedle zostane porcia', (tester) async {
    final id = await tester.runAsync(() async {
      final id = await app.db.addMeal(
        DateTime.now(),
        text: '500 g zemiakov, 200 g mrkvy',
        status: MealStatus.toConfirm,
      );
      for (final (name, grams, kcal) in [('Zemiaky', 500.0, 77.0), ('Mrkva', 200.0, 41.0)]) {
        await app.db.addItem(
          id,
          FoodDraft(
            name: name,
            amount: grams,
            per100: Nutrients(kcal: kcal),
            source: ValueSource.table,
          ),
        );
      }
      return id;
    });
    await show(tester, () => MealPage(app, id!));
    await tester.ensureVisible(find.text('Uvarené v hrnci, zjedená len časť'));
    await tester.tap(find.text('Uvarené v hrnci, zjedená len časť'));
    await settle(tester);
    expect(find.textContaining('Suroviny mali spolu 700 g'), findsOneWidget);
    for (final (label, text) in [
      ('Názov jedla', 'Polievka'),
      ('Hotové jedlo bez hrnca', '1000'),
      ('Z toho zjedené', '1200'),
    ]) {
      await tester.enterText(find.widgetWithText(TextField, label), text);
      await tester.pump();
    }
    expect(tester.widget<TextButton>(find.widgetWithText(TextButton, 'Uložiť')).onPressed, isNull);
    await tester.enterText(find.widgetWithText(TextField, 'Z toho zjedené'), '300');
    await tester.pump();
    await tester.tap(find.text('Uložiť'));
    await settle(tester);
    expect(find.text('Polievka'), findsOneWidget);
    expect(find.text('Zemiaky'), findsNothing);
    expect(find.textContaining('v položkách to nie je'), findsNothing);
    expect(tester.takeException(), isNull);

    await show(tester, () => FoodsPage(app));
    await tester.tap(find.text('Polievka'));
    await settle(tester);
    expect(find.textContaining('celý hrniec 467 kcal'), findsOneWidget);
    await tester.tap(find.byTooltip('Odobrať Mrkva'));
    await settle(tester);
    expect(find.textContaining('celý hrniec 385 kcal'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('zo zapísaného jedla sa položka odoberie a dá vrátiť', (tester) async {
    final id = await tester.runAsync(() async {
      final id = await app.db.addMeal(DateTime.now(), status: MealStatus.toConfirm);
      for (final name in ['Tvaroh', 'Chlieb']) {
        await app.db.addItem(
          id,
          FoodDraft(name: name, amount: 100, per100: const Nutrients(kcal: 100), source: ValueSource.manual),
        );
      }
      await app.db.confirmMeal(id);
      return id;
    });
    await show(tester, () => MealPage(app, id!));
    expect(find.text('Zapísané jedlo'), findsOneWidget);
    await tester.tap(find.byTooltip('Odobrať Tvaroh'));
    await settle(tester);
    expect(find.text('Tvaroh'), findsNothing);
    expect((await tester.runAsync(() => app.db.mealById(id!)))!.total.kcal, 100);
    await tester.tap(find.text('Vrátiť'));
    await settle(tester);
    expect(find.text('Tvaroh'), findsOneWidget);
    expect((await tester.runAsync(() => app.db.mealById(id!)))!.total.kcal, 200);
    expect(tester.takeException(), isNull);
  });

  testWidgets('energia dňa: pokoj, výdaj, vychádzajúci a nastavený deficit', (tester) async {
    await tester.runAsync(() async {
      final now = DateTime.now();
      await app.db.setWeight(100, now);
      final p = await app.db.profile();
      await app.db.saveProfile(
        p.copyWith(sex: const Value(Sex.male), heightCm: const Value(180), birthYear: Value(app.today.year - 50)),
      );
    });
    await show(
      tester,
      () => Scaffold(body: TodayPage(app, onMovement: () {})),
      size: const Size(320, 1200),
    );
    expect(find.text('1\u00A0880 kcal'), findsOneWidget);
    expect(find.text('2\u00A0256 kcal'), findsOneWidget);
    expect(find.text('Vychádza deficit'), findsNothing, reason: 'nič nie je zapísané');
    expect(find.text('zadať'), findsOneWidget);

    await tester.runAsync(() async {
      final id = await app.db.addMeal(DateTime.now(), status: MealStatus.toConfirm);
      await app.db.addItem(
        id,
        FoodDraft(name: 'Obed', amount: 100, per100: const Nutrients(kcal: 800), source: ValueSource.manual),
      );
      await app.db.confirmMeal(id);
      await app.db.saveProfile((await app.db.profile()).copyWith(goalKcal: const Value(2000)));
    });
    app.changed();
    await settle(tester);
    expect(find.text('− 800 kcal'), findsOneWidget);
    expect(find.text('1\u00A0456 kcal'), findsOneWidget, reason: '2 256 − 800');
    expect(find.text('585 kcal'), findsOneWidget, reason: '1 880 × 1,375 − 2 000');
    expect(find.text('z 1\u00A0671 kcal'), findsOneWidget, reason: '2 000 bez bežného pohybu 329');
    expect(find.text('Cieľ zvýšený za pohyb'), findsNothing);
    expect(find.text('Ešte môžete zjesť'), findsOneWidget);
    expect(find.text('871 kcal'), findsOneWidget, reason: '1 671 − 800');

    Future<void> walk(double meters) async {
      // Nie cez saveByHand: obnovenie trás beží vo falošnom čase a v runAsync by sa ho nedočkalo.
      await tester.runAsync(
        () => Tracking.write(
          '${dir.path}/tracks',
          'prechadzka',
          handTrack(
            start: DateTime(app.today.year, app.today.month, app.today.day, 5),
            duration: const Duration(hours: 1),
            sport: Sport.walk,
            meters: meters,
          ),
        ),
      );
      app.changed();
      await settle(tester);
    }

    for (final meters in [1000.0, 15000.0]) {
      await walk(meters);
      final moved = app.movement.energyOn(app.today).round();
      expect(moved, greaterThan(30));
      expect(find.text('z ${grouped(1671 + moved)} kcal'), findsOneWidget, reason: 'ráta sa celá prechádzka');
      expect(find.text('+ ${grouped(moved)} kcal'), findsNWidgets(2), reason: 'vo výdaji aj v cieli');
      expect(find.text('${grouped(871 + moved)} kcal'), findsOneWidget, reason: 'o prechádzku sa dá zjesť viac');
    }
    expect(find.textContaining('je už v dennom cieli'), findsNothing);
    expect(find.text('585 kcal'), findsOneWidget, reason: 'nastavený deficit sa pohybom nemení');

    Future<void> eat(double kcal) async {
      await tester.runAsync(() async {
        final id = await app.db.addMeal(DateTime.now(), status: MealStatus.toConfirm);
        await app.db.addItem(
          id,
          FoodDraft(
            name: 'Hostina',
            amount: 100,
            per100: Nutrients(kcal: kcal),
            source: ValueSource.manual,
          ),
        );
        await app.db.confirmMeal(id);
      });
      app.changed();
      await settle(tester);
    }

    const run = 'Chcete výdatnejšiu večeru? Choďte si zabehať.';
    app.voice.chosen = Persona.nobody;
    await eat(871.0 + app.movement.energyOn(app.today).round() - 300);
    expect(find.text('300 kcal'), findsOneWidget);
    expect(find.text(run), findsNothing);
    await eat(1);
    expect(find.text('299 kcal'), findsOneWidget);
    expect(find.text(run), findsOneWidget);

    await eat(5000);
    expect(find.text(run), findsNothing, reason: 'nad cieľom sa nekarhá');
    expect(find.text('Ešte môžete zjesť'), findsNothing);
    expect(find.text('Nad denným cieľom'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  group('výdaj dňa a nastavený deficit vychádzajú z tej istej spotreby', () {
    Future<void> profile({required double factor}) async => app.db.saveProfile(
      (await app.db.profile()).copyWith(
        sex: const Value(Sex.male),
        heightCm: const Value(180),
        birthYear: Value(app.today.year - 50),
        activityFactor: factor,
        goalKcal: const Value(2000),
      ),
    );

    Future<void> showToday(WidgetTester tester) => show(
      tester,
      () => Scaffold(body: TodayPage(app, onMovement: () {})),
      size: const Size(320, 1200),
    );

    String value(WidgetTester tester, String label) {
      final row = find.ancestor(of: find.text(label), matching: find.byType(Row)).first;
      return tester.widgetList<Text>(find.descendant(of: row, matching: find.byType(Text))).last.data!;
    }

    testWidgets('po štyroch týždňoch zo zmeranej', (tester) async {
      await tester.runAsync(() async {
        await profile(factor: 1.375);
        final t = app.today;
        for (var i = 1; i <= 30; i++) {
          await app.db.setWeight(95 + 0.05 * i, DateTime(t.year, t.month, t.day - i, 7));
          final id = await app.db.addMeal(DateTime(t.year, t.month, t.day - i, 12), status: MealStatus.toConfirm);
          await app.db.addItem(
            id,
            FoodDraft(name: 'Obed', amount: 100, per100: const Nutrients(kcal: 2350), source: ValueSource.table),
          );
          await app.db.confirmMeal(id);
        }
      });
      await showToday(tester);
      expect(value(tester, 'Nastavený deficit'), '735 kcal');
      expect(value(tester, 'Výdaj za celý deň'), '2\u00A0735 kcal');
      expect(find.textContaining('zmeraná'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    for (final (factor, spent, planned) in [
      (1.2, '2\u00A0256', '256'),
      (1.375, '2\u00A0256', '585'),
      (1.55, '2\u00A0914', '914'),
      (1.725, '3\u00A0243', '1\u00A0243'),
    ]) {
      testWidgets('zo vzorca, stupeň $factor: chôdza sa neráta dvakrát', (tester) async {
        await tester.runAsync(() async {
          await app.db.setWeight(100, DateTime.now());
          await profile(factor: factor);
        });
        await showToday(tester);
        expect(value(tester, 'Výdaj za celý deň'), '$spent kcal');
        expect(value(tester, 'Nastavený deficit'), '$planned kcal');
        expect(find.textContaining('odhad zo vzorca'), findsOneWidget);

        await tester.runAsync(
          () => Tracking.write(
            '${dir.path}/tracks',
            'prechadzka',
            handTrack(
              start: DateTime(app.today.year, app.today.month, app.today.day, 5),
              duration: const Duration(hours: 1),
              sport: Sport.walk,
              meters: 4000,
            ),
          ),
        );
        app.changed();
        // Pri vyťaženom počítači trvá načítanie trasy dlhšie než jedno [settle].
        for (var i = 0; i < 20 && app.movement.energyOn(app.today) == 0; i++) {
          await settle(tester);
        }
        await settle(tester);
        final walked = app.movement.energyOn(app.today).round();
        expect(walked, inInclusiveRange(100, 329));
        int number(String s) => int.parse(s.replaceAll(RegExp(r'\D'), ''));
        final after = number(value(tester, 'Výdaj za celý deň'));
        // Kto je celý deň na nohách, tomu chôdzu už obsahuje koeficient.
        expect(after, number(spent) + (factor > 1.4 ? 0 : walked));
        expect(value(tester, 'Nastavený deficit'), '$planned kcal');
        expect(find.text('Cieľ zvýšený za pohyb'), factor < 1.4 ? findsOneWidget : findsNothing);
        expect(tester.takeException(), isNull);
      });
    }
  });

  testWidgets('Dnes ráta len potvrdené jedlá a dá sa uzavrieť', (tester) async {
    await tester.runAsync(() async {
      final m = await app.db.addMeal(DateTime.now(), text: 'vajcia');
      await app.analyze(m);
    });
    await show(
      tester,
      () => Scaffold(
        body: TodayPage(app, onMovement: () {}, now: () => app.today.add(const Duration(hours: 20))),
      ),
      size: const Size(320, 900),
    );
    expect(find.text('0'), findsOneWidget);
    expect(find.text('Najprv potvrďte všetky jedlá'), findsOneWidget);
    await tester.runAsync(
      () async => app.db.confirmMeal((await app.db.mealsOn(AppData.dayKeyOf(DateTime.now()))).single.meal.id),
    );
    app.changed();
    await settle(tester);
    expect(find.text('157'), findsNWidgets(2));
    await tester.ensureVisible(find.text('Uzavrieť deň'));
    await tester.tap(find.text('Uzavrieť deň'));
    await settle(tester);
    expect(find.text('Znova otvoriť deň'), findsOneWidget);
    expect(find.text('Deň je uzavretý. Kuchyňa taktiež.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('ráno sa dnešok uzavrieť nedá, včerajšok áno a jedlo sa dá pridať aj potom', (tester) async {
    final morning = DateTime(app.today.year, app.today.month, app.today.day, 8);
    await show(
      tester,
      () => Scaffold(
        body: TodayPage(app, onMovement: () {}, now: () => morning),
      ),
      size: const Size(320, 900),
    );
    expect(find.text('Uzavrieť deň'), findsNothing);
    app.showDay(app.today.subtract(const Duration(days: 1)));
    await settle(tester);
    await tester.ensureVisible(find.text('Uzavrieť deň'));
    await tester.tap(find.text('Uzavrieť deň'));
    await settle(tester);
    expect(find.textContaining('pokojne to doplňte'), findsOneWidget);
    final y = app.day;
    await tester.runAsync(
      () => app.db.addMeal(DateTime(y.year, y.month, y.day, 12), text: 'keks', status: MealStatus.toConfirm),
    );
    app.changed();
    await settle(tester);
    expect(find.textContaining('až po potvrdení'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('plný deň s dlhými názvami sa dá posunúť až po tlačidlo Uzavrieť deň', (tester) async {
    await tester.runAsync(() async {
      for (var i = 0; i < 8; i++) {
        final id = await app.db.addMeal(DateTime.now(), status: MealStatus.toConfirm);
        await app.db.addItem(
          id,
          const FoodDraft(
            name: 'Teľacie klobásky s bylinkami a parmezánom, Meat (R)evolution',
            amount: 100,
            per100: Nutrients(kcal: 278, protein: 19),
            source: ValueSource.packaging,
          ),
        );
        await app.db.confirmMeal(id);
      }
    });
    await show(
      tester,
      () => Scaffold(
        body: TodayPage(app, onMovement: () {}, now: () => app.today.add(const Duration(hours: 23))),
      ),
      size: const Size(411, 830),
    );
    expect(tester.takeException(), isNull);
    await tester.drag(find.byType(SingleChildScrollView).first, const Offset(0, -5000));
    await settle(tester);
    expect(tester.getBottomLeft(find.widgetWithText(OutlinedButton, 'Uzavrieť deň')).dy, closeTo(830 - 16, 0.01));
    await tester.tap(find.text('Uzavrieť deň'));
    await settle(tester);
    expect(find.text('Znova otvoriť deň'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('poznámka ku dňu: zápis, zrušená úprava, iný deň a zmazanie', (tester) async {
    await show(
      tester,
      () => Scaffold(body: TodayPage(app, onMovement: () {})),
      size: const Size(320, 900),
    );
    Future<void> tap(String text) async {
      await tester.ensureVisible(find.text(text));
      await tester.tap(find.text(text));
      await settle(tester);
    }

    final chips = find.byType(ChoiceChip);
    await tap('Poznámka ku dňu');
    await tester.tap(chips.at(0)); // spánok dobre
    await tester.tap(chips.at(5)); // nálada zle
    await tester.enterText(find.byType(TextField), 'Dlhá cesta');
    await tester.tapAt(const Offset(5, 5));
    await settle(tester);
    expect(find.text('Dlhá cesta'), findsOneWidget, reason: 'ťuknutie vedľa rozpísané nezahodí');
    await tap('Uložiť');
    expect(find.text('Spánok: dobre · Nálada: zle'), findsOneWidget);
    expect(find.text('Dlhá cesta'), findsOneWidget);

    await tap('Dlhá cesta');
    await tester.enterText(find.byType(TextField), 'omyl');
    await tap('Zrušiť');
    expect(find.text('Dlhá cesta'), findsOneWidget);

    app.showDay(app.today.subtract(const Duration(days: 1)));
    await settle(tester);
    expect(find.text('Dlhá cesta'), findsNothing);
    app.showDay(null);
    await settle(tester);

    await tap('Dlhá cesta');
    await tester.tap(chips.at(0));
    await tester.tap(chips.at(5));
    await tester.enterText(find.byType(TextField), '');
    await tap('Uložiť');
    expect(find.text('Poznámka ku dňu'), findsOneWidget);
    expect(await tester.runAsync(() => app.db.select(app.db.days).get()), isEmpty);
    expect(tester.takeException(), isNull);
  });

  testWidgets('skončený deň s jedlom je uzavretý sám a dá sa znova otvoriť', (tester) async {
    final y = app.today.subtract(const Duration(days: 1));
    await tester.runAsync(() async {
      final m = await app.db.addMeal(DateTime(y.year, y.month, y.day, 12), text: 'vajcia');
      await app.analyze(m);
      await app.db.confirmMeal(m);
    });
    app.showDay(y);
    await show(
      tester,
      () => Scaffold(body: TodayPage(app, onMovement: () {})),
      size: const Size(320, 900),
    );
    await tester.ensureVisible(find.text('Znova otvoriť deň'));
    await tester.tap(find.text('Znova otvoriť deň'));
    await settle(tester);
    expect(find.text('Uzavrieť deň'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('deň sa dá uzavrieť od šiestej večer alebo od skoršej pripomienky, aj po polnoci', () {
    final day = DateTime.utc(2026, 5, 1);
    bool at(int d, int h, [int m = 0]) => app.canClose(day, DateTime(2026, 5, d, h, m));
    expect([at(1, 8), at(1, 17, 59), at(1, 18), at(2, 1)], [false, false, true, true]);
    app.closeReminder = 17 * 60;
    expect([at(1, 16, 59), at(1, 17)], [false, true]);
    app.closeReminder = 60; // Jedna v noci patrí ku koncu dňa, nie k jeho ránu.
    expect([at(1, 8), at(1, 18)], [false, true]);
  });

  testWidgets('prázdny deň sa dá vyplniť tým istým ako včera', (tester) async {
    final yesterday = app.today.subtract(const Duration(days: 1)); // Do 4:00 trvá ešte predošlý deň.;
    await tester.runAsync(() async {
      final m = await app.db.addMeal(DateTime(yesterday.year, yesterday.month, yesterday.day, 5), text: 'vajcia');
      await app.analyze(m);
      await app.db.confirmMeal(m);
    });
    await show(
      tester,
      () => Scaffold(body: TodayPage(app, onMovement: () {})),
      size: const Size(320, 900),
    );
    await tester.tap(find.text('To isté ako včera'));
    await settle(tester);
    expect(find.textContaining('5:00 vajcia'), findsOneWidget);
    await tester.tap(find.text('Zapísať'));
    await settle(tester);
    final today = await tester.runAsync(() => app.db.mealsOn(AppData.dayKeyOf(DateTime.now())));
    expect(today!.single.localTime.hour, 5);
    expect(find.text('To isté ako včera'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('nastavenia ukážu odhad spotreby a varujú pred nízkym cieľom', (tester) async {
    await tester.runAsync(() async {
      await app.db.setWeight(100, DateTime.now());
      await app.db.saveProfile(
        (await app.db.profile()).copyWith(
          sex: const Value(Sex.male),
          heightCm: const Value(180),
          birthYear: Value(DateTime.now().year - 50),
          goalKcal: const Value(1400),
        ),
      );
    });
    await show(tester, () => ProfilePage(app), size: const Size(320, 1600));
    expect(find.textContaining('Odhad dennej spotreby je 2\u00A0590 kcal'), findsOneWidget);
    expect(find.textContaining('rizikový'), findsOneWidget);
    await tester.tap(find.text('Sedím, denne sa prejdem'));
    await settle(tester);
    await tester.tap(find.text('Som veľa na nohách').last);
    await settle(tester);
    expect(find.textContaining('Odhad dennej spotreby je 2\u00A0910 kcal'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('každý zdroj hodnôt má značku', () {
    expect({for (final s in ValueSource.values) sourceTag(s).$1}, hasLength(ValueSource.values.length));
  });
}
