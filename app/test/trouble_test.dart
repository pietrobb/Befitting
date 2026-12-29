import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:befitting/app_data.dart';
import 'package:befitting/backup.dart';
import 'package:befitting/home_page.dart';
import 'package:befitting/tracking_page.dart';
import 'package:befitting/trouble_page.dart';
import 'package:befitting/voice.dart';
import 'package:befitting_core/befitting_core.dart';
import 'package:befitting_core/database.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

class NoKeys extends KeyStore {
  @override
  Future<String?> read(LlmProvider p) async => null;
  @override
  Future<String?> readFacts() async => null;
  @override
  Future<String?> readBackupPassword() async => null;
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  final pack = File('assets/voices/komornik.json').readAsStringSync();
  late Directory root;
  late Directory dir;
  late List<(String, Object?)> calls;
  String? picked;

  File db() => File('${dir.path}/befitting.db');
  List<String> aside() => [
    for (final f in dir.listSync())
      if (f.uri.pathSegments.last.startsWith('befitting-poskodena-')) f.path,
  ];
  void track(String id, int start) => File('${dir.path}/tracks/$id.track').writeAsStringSync(
    handTrack(
      start: DateTime.fromMillisecondsSinceEpoch(start),
      duration: const Duration(hours: 1),
      sport: Sport.walk,
      meters: 5000,
    ),
  );

