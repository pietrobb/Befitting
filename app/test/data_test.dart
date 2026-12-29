import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:befitting/ai_page.dart';
import 'package:befitting/app_data.dart';
import 'package:befitting/app_menu.dart';
import 'package:befitting/backup.dart';
import 'package:befitting/data_page.dart';
import 'package:befitting/design.dart';
import 'package:befitting/measures_page.dart';
import 'package:befitting/profile_page.dart';
import 'package:befitting/tracking.dart';
import 'package:befitting/tracking_page.dart';
import 'package:befitting/tracking_settings_page.dart';
import 'package:befitting/voice.dart';
import 'package:befitting_core/befitting_core.dart';
import 'package:befitting_core/database.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/foundation.dart' show debugDefaultTargetPlatformOverride;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

class MemoryKeys extends KeyStore {
  final keys = <LlmProvider, String>{LlmProvider.gemini: 'tajny-kluc', LlmProvider.openai: 'druhy-kluc'};

  @override
  Future<String?> read(LlmProvider p) async => keys[p];
  @override
  Future<void> write(LlmProvider p, String? key) async => key == null ? keys.remove(p) : keys[p] = key;

  String? password;
  @override
  Future<String?> readBackupPassword() async => password;
  @override
  Future<void> writeBackupPassword(String? password) async => this.password = password;
  @override
  Future<String?> readFacts() async => facts;
  @override
  Future<void> writeFacts(String? account) async => facts = account;
  String? facts;

  @override
  Future<void> clear() async => keys.clear();
}

/// Súbor, pri ktorého zápise appka spadne na polceste.
class DyingFile implements File {
  DyingFile(this._real);

  final File _real;

  @override
  String get path => _real.path;

  @override
  void writeAsStringSync(
    String contents, {
    FileMode mode = FileMode.write,
    Encoding encoding = utf8,
    bool flush = false,
  }) {
    _real.writeAsStringSync(contents.substring(0, contents.length ~/ 2));
    throw const FileSystemException('koniec');
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError('${invocation.memberName}');
}

/// Celá databáza naraz v tvare zálohy verzie 1, akú robili staršie appky.
extension WholeDump on BefittingDb {
  Future<Map<String, Object?>> dump() async {
    final tables = <String, Map<String, Object?>>{
      for (final t in allTables)
        t.actualTableName: {
          'columns': [for (final c in t.$columns) c.name],
          'rows': <Object?>[],
        },
    };
    await dumpParts((p) => (tables[p['table']]!['rows']! as List).addAll(p['rows']! as List));
    return {'format': 1, 'schema': schemaVersion, 'tables': tables};
  }
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  TestWidgetsFlutterBinding.ensureInitialized();
  final pack = File('assets/voices/komornik.json').readAsStringSync();
  final start = DateTime.utc(2026, 5, 1, 8).millisecondsSinceEpoch;

  late Directory root;
  late AppData app;
  late Map<String, Object?> status;
  late List<(String, Object?)> calls;
  String? picked;

  /// Vybraný priečinok na týždennú zálohu, `null` = zapisovať sa nedá.
  Directory? folder;

  AppData open(String name) {
    final dir = Directory('${root.path}/$name');
    Directory('${dir.path}/tracks').createSync(recursive: true);
    return AppData(dir, BefittingDb(NativeDatabase.memory()), Voice(pack), keys: MemoryKeys());
  }

