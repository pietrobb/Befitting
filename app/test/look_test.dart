import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:befitting/app_data.dart';
import 'package:befitting/cloche.dart';
import 'package:befitting/day_map.dart';
import 'package:befitting/design.dart';
import 'package:befitting/look.dart';
import 'package:befitting/main.dart';
import 'package:befitting/voice.dart';
import 'package:befitting_core/befitting_core.dart';
import 'package:befitting_core/database.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

class _NoKeys extends KeyStore {
  @override
  Future<String?> read(LlmProvider p) async => null;

  @override
  Future<String?> readFacts() async => null;
}

double contrast(Color a, Color b) {
  final (x, y) = (a.computeLuminance() + 0.05, b.computeLuminance() + 0.05);
  return max(x, y) / min(x, y);
}

void main() {
  late Directory dir;
  final calls = <MethodCall>[];

  AppData open() => AppData(
    dir,
    BefittingDb(NativeDatabase.memory()),
    Voice(File('assets/voices/komornik.json').readAsStringSync()),
    keys: _NoKeys(),
  );

  setUp(() {
    dir = Directory.systemTemp.createTempSync('befitting');
    calls.clear();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('befitting/tracking'),
      (call) async {
        calls.add(call);
        // Úvodná obrazovka ostane čakať, dáta netreba.
        return call.method == 'status' ? Completer<Object?>().future : null;
      },
    );
  });

  tearDown(() async {
    TestWidgetsFlutterBinding.instance.platformDispatcher.clearPlatformBrightnessTestValue();
    await useLook(null);
    dir.deleteSync(recursive: true);
  });

  void phone(Brightness b) => TestWidgetsFlutterBinding.instance.platformDispatcher.platformBrightnessTestValue = b;

  for (final dark in [false, true]) {
    test('text je čitateľný na každom podklade, ${dark ? 'tmavý' : 'svetlý'} vzhľad', () {
      Palette.look.value = dark;
      final backs = {
        'surface': Palette.surface,
        'tomatoPage': Palette.tomatoPage,
        'mintPage': Palette.mintPage,
        'mustardPage': Palette.mustardPage,
        'pinkPage': Palette.pinkPage,
        'skyPage': Palette.skyPage,
        'mustardSoft': Palette.mustardSoft,
        'tomatoTint': Palette.tomatoTint,
        'mustardTint': Palette.mustardTint,
        'mintTint': Palette.mintTint,
        'skyTint': Palette.skyTint,
        'field': Palette.field,
        'labelTint': Palette.labelTint,
        'tableTint': Palette.tableTint,
        'askedTint': Palette.askedTint,
      };
      for (final MapEntry(:key, :value) in backs.entries) {
        expect(contrast(Palette.ink, value), greaterThan(4.5), reason: key);
      }
      for (final accent in [Palette.tomato, Palette.mint, Palette.mustard, Palette.pink, Palette.sky]) {
        expect(contrast(Palette.onAccent, accent), greaterThan(4.5));
      }
      expect(contrast(Palette.onInk, Palette.ink), greaterThan(4.5));
      for (final color in [Colors.white, Palette.mustard]) {
        expect(contrast(color, Palette.panel), greaterThan(4.5));
        expect(contrast(color, Palette.bar), greaterThan(4.5));
      }
    });
  }

  test('bez voľby ide appka s telefónom, voľba má prednosť a pamätá sa', () async {
    phone(Brightness.dark);
    final app = open();
    await app.reload();
    expect((app.darkLook, Palette.dark), (null, true));

    await app.setLook(false);
    expect(Palette.dark, isFalse);
    phone(Brightness.light);
    phone(Brightness.dark);
    followPhone();
    expect(Palette.dark, isFalse);
    expect(calls.where((c) => c.method == 'look').map((c) => c.arguments), [null, false]);
    await app.db.close();

    final again = open();
    await again.reload();
    expect((again.darkLook, Palette.dark), (false, false));
    await again.setLook(null);
    expect(Palette.dark, isTrue);
    await again.db.close();
  });

  testWidgets('prepnutie telefónu prekreslí otvorenú obrazovku aj kreslené časti', (tester) async {
    await tester.pumpWidget(const BefittingApp());
    final cloche = Cloche(meals: const [500], goal: 2000, onGoal: () {});
    tester
        .state<NavigatorState>(find.byType(Navigator))
        .push(
          MaterialPageRoute<void>(
            builder: (_) => Scaffold(body: Center(child: cloche)),
          ),
        );
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    CustomPainter painter() => tester
        .widget<CustomPaint>(find.descendant(of: find.byType(Cloche), matching: find.byType(CustomPaint)))
        .painter!;
    final light = painter();
    expect(tester.widget<Text>(find.text('500')).style!.color, const Color(0xFF23112F));

    phone(Brightness.dark);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(tester.widget<Text>(find.text('500')).style!.color, Palette.ink);
    expect(Palette.ink, isNot(const Color(0xFF23112F)));
    expect(painter().shouldRepaint(light), isTrue);
    expect(Theme.of(tester.element(find.byType(Cloche))).brightness, Brightness.dark);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('tmavá mapa má vlastný uložený podklad', (tester) async {
    // Testovací HttpClient vracia vždy 400.
    await tester.runAsync(() async {
      File('${dir.path}/map_style.json').writeAsStringSync('{"version":8}');
      final light = MapBase.plain;
      Palette.look.value = true;
      expect(await MapBase(dir.path).style(), MapBase.plain);
      expect(MapBase.plain, isNot(light));
      File('${dir.path}/map_style_dark.json').writeAsStringSync('{"version":8,"name":"dark"}');
      expect(await MapBase(dir.path).style(), '{"version":8,"name":"dark"}');
    });
  });
}