  setUp(() {
    rootBundle.clear(); // Uložené čakanie z predošlého testu by sa nikdy neskončilo.
    root = Directory.systemTemp.createTempSync('befitting');
    dir = Directory('${root.path}/files');
    Directory('${dir.path}/tracks').createSync(recursive: true);
    File('${dir.path}/map_off').createSync();
    File('${dir.path}/settings.json').writeAsStringSync('{"language":"sk","askWeight":false}');
    db().writeAsStringSync('toto nie je databáza ' * 500);
    calls = [];
    picked = null;
    TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('befitting/tracking'),
      (call) async {
        calls.add((call.method, call.arguments));
        return switch (call.method) {
          'status' => {'state': 'IDLE', 'stepDays': <String, int>{}, 'tracksDir': '${dir.path}/tracks'},
          'exportDir' => (Directory('${root.path}/export')..createSync()).path,
          'openFile' => picked,
          _ => null,
        };
      },
    );
  });
  tearDown(() => root.deleteSync(recursive: true));

  Future<void> settle(WidgetTester tester, [Finder? until]) async {
    for (var i = 0; i < 600; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
      await tester.pump(const Duration(milliseconds: 60));
      if (i > 12 && (until == null || until.evaluate().isNotEmpty)) return;
    }
  }

  Future<void> start(WidgetTester tester) async {
    tester.view.physicalSize = const Size(360, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(home: HomePage(keys: NoKeys())));
    await settle(tester, find.byType(TroublePage));
    expect(find.byType(TroublePage), findsOneWidget);
  }

  Future<void> tap(WidgetTester tester, String label, [Finder? until]) async {
    await tester.tap(find.text(label).last);
    await settle(tester, until);
  }

  /// Appka po úspešnom otvorení, aj s načítanými trasami.
  Future<AppData> opened(WidgetTester tester) async {
    expect(find.byType(TroublePage), findsNothing);
    final app = tester.widget<TrackingPage>(find.byType(TrackingPage)).app;
    for (var i = 0; i < 20 && app.movement.status == null; i++) {
      await settle(tester);
    }
    await settle(tester);
    return app;
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await settle(tester);
    expect(tester.takeException(), isNull);
  }

  /// Záloha s jedným jedlom a trasou `stara`.
  Future<String> backup({int? schema}) async {
    final other = Directory('${root.path}/iny');
    Directory('${other.path}/tracks').createSync(recursive: true);
    final a = AppData(other, BefittingDb.file(File('${other.path}/x.db')), Voice(pack), keys: NoKeys());
    await a.db.addMeal(DateTime(2026, 5, 1, 12), text: 'chlieb');
    File('${other.path}/tracks/stara.track').writeAsStringSync('S;1000;0;0\nE;2000;INDOOR;still\n');
    a.askWeight = true;
    final file = File('${root.path}/zaloha.zip');
    await a.writeBackup(file);
    await a.db.close();
    if (schema != null) {
      final data = jsonDecode(
        utf8.decode(ZipDecoder().decodeBytes(file.readAsBytesSync()).findFile('befitting.json')!.content),
      );
      final changed = Archive()
        ..addFile(ArchiveFile.string('befitting.json', jsonEncode({...data as Map, 'schema': schema})));
      file.writeAsBytesSync(ZipEncoder().encodeBytes(changed));
    }
    return file.path;
  }

  testWidgets('poškodená databáza má hlásenie, súbor zostane a dá sa skúsiť znova', (tester) async {
    final before = db().readAsStringSync();
    await start(tester);
    expect(find.text('Dáta sa neotvorili'), findsOneWidget);
    await tap(tester, 'Skúsiť znova');
    expect(find.byType(TroublePage), findsOneWidget);
    expect(db().readAsStringSync(), before);
    db().deleteSync(); // Príčina pominula.
    await tap(tester, 'Skúsiť znova', find.byType(TrackingPage));
    await opened(tester);
    await close(tester);
  });

  testWidgets('obnova zo zálohy vráti jedlá, novšie trasy a nastavenia nechá a poškodený súbor odloží', (tester) async {
    final broken = db().readAsStringSync();
    track('nova', DateTime(2026, 6, 1, 9).millisecondsSinceEpoch);
    picked = await tester.runAsync(backup);
    await start(tester);
    await tap(tester, 'Obnoviť zo zálohy', find.text('Obnoviť'));
    expect(find.textContaining('jedlá 1'), findsOneWidget);
    await tap(tester, 'Obnoviť', find.byType(TrackingPage));
    final app = await opened(tester);
    expect((await tester.runAsync(app.db.counts))!.meals, 1);
    expect(app.movement.tracks.map((t) => t.id), ['nova', 'stara']);
    expect(app.askWeight, isFalse);
    expect(File(aside().single).readAsStringSync(), broken);
    await close(tester);
  });

  testWidgets('záloha z novšej verzie nič nepokazí', (tester) async {
    final broken = db().readAsStringSync();
    picked = await tester.runAsync(() => backup(schema: 999));
    await start(tester);
    await tap(tester, 'Obnoviť zo zálohy', find.text('Obnoviť'));
    await tap(tester, 'Obnoviť', find.byType(SnackBar));
    expect(find.text('Záloha je z novšej verzie appky.'), findsOneWidget);
    expect(db().readAsStringSync(), broken);
    expect(aside(), isEmpty);
    await close(tester);
  });

  testWidgets('podklady obsahujú chybu aj poškodený súbor', (tester) async {
    await start(tester);
    await tap(tester, 'Poslať podklady k chybe');
    for (var i = 0; i < 20 && !calls.any((c) => c.$1 == 'sendFile'); i++) {
      await settle(tester);
    }
    final sent = calls.lastWhere((c) => c.$1 == 'sendFile').$2 as String;
    final zip = ZipDecoder().decodeBytes(File(sent).readAsBytesSync());
    expect(zip.files.map((f) => f.name), ['chyba.txt', 'befitting.db']);
    expect(utf8.decode(zip.findFile('chyba.txt')!.content), contains('not a database'));
    await close(tester);
  });

  testWidgets('bez zálohy sa dá začať odznova, trasy zostanú', (tester) async {
    track('nova', DateTime(2026, 6, 1, 9).millisecondsSinceEpoch);
    await start(tester);
    await tap(tester, 'Začať odznova', find.byType(AlertDialog));
    await tap(tester, 'Začať odznova', find.byType(TrackingPage));
    final app = await opened(tester);
    expect((await tester.runAsync(app.db.counts))!, (meals: 0, tracks: 1, measures: 0, photos: 0));
    expect(aside(), hasLength(1));
    await close(tester);
  });
}
