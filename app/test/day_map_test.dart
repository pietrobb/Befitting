import 'dart:convert';
import 'dart:io';

import 'package:befitting/day_map.dart';
import 'package:befitting_core/befitting_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

final noon = DateTime.utc(2026, 12, 27, 11).millisecondsSinceEpoch;

/// Kilometer na sever za 10 minút.
Track walk(int start, {String? end = 'WALK', double toLat = 10.009}) => Track.parse(
  '$start$end',
  'S;$start;0;60\nP;$start;10.0;20.0;5;;\nP;${start + 600000};$toLat;20.0;5;;\n'
      '${end == null ? '' : 'E;${start + 600000};$end;still\n'}',
);

void main() {
  test('na mape sú len dnešné prechádzky, deň sa končí o 4:00', () {
    const hour = 3600000;
    final today = walk(noon);
    final night = walk(noon + 15 * hour); // 28. 12. o 3:00 miestneho času
    final tomorrow = walk(noon + 17 * hour);
    expect(walksOf([tomorrow, night, today], '2026-12-27'), [night, today]);
  });

  test('pohyb doma na mapu nepatrí ani počas záznamu (P12)', () {
    final indoor = walk(noon, end: 'INDOOR'), ask = walk(noon, end: 'ASK');
    final atHome = walk(noon, end: null, toLat: 10.0003), outside = walk(noon, end: null);
    expect(walksOf([indoor, ask, atHome, outside], '2026-12-27'), [outside]);
  });

  test('súhrn skloňuje a sčíta kilometre', () {
    expect(walksSummary([]), 'zatiaľ žiadna trasa vonku');
    expect(walksSummary([walk(noon)]), '1 trasa, 1,0 km');
    expect(walksSummary([walk(noon), walk(noon)]), '2 trasy, 2,0 km');
    expect(walksSummary([for (var i = 0; i < 5; i++) walk(noon)]), '5 trás, 5,0 km');
  });

  test('GeoJSON má najprv dĺžku, potom šírku', () {
    final features = walksGeoJson([walk(noon)])['features'] as List;
    expect(features[0]['geometry']['coordinates'], [
      [20.0, 10.0],
      [20.0, 10.009],
    ]);
    expect(features[1]['properties'], {'part': 'run', 'color': '#1f8f66'});
    expect(features.last['geometry'], {
      'type': 'Point',
      'coordinates': [20.0, 10.0],
    });
  });

  test('vypnutý podklad sa pamätá a nič nesťahuje', () async {
    final dir = Directory.systemTemp.createTempSync();
    addTearDown(() => dir.deleteSync(recursive: true));
    expect(MapBase(dir.path).enabled, isTrue);
    MapBase(dir.path).enabled = false;
    expect(MapBase(dir.path).enabled, isFalse);
    expect(await MapBase(dir.path).style(), MapBase.plain);
    expect(jsonDecode(MapBase.plain), isMap);
    MapBase(dir.path).enabled = true;
    expect(MapBase(dir.path).enabled, isTrue);
  });

  testWidgets('bez internetu ostane posledný podklad, inak jednofarebný (P11)', (tester) async {
    // Testovací HttpClient vracia vždy 400.
    await tester.runAsync(() async {
      final dir = Directory.systemTemp.createTempSync();
      expect(await MapBase(dir.path).style(), MapBase.plain);
      File('${dir.path}/map_style.json').writeAsStringSync('{"version":8}');
      expect(await MapBase(dir.path).style(), '{"version":8}');
      dir.deleteSync(recursive: true);
    });
  });

  testWidgets('riadok sa dá otvoriť, len keď je čo ukázať', (tester) async {
    var opened = 0;
    Widget row(List<Track> walks) => MaterialApp(
      home: Scaffold(body: WalksToday(walks, onTap: () => opened++)),
    );
    await tester.pumpWidget(row([]));
    await tester.tap(find.byType(WalksToday));
    expect(opened, 0);
    await tester.pumpWidget(row([walk(noon)]));
    await tester.tap(find.byType(WalksToday));
    expect(opened, 1);
  });
}
