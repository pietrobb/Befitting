import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:befitting/app_data.dart';
import 'package:befitting/background.dart';
import 'package:befitting/backup.dart';
import 'package:befitting/voice.dart';
import 'package:befitting_core/befitting_core.dart';
import 'package:befitting_core/database.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

class Keys extends KeyStore {
  @override
  Future<String?> read(LlmProvider p) async => 'kluc';
  @override
  Future<String?> readFacts() async => null;
  @override
  Future<String?> readBackupPassword() async => 'abc';
  @override
  Future<void> writeBackupPassword(String? password) async {}
}

/// AI, ktorá odpovie, až keď ju test nechá, alebo keď ju niekto zavrie.
class SlowLlm extends LlmClient {
  Object? answer;
  int calls = 0;
  final _closed = Completer<void>();

  @override
  void close() => _closed.complete();

  @override
  Future<LlmReply> ask(
    LlmProvider provider,
    String key,
    String prompt, {
    String? system,
    String? model,
    List<Uint8List> jpegs = const [],
  }) async {
    calls++;
    if (answer case final LlmException e) throw e;
    if (answer case final String text) return LlmReply(text, model: 'm');
    await _closed.future;
    throw const LlmException(LlmFailure.offline);
  }
}

final egg = jsonEncode({
  'eaten_at': null,
  'items': [
    {'name': 'vajce', 'amount': 55, 'unit': 'g', 'amount_source': 'user', 'list_name': 'Vajce'},
  ],
  'question': null,
});

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  final messenger = TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger;
  const channel = MethodChannel('befitting/tracking');
  late Directory root;
  late Directory dir;
  late SlowLlm llm;
  late Map<String, Object?> told;
  late String state;

  /// Telefón zavolá Dart a počká na odpoveď.
  Future<Object?> phone(String method, [Object? argument]) async {
    final reply = Completer<ByteData?>();
    await messenger.handlePlatformMessage(
      channel.name,
      channel.codec.encodeMethodCall(MethodCall(method, argument)),
      reply.complete,
    );
    return channel.codec.decodeEnvelope((await reply.future)!);
  }

  Future<T> data<T>(Future<T> Function(AppData app) use, {bool consent = true}) async {
    final app = AppData(
      dir,
      BefittingDb.file(File('${dir.path}/${AppData.databaseFile}')),
      Voice(File('assets/voices/komornik.json').readAsStringSync()),
      keys: Keys(),
    );
    if (consent) app.aiConsent = true;
    try {
      return await use(app);
    } finally {
      await app.db.close();
    }
  }

  setUp(() {
    rootBundle.clear();
    root = Directory.systemTemp.createTempSync('befitting');
    dir = Directory('${root.path}/files');
    Directory('${dir.path}/tracks').createSync(recursive: true);
    Directory('${root.path}/cloud').createSync();
    llm = SlowLlm();
    told = {};
    state = 'IDLE';
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'today') told = (call.arguments as Map).cast();
      if (call.method == 'saveToFolder') {
        final path = call.arguments['path'] as String;
        File(path).copySync('${root.path}/cloud/${path.split('/').last}');
      }
      return call.method == 'status' ? {'state': state, 'tracksDir': '${dir.path}/tracks'} : null;
    });
  });

  tearDown(() {
    channel.setMethodCallHandler(null);
    root.deleteSync(recursive: true);
  });

  Future<String> meal({bool consent = true}) =>
      data((app) => app.db.addMeal(DateTime.now(), text: 'vajce 55 g'), consent: consent);
  Future<MealStatus> statusOf(String id) => data((app) async => (await app.db.mealById(id))!.meal.status);

  test('čakajúce jedlo sa spracuje bez obrazovky a telefón vie, že čaká na potvrdenie', () async {
    final id = await meal();
    llm.answer = egg;
    serveHidden(keys: Keys(), llm: llm);
    expect(await phone('work', 'meals'), isFalse, reason: 'niet čo skúšať znova');
    expect((told['waiting'], told['unconfirmed']), (0, 1));
    await phone('stop');
    expect(await statusOf(id), MealStatus.toConfirm);
  });

  test('bez súhlasu sa ani na pozadí nič nepošle', () async {
    await meal(consent: false);
    llm.answer = egg;
    serveHidden(keys: Keys(), llm: llm);
    expect(await phone('work', 'meals'), isFalse);
    expect((llm.calls, told['waiting']), (0, 0));
    await phone('stop');
  });

  test('výpadok sa skúsi znova, odmietnutý kľúč nie', () async {
    await meal();
    llm.answer = const LlmException(LlmFailure.server);
    serveHidden(keys: Keys(), llm: llm);
    expect(await phone('work', 'meals'), isTrue);
    llm.answer = const LlmException(LlmFailure.unauthorized);
    expect(await phone('work', 'meals'), isFalse);
    expect(told['waiting'], 0, reason: 'bez opravy kľúča by sa pýtal zbytočne');
    await phone('stop');
  });

  test('otvorená appka nečaká na AI: jedlo zostane čakať a databáza je voľná', () async {
    final id = await meal();
    serveHidden(keys: Keys(), llm: llm);
    final working = phone('work', 'meals');
    while (llm.calls == 0) {
      await Future<void>.delayed(const Duration(milliseconds: 5));
    }
    await phone('stop').timeout(const Duration(seconds: 5));
    expect(await working, isTrue);
    expect(await statusOf(id), MealStatus.waiting);
  });

  test('záloha na rade sa spraví a telefón dostane čas ďalšej', () async {
    final last = DateTime.now().subtract(const Duration(days: 8));
    await data((app) async => app.weekly = (uri: 'content://x', folder: 'Zálohy', last: last, failed: false));
    serveHidden(keys: Keys(), llm: llm);
    expect(await phone('work', 'backup'), isFalse);
    expect(Directory('${root.path}/cloud').listSync(), hasLength(1));
    final next = DateTime.fromMillisecondsSinceEpoch(told['backupAt']! as int);
    expect(next.difference(DateTime.now()).inHours, inInclusiveRange(7 * 24 - 1, 7 * 24));
    await phone('stop');
  });

  test('počas záznamu trasy záloha zostane na rade', () async {
    final last = DateTime.now().subtract(const Duration(days: 8));
    await data((app) async => app.weekly = (uri: 'content://x', folder: 'Zálohy', last: last, failed: false));
    state = 'RECORDING';
    serveHidden(keys: Keys(), llm: llm);
    await phone('work', 'backup');
    expect(Directory('${root.path}/cloud').listSync(), isEmpty);
    expect(DateTime.fromMillisecondsSinceEpoch(told['backupAt']! as int).isBefore(DateTime.now()), isTrue);
    await phone('stop');
  });

  test('zastavená záloha nie je neúspech a nenechá po sebe nič', () async {
    await data((app) async {
      Directory('${dir.path}/photos').createSync();
      final photo = Uint8List(4 << 20);
      for (var i = 0; i < 20; i++) {
        File('${dir.path}/photos/f$i.jpg').writeAsBytesSync(photo);
      }
      final last = DateTime.now().subtract(const Duration(days: 8));
      app.weekly = (uri: 'content://x', folder: 'Zálohy', last: last, failed: false);
      final running = app.backUpWeekly(DateTime.now());
      while (app.stopZip == null) {
        await Future<void>.delayed(const Duration(milliseconds: 1));
      }
      final since = Stopwatch()..start();
      app.stopWork();
      expect(await running, isNull);
      expect(since.elapsed, lessThan(const Duration(seconds: 2)));
      expect((app.weekly!.failed, app.weekly!.last!.day), (false, last.day));
    });
    expect(Directory('${root.path}/cloud').listSync(), isEmpty);
    expect(Directory('${dir.path}/zaloha').existsSync(), isFalse);
    expect(Directory('${dir.path}/tyzdenna').existsSync(), isFalse);
  });

  test('poškodená databáza prácu bez obrazovky len ukončí', () async {
    File('${dir.path}/${AppData.databaseFile}').writeAsStringSync('toto nie je databáza ' * 500);
    serveHidden(keys: Keys(), llm: llm);
    expect(await phone('work', 'meals'), isFalse);
    await phone('stop');
    expect(File('${dir.path}/${AppData.databaseFile}').readAsStringSync(), startsWith('toto nie je'));
  });
}
