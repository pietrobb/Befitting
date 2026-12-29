import 'dart:io';

import 'package:befitting/movement.dart';
import 'package:befitting/terrain.dart';
import 'package:befitting/track_view.dart';
import 'package:befitting_core/befitting_core.dart';
import 'package:befitting_core/database.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

String north({String end = 'E;1200000;WALK;still', bool pressure = false}) => [
  'S;0;0;60',
  for (var s = 0; s <= 1200; s += 5) ...[
    'P;${s * 1000};${48 + s * 1.4 / 111195};17.0;5;;1.4',
    if (pressure) 'B;${s * 1000};980.0',
  ],
  '$end\n',
].join('\n');

/// Dlaždica, na ktorej terén smerom na sever stúpa o 2 m na bod.
Uint8List tile() {
  final t = img.Image(width: 256, height: 256);
  for (final p in t) {
    final h = 32768 + 1000 - 2 * p.y;
    p.setRgb(h ~/ 256, h % 256, 0);
  }
  return img.encodePng(t);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory dir;
  final asked = <Uri>[];

  setUp(() {
    dir = Directory.systemTemp.createTempSync('befitting');
    Directory('${dir.path}/tracks').createSync();
    asked.clear();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('befitting/tracking'),
      (call) async => {'tracksDir': '${dir.path}/tracks'},
    );
  });
  tearDown(() => dir.deleteSync(recursive: true));

  File track(String id) => File('${dir.path}/tracks/$id.track');
  Terrain server([Object? failure]) => Terrain(
    download: (url) async {
      asked.add(url);
      if (failure != null) throw failure;
      return tile();
    },
  );
  Future<bool> fill(Terrain t) => t.fill('${dir.path}/tracks', [
    for (final f in Directory('${dir.path}/tracks').listSync().whereType<File>())
      Track.parse(f.uri.pathSegments.last.split('.').first, f.readAsStringSync()),
  ]);

  test('doplní len ukončenú trasu vonku bez barometra a druhýkrát už nič nesťahuje', () async {
    track('a').writeAsStringSync(north());
    track('b').writeAsStringSync(north(pressure: true));
    track('c').writeAsStringSync(north(end: ''));
    track('d').writeAsStringSync(north(end: 'E;1200000;INDOOR;still'));
    final before = {
      for (final id in ['b', 'c', 'd']) id: track(id).readAsStringSync(),
    };

    final t = server();
    expect(await fill(t), isTrue);
    expect(Track.parse('a', track('a').readAsStringSync()).climbing!.ascentM, greaterThan(50));
    expect({for (final id in before.keys) id: track(id).readAsStringSync()}, before);
    expect(asked.map((u) => u.path), everyElement(startsWith('/elevation-tiles-prod/terrarium/12/')));

    final first = asked.length;
    expect(await fill(t), isFalse);
    track('e').writeAsStringSync(north());
    expect(await fill(server()), isTrue);
    expect(asked, hasLength(first)); // Dlaždice už sú v telefóne.
  });

  test('s vypnutou mapou sa nič nesťahuje', () async {
    track('a').writeAsStringSync(north());
    File('${dir.path}/map_off').createSync();
    expect(await fill(server()), isFalse);
    expect(asked, isEmpty);
  });

  test('bez internetu trasa zostane, ako bola, a server sa hneď neskúša znova', () async {
    track('a').writeAsStringSync(north());
    final t = server(const SocketException('offline'));
    expect(await fill(t), isFalse);
    expect(await fill(t), isFalse);
    expect(asked, hasLength(1));
    expect(track('a').readAsStringSync(), north());
  });

  test('orezanie spravené počas sťahovania sa nestratí', () async {
    track('a').writeAsStringSync(north());
    final t = Terrain(
      download: (url) async {
        track('a').writeAsStringSync('${north()}T;0;600000\n');
        return tile();
      },
    );
    expect(await fill(t), isTrue);
    final after = Track.parse('a', track('a').readAsStringSync());
    expect((after.endMs, after.fromTerrain), (600000, true));
  });

  test('trasa orezaná na státie sa doplní raz a po vrátení celej má stúpanie', () async {
    final walked = north(end: '').trimRight();
    final stood = [for (var s = 1205; s <= 1400; s += 5) 'P;${s * 1000};${48 + 1200 * 1.4 / 111195};17.0;5;;0.0'];
    track('a').writeAsStringSync([walked, ...stood, 'E;1400000;WALK;still', 'T;1250000;1400000', ''].join('\n'));
    final t = server();
    expect(await fill(t), isTrue);
    final cut = Track.parse('a', track('a').readAsStringSync());
    expect((cut.outside, cut.climbing), (true, null));
    expect(await fill(t), isFalse);
    expect(cut.whole!.climbing!.ascentM, greaterThan(50));
  });

  test('po úplnom vymazaní počas sťahovania nezostane nič', () async {
    track('a').writeAsStringSync(north());
    final t = Terrain(
      download: (url) async {
        if (Directory('${dir.path}/tracks').existsSync()) Directory('${dir.path}/tracks').deleteSync(recursive: true);
        return tile();
      },
    );
    expect(await fill(t), isFalse);
    expect(dir.listSync(), isEmpty);
  });

  test('Pohyb výšky doplní sám a prepočíta energiu', () async {
    track('a').writeAsStringSync(north());
    final db = BefittingDb(NativeDatabase.memory());
    await db.setWeight(80, DateTime.now());
    final m = Movement(db, terrain: server());
    await m.refresh();
    final flat = m.energy[m.tracks.single]!;
    for (var i = 0; i < 100 && !m.tracks.single.fromTerrain; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 20));
    }
    expect(m.tracks.single.fromTerrain, isTrue);
    expect(m.energy[m.tracks.single], greaterThan(flat));
    await db.close();
  });

  testWidgets('odhad je na obrazovke označený', (tester) async {
    final path = Track.parse('a', north()).path;
    final t = Track.parse('a', withTerrain(north(), terrainAlong(path, (tile, x, y) => 1000 - 2.0 * y)));
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: TrackDetail(t, energyKcal: 100, onDelete: () {}, onDecide: (_) {}, onWeight: (_) {}),
          ),
        ),
      ),
    );
    expect(find.textContaining('≈ ', findRichText: true), findsWidgets);
    expect(find.textContaining('menej presný než barometer'), findsOneWidget);
    expect(find.textContaining('ráta ako po rovine'), findsNothing);
  });
}