  void use(AppData a) => status = {
    for (final k in ['enabled', 'serviceRunning', 'location', 'background', 'activity', 'notifications']) k: true,
    for (final k in ['battery', 'gpsOn', 'stepCounter', 'barometer']) k: true,
    'state': 'IDLE',
    'stepDays': <String, int>{},
    'tracksDir': '${a.dir.path}/tracks',
  };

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
    root = Directory.systemTemp.createTempSync('befitting');
    app = open('stary');
    use(app);
    calls = [];
    picked = null;
    folder = Directory('${root.path}/cloud')..createSync();
    await app.loadKey();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('befitting/tracking'),
      (call) async {
        if (call.method != 'status') calls.add((call.method, call.arguments));
        return switch (call.method) {
          'status' => status,
          'exportDir' => (Directory('${root.path}/export')..createSync()).path,
          'saveFile' => call.arguments,
          'openFile' => picked,
          'pickFolder' => {'uri': 'content://x', 'name': 'Zálohy'},
          'saveToFolder' =>
            folder == null
                ? throw PlatformException(code: 'folder')
                : File(
                    call.arguments['path'] as String,
                  ).copySync('${folder!.path}/${(call.arguments['path'] as String).split('/').last}').path,
          _ => null,
        };
      },
    );
  });

  tearDown(() async {
    await app.db.close();
    root.deleteSync(recursive: true);
  });

  /// Jedlo s fotkou, váha, trasa, nastavenia a pes.
  Future<void> fill(AppData a) async {
    Directory('${a.dir.path}/photos').createSync();
    File('${a.dir.path}/photos/jedlo-1.jpg').writeAsBytesSync([1, 2, 3]);
    File('${a.dir.path}/tracks/$start.track').writeAsStringSync(
      [
        'S;$start;0;120',
        for (var s = 0; s <= 1200; s += 5) 'P;${start + s * 1000};${10 + s * 1.4 / 111194.93};20.0;5;;1.4',
        for (var s = 0; s < 1200; s += 5) 'K;${start + s * 1000};9',
        'E;${start + 1200000};WALK;still',
      ].join('\n'),
    );
    final at = DateTime(2026, 5, 1, 12);
    await a.db.setWeight(98.4, at);
    await a.db.addMeal(at, text: 'chlieb', photoPaths: [('photos/jedlo-1.jpg', PhotoKind.plate)]);
    a.askWeight = false;
    a.voice.hasDog = true;
    a.saveVoice();
    await a.movement.refresh();
  }

  test('záloha prenesie všetko do novej appky, len kľúč nie (T13)', () async {
    await fill(app);
    final file = File('${root.path}/zaloha.zip');
    await app.writeBackup(file);
    final zip = ZipDecoder().decodeBytes(file.readAsBytesSync());
    expect(zip.files.map((f) => f.name).toSet(), {
      'befitting.json',
      'settings.json',
      'voice.json',
      'tracks/$start.track',
      'photos/jedlo-1.jpg',
      // Profil, jedlo, fotka, váha, trasa a jej body, história.
      for (final f in zip.files)
        if (f.name.startsWith('db/')) f.name,
    });
    expect(zip.files.where((f) => f.name.startsWith('db/')), isNotEmpty);
    for (final f in zip.files) {
      expect(latin1.decode(f.content), isNot(contains('-kluc')));
    }

    final fresh = open('novy');
    use(fresh);
    final b = await readBackup(file.path);
    expect((b.meals, b.tracks, b.measures), (1, 1, 1));
    await fresh.restore(b);
    expect(await fresh.db.counts(), await app.db.counts());
    expect(await fresh.db.csvFiles(app.today), await app.db.csvFiles(app.today));
    expect(fresh.movement.tracks.single.distanceM, app.movement.tracks.single.distanceM);
    expect(File('${fresh.dir.path}/photos/jedlo-1.jpg').readAsBytesSync(), [1, 2, 3]);
    expect((fresh.askWeight, fresh.voice.hasDog, fresh.hasAi), (false, true, true));
    await fresh.db.close();
  });

  group('zmazaná trasa', () {
    List<String> files(AppData a) => [
      for (final f in Directory('${a.dir.path}/tracks').listSync()) f.uri.pathSegments.last,
    ];

    test('zostane 30 dní v koši aj so súborom a prenesie ju aj záloha', () async {
      await fill(app);
      final original = File('${app.dir.path}/tracks/$start.track').readAsStringSync();
      await app.movement.delete(app.movement.tracks.single);
      expect(app.movement.tracks, isEmpty);
      expect((await app.db.counts()).tracks, 0);
      expect(files(app), [matches(RegExp('^$start\\.\\d+\\.trash\$'))]);
      expect(File('${app.dir.path}/tracks/${files(app).single}').readAsStringSync(), original);
      expect(calls.map((c) => c.$1), isNot(contains('delete')), reason: 'telefón by súbor zmazal natrvalo');

      final fresh = open('novy');
      use(fresh);
      await fresh.restore(await readBackup((await _backupOf(app, root)).path));
      expect(files(fresh), files(app));
      expect(fresh.movement.tracks, isEmpty);
      await fresh.db.close();
    });

    test('z koša sa vráti aj so súborom, energiou a bodmi', () async {
      await fill(app);
      final before = await app.db.csvFiles(app.today);
      final points = (await app.db.select(app.db.trackPoints).get()).length;
      await app.movement.delete(app.movement.tracks.single);
      final (:track, :at) = (await Tracking.trashed('${app.dir.path}/tracks')).single;
      await app.movement.restore(track, at);
      expect(files(app), ['$start.track']);
      expect(app.movement.tracks.single.distanceM, track.distanceM);
      expect(await app.db.csvFiles(app.today), before);
      expect((await app.db.select(app.db.trackPoints).get()).length, points);
      expect(await Tracking.trashed('${app.dir.path}/tracks'), isEmpty);
    });

    test('po 30 dňoch zmizne záznam aj súbor naraz', () async {
      for (final (days, left) in [(29, 1), (31, 0)]) {
        final dir = Directory('${root.path}/kos$days');
        Directory('${dir.path}/tracks').createSync(recursive: true);
        final db = BefittingDb.file(File('${dir.path}/${AppData.databaseFile}'));
        final old = AppData(dir, db, Voice(pack), keys: MemoryKeys());
        use(old);
        await fill(old);
        final deleted = DateTime.now().subtract(Duration(days: days));
        await db.trashTrack('$start', deleted);
        await Tracking.trash('${dir.path}/tracks', '$start', deleted);
        await db.close();

        final opened = await AppData.open(TrackingStatus(status), keys: MemoryKeys());
        expect(await opened.db.select(opened.db.activities).get(), hasLength(left), reason: '$days dní');
        expect(files(opened), hasLength(left), reason: '$days dní');
        await opened.db.close();
      }
    });
  });

  test('na iPhone sa kľúče po novej inštalácii zmažú, po poškodenej databáze nie', () async {
    for (final (platform, file, left) in [
      (TargetPlatform.iOS, null, 0),
      (TargetPlatform.iOS, 'befitting-poskodena-1.db', 2),
      (TargetPlatform.android, null, 2),
    ]) {
      final dir = Directory('${root.path}/kluce-${platform.name}-$file');
      final tracks = Directory('${dir.path}/tracks')..createSync(recursive: true);
      if (file != null) File('${dir.path}/$file').writeAsStringSync('x');
      final keys = MemoryKeys();
      debugDefaultTargetPlatformOverride = platform;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      Future<void> start() async =>
          (await AppData.open(TrackingStatus({...status, 'tracksDir': tracks.path}), keys: keys)).db.close();
      await start();
      expect(keys.keys, hasLength(left), reason: '${platform.name}, $file');
      await keys.write(LlmProvider.anthropic, 'novy');
      await start();
      expect(keys.keys, hasLength(left + 1), reason: 'ďalší štart kľúče nechá');
    }
  });

  test('obnova sa dá vrátiť', () async {
    final empty = File('${root.path}/prazdna.zip');
    await app.writeBackup(empty);
    await fill(app);
    final before = await app.db.dump();
    await app.restore(await readBackup(empty.path));
    expect((await app.db.counts()).meals, 0);
    expect(app.movement.tracks, isEmpty);
    expect((app.askWeight, app.voice.hasDog), (true, false));
    expect(app.canUndoRestore, isTrue);
    await app.undoRestore();
    expect(await app.db.dump(), before);
    expect(app.movement.tracks, hasLength(1));
    expect(File('${app.dir.path}/photos/jedlo-1.jpg').existsSync(), isTrue);
    expect((app.askWeight, app.voice.hasDog, app.canUndoRestore), (false, true, false));
  });

  test('pád uprostred zápisu nestratí nastavenia ani pamäť hlások', () async {
    app.askWeight = false;
    app.voice.hasDog = true;
    app.saveVoice();
    IOOverrides.runZoned(() {
      expect(() => app.weighReminder = 480, throwsA(isA<FileSystemException>()));
      expect(app.saveVoice, throwsA(isA<FileSystemException>()));
    }, createFile: (path) => DyingFile(Zone.root.run(() => File(path))));
    await app.reload();
    expect((app.askWeight, app.weighReminder, app.voice.hasDog), (false, null, true));
    app.weighReminder = 480;
    await app.reload();
    expect((app.askWeight, app.weighReminder), (false, 480));
  });

  test('heslo zálohu naozaj zamkne', () async {
    await fill(app);
    final file = File('${root.path}/zaloha.zip');
    await app.writeBackup(file, password: 'žabacie nohy');
    expect(latin1.decode(file.readAsBytesSync()), isNot(contains('chlieb')));
    await expectLater(readBackup(file.path), throwsA(isA<WrongPassword>()));
    await expectLater(readBackup(file.path, password: 'iné'), throwsA(isA<WrongPassword>()));
    expect((await readBackup(file.path, password: 'žabacie nohy')).meals, 1);
  });

  test('cudzí alebo poškodený súbor sa odmietne, cudzia cesta sa nezapíše', () async {
    final file = File('${root.path}/x.zip')..writeAsStringSync('toto nie je zip');
    await expectLater(readBackup(file.path), throwsFormatException);
    file.writeAsBytesSync(ZipEncoder().encodeBytes(Archive()..addFile(ArchiveFile.string('a.txt', 'a'))));
    await expectLater(readBackup(file.path), throwsFormatException);
    final data = jsonEncode(await app.db.dump());
    file.writeAsBytesSync(
      ZipEncoder().encodeBytes(
        Archive()
          ..addFile(ArchiveFile.string('befitting.json', data))
          ..addFile(ArchiveFile.string('tracks/../../utok.track', 'x'))
          ..addFile(ArchiveFile.string('befitting.db', 'x')),
      ),
    );
    await app.restore(await readBackup(file.path));
    expect(root.listSync(recursive: true).where((f) => f.path.contains('utok')), isEmpty);
    expect(app.dir.listSync().whereType<File>().map((f) => f.uri.pathSegments.last), ['pred-obnovou.zip']);
  });

  for (final password in [null, 'abc']) {
    test('záloha zo staršej appky ${password == null ? 'bez hesla' : 's heslom'} sa obnoví', () async {
      await fill(app);
      final old = Archive()
        ..addFile(
          ArchiveFile.string(
            'befitting.json',
            jsonEncode({'app': 'befitting', 'created': start, ...await app.db.dump()}),
          ),
        );
      for (final name in ['settings.json', 'voice.json', 'tracks/$start.track', 'photos/jedlo-1.jpg']) {
        old.addFile(ArchiveFile.bytes(name, File('${app.dir.path}/$name').readAsBytesSync()));
      }
      final file = File('${root.path}/stara.zip')..writeAsBytesSync(ZipEncoder(password: password).encodeBytes(old));

      final fresh = open('novy');
      use(fresh);
      final b = await readBackup(file.path, password: password);
      expect((b.meals, b.tracks, b.measures, b.created.millisecondsSinceEpoch), (1, 1, 1, start));
      await fresh.restore(b);
      expect(await fresh.db.dump(), await app.db.dump());
      expect(fresh.movement.tracks.single.distanceM, app.movement.tracks.single.distanceM);
      expect(File('${fresh.dir.path}/photos/jedlo-1.jpg').readAsBytesSync(), [1, 2, 3]);
      expect(fresh.askWeight, isFalse);
      await fresh.db.close();
    });
  }

  test('poškodená fotka v zálohe obnovu zastaví skôr, než sa niečo zmení', () async {
    await fill(app);
    File('${app.dir.path}/photos/jedlo-1.jpg').writeAsStringSync('fotka' * 1000);
    final file = await _backupOf(app, root);
    final bytes = file.readAsBytesSync();
    final at = latin1.decode(bytes).indexOf('fotkafotka') + 2000;
    bytes[at] ^= 0xff;
    file.writeAsBytesSync(bytes);
    final before = await app.db.dump();
    await expectLater(app.restore(await readBackup(file.path)), throwsFormatException);
    expect(await app.db.dump(), before);
    expect(File('${app.dir.path}/photos/jedlo-1.jpg').lengthSync(), 5000);
    expect(app.movement.tracks, hasLength(1));
    expect(app.canUndoRestore, isFalse, reason: 'nie je čo vracať');
    expect(app.dir.listSync().whereType<Directory>().map((d) => d.uri.pathSegments.reversed.elementAt(1)).toSet(), {
      'tracks',
      'photos',
    });
  });

  group('týždenná záloha', () {
    final monday = DateTime(2026, 5, 4, 8);
    List<String> saved() => [for (final f in folder!.listSync()) f.uri.pathSegments.last]..sort();
    Future<bool?> run(DateTime at) {
      app.weeklyTried = null;
      return app.backUpWeekly(at);
    }

    test('zapnutie spraví prvú hneď, ďalšia príde o týždeň a otvorí ju len heslo', () async {
      await fill(app);
      expect(await app.backUpWeekly(monday), isNull, reason: 'vypnutá nič nerobí');
      expect(await app.startWeekly(uri: 'content://x', folder: 'Zálohy', password: 'abc'), isTrue);
      expect(saved(), hasLength(1));
      await expectLater(readBackup('${folder!.path}/${saved().single}'), throwsA(isA<WrongPassword>()));
      expect((await readBackup('${folder!.path}/${saved().single}', password: 'abc')).meals, 1);

      final last = app.weekly!.last!;
      expect(await run(last.add(const Duration(days: 6))), isNull);
      expect(await run(last.add(const Duration(days: 7))), isTrue);
      expect(saved(), hasLength(2));
      expect(Directory('${app.dir.path}/tyzdenna').existsSync(), isFalse, reason: 'kópia v appke nezostane');
      expect(File('${app.dir.path}/settings.json').readAsStringSync(), isNot(contains('abc')));
    });

    test('zmiznutý priečinok sa prizná a skúša sa znova, nie však dookola', () async {
      await app.startWeekly(uri: 'content://x', folder: 'Zálohy', password: 'abc');
      final last = app.weekly!.last!;
      final gone = folder;
      folder = null;
      final next = last.add(const Duration(days: 8));
      expect(await run(next), isFalse);
      expect((app.weekly!.failed, app.weekly!.last), (true, last));
      expect(app.backupDue, next.add(const Duration(hours: 6)));
      expect(await app.backUpWeekly(next.add(const Duration(minutes: 5))), isNull);
      folder = gone;
      expect(await app.backUpWeekly(next.add(const Duration(hours: 7))), isTrue);
      expect(app.weekly!.failed, isFalse);
      expect(app.backupDue, app.weekly!.last!.add(const Duration(days: 7)));
    });

    test('bez hesla sa nechránená záloha nikam nepošle a počas záznamu sa počká', () async {
      await app.startWeekly(uri: 'content://x', folder: 'Zálohy', password: 'abc');
      final next = app.weekly!.last!.add(const Duration(days: 8));
      status['state'] = 'RECORDING';
      expect(await run(next), isNull);
      expect(app.weekly!.failed, isFalse);
      status['state'] = 'IDLE';
      (app.keys as MemoryKeys).password = null;
      expect(await run(next), isFalse);
      expect(saved(), hasLength(1));
      await app.stopWeekly();
      expect(app.weekly, isNull);
    });
  });

  test('zmazanie nenechá nič, ani kľúče', () async {
    await fill(app);
    await app.restore(await readBackup((await _backupOf(app, root)).path));
    // Zdieľané z inej appky, rozpísané jedlo, výrobky na odoslanie, zvyšky po páde a mapa miest, kde sa chodilo.
    for (final name in [
      'inbox/1798355400000/text.txt',
      'inbox/1798355400000/0.img',
      'inbox/1798355500000.part/0.img',
      'draft/meal.json',
      'outbox/3017620422003/front.jpg',
      'zaloha/db/00000.json',
      'obnova/photos/jedlo-1.jpg',
      'tyzdenna/befitting-tyzdenna.zip',
      'tracks/$start.$start.trash',
      'settings.json.tmp',
      'pred-obnovou.zip.part',
      'befitting-poskodena-1.db',
      'map_style.json',
      'mbgl-offline.db',
    ]) {
      File('${app.dir.path}/$name')
        ..createSync(recursive: true)
        ..writeAsStringSync('súkromné');
    }
    await app.wipe();
    expect(await app.db.counts(), (meals: 0, tracks: 0, measures: 0, photos: 0));
    expect((app.keys as MemoryKeys).keys, isEmpty);
    expect((app.hasAi, app.askWeight, app.canUndoRestore), (false, true, false));
    expect(calls.map((c) => c.$1), contains('forgetSteps'));
    expect(app.dir.listSync(recursive: true).map((f) => f.path), isEmpty);
  });

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 15; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
      await tester.pump(const Duration(milliseconds: 60));
    }
  }

  Future<void> show(WidgetTester tester, Widget page, {double height = 1400}) async {
    tester.view.physicalSize = Size(320, height);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(theme: befittingTheme(), home: page));
    await settle(tester);
  }

  testWidgets('menu s tromi bodkami otvorí každú obrazovku', (tester) async {
    await show(tester, Scaffold(appBar: AppBar(actions: [AppMenu(app)])), height: 640);
    for (final (label, page) in [
      ('Moje údaje a ciele', ProfilePage),
      ('AI a kľúč', AiPage),
      ('Sledovanie pohybu', TrackingSettingsPage),
      ('Dáta a zálohy', DataPage),
    ]) {
      await tester.tap(find.byTooltip('Menu'));
      await settle(tester);
      await tester.tap(find.text(label));
      await settle(tester);
      expect(find.byType(page), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pageBack();
      await settle(tester);
    }
  });

  testWidgets('vypnuté sledovanie sa dá zapnúť rovno z Pohybu', (tester) async {
    status['enabled'] = false;
    await show(tester, TrackingPage(app));
    await tester.tap(find.text('Zapnúť automatické sledovanie'));
    await settle(tester);
    expect(calls.map((c) => '$c'), contains('(setEnabled, true)'));
    await tester.pumpWidget(const SizedBox());
    await settle(tester);
  });

  testWidgets('preklep v týždeň starej váhe sa opraví, zmazaná sa dá vrátiť, staršia je len na pozretie', (
    tester,
  ) async {
    DateTime ago(int days) => DateTime(app.today.year, app.today.month, app.today.day - days, 7);
    await tester.runAsync(() async {
      await app.db.setWeight(984 / 10, ago(8));
      await app.db.setWeight(89, ago(7));
    });
    await show(tester, MeasuresPage(app), height: 640);
    expect(find.text('98,4 kg'), findsOneWidget);
    expect(find.byTooltip('Zmazať'), findsOneWidget);
    await tester.tap(find.text(fullDate(ago(8))));
    await settle(tester);
    expect(find.byType(TextField), findsNothing);
    await tester.tap(find.text(fullDate(ago(7))));
    await settle(tester);
    await tester.enterText(find.byType(TextField), '98');
    await tester.pump();
    await tester.tap(find.text('Uložiť'));
    await settle(tester);
    expect(find.text('98,0 kg'), findsOneWidget);
    await tester.tap(find.byTooltip('Zmazať').first);
    await settle(tester);
    expect(find.text('98,0 kg'), findsNothing);
    await tester.tap(find.text('Vrátiť'));
    await settle(tester);
    expect(find.text('98,0 kg'), findsOneWidget);
    await tester.tap(find.text('Pás'));
    await settle(tester);
    expect(find.text('Zatiaľ žiadne meranie.'), findsOneWidget);
  });

  testWidgets('export pripraví súbor a uloží ho, GPX domov neprezradí', (tester) async {
    await tester.runAsync(() => fill(app));
    await show(tester, DataPage(app));
    expect(find.textContaining('Jedlá 1, fotky 1, trasy a pohyb 1, merania 1.'), findsOneWidget);
    await tester.tap(find.text('Trasy pre mapy (GPX)'));
    await settle(tester);
    await tester.tap(find.text('Uložiť'));
    await settle(tester);
    final path = calls.lastWhere((c) => c.$1 == 'saveFile').$2 as String;
    // S časom sa dva exporty v jeden deň v Súboroch nezrazia.
    expect(path, matches(RegExp(r'befitting-trasy-\d{4}-\d\d-\d\d-\d{4}\.gpx$')));
    final saved = File(path).readAsStringSync();
    expect(saved, contains('<trkpt'));
    expect(saved, isNot(contains('lat="10.0"')));

    await tester.tap(find.text('Tabuľky pre Excel (CSV)'));
    await settle(tester);
    await tester.tap(find.text('Poslať'));
    await settle(tester);
    final csv = ZipDecoder().decodeBytes(File(calls.last.$2 as String).readAsBytesSync());
    expect((calls.last.$1, csv.files.length), ('sendFile', 5));
    expect(tester.takeException(), isNull);
  });

  testWidgets('týždenná záloha sa zapne s heslom a vypne', (tester) async {
    await show(tester, DataPage(app));
    await tester.tap(find.text('Automaticky každý týždeň'));
    await settle(tester);
    expect(find.textContaining('Zabudnuté heslo sa nedá obnoviť'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'abc');
    await tester.pump();
    await tester.tap(find.text('Vybrať priečinok'));
    for (var i = 0; i < 10 && find.byType(SnackBar).evaluate().isEmpty; i++) {
      await settle(tester);
    }
    expect(find.text('Prvá záloha je v priečinku „Zálohy“.'), findsOneWidget);
    expect(find.textContaining('Priečinok „Zálohy“, naposledy'), findsOneWidget);
    await tester.tap(find.text('Automaticky každý týždeň'));
    await settle(tester);
    await tester.tap(find.text('Vypnúť'));
    await settle(tester);
    expect(app.weekly, isNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets('počas záznamu sa neobnovuje ani nemaže', (tester) async {
    await tester.runAsync(() => fill(app));
    status['state'] = 'RECORDING';
    await show(tester, DataPage(app));
    for (final action in ['Obnoviť zo zálohy', 'Zmazať všetky dáta']) {
      await tester.tap(find.text(action));
      await settle(tester);
      expect(find.textContaining('Práve sa zaznamenáva'), findsOneWidget);
    }
    expect(find.byType(AlertDialog), findsNothing);
    expect(calls, isEmpty);
  });

  testWidgets('obnova cez obrazovku: heslo, súhlas, výsledok', (tester) async {
    await tester.runAsync(() async {
      await fill(app);
      picked = '${root.path}/z.zip';
      await app.writeBackup(File(picked!), password: 'abc');
      await app.db.clear();
    });
    await show(tester, DataPage(app));
    await tester.tap(find.text('Obnoviť zo zálohy'));
    await settle(tester);
    await tester.enterText(find.byType(TextField), 'zle');
    await tester.pump();
    await tester.tap(find.text('Otvoriť'));
    await settle(tester);
    expect(find.textContaining('Heslo nesedí'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'abc');
    await tester.pump();
    await tester.tap(find.text('Otvoriť'));
    await settle(tester);
    expect(find.textContaining('jedlá 1, trasy 1, merania 1'), findsOneWidget);
    await tester.tap(find.text('Obnoviť'));
    // Záloha doterajšieho stavu, databáza a súbory trvajú dlhšie než bežná obrazovka.
    for (var i = 0; i < 10 && find.byType(SnackBar).evaluate().isEmpty; i++) {
      await settle(tester);
    }
    expect(find.text('Záloha je obnovená.'), findsOneWidget);
    expect(find.text('Vrátiť stav pred obnovou'), findsOneWidget);
    expect((await tester.runAsync(app.db.counts))!.meals, 1);
    expect(tester.takeException(), isNull);
  });
}

Future<File> _backupOf(AppData app, Directory root) async {
  final f = File('${root.path}/b.zip');
  await app.writeBackup(f);
  return f;
}
