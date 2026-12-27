import 'dart:convert';
import 'dart:io';

import 'package:befitting/day_map.dart';
import 'package:befitting_core/befitting_core.dart';
import 'package:flutter_test/flutter_test.dart';

final noon = DateTime.utc(2026, 12, 27, 11).millisecondsSinceEpoch;

/// Kilometer na sever za 10 minút.
Track walk(int start, {String? end = 'WALK', double toLat = 10.009}) => Track.parse(
  '$start$end',
  'S;$start;0;60\nP;$start;10.0;20.0;5;;\nP;${start + 600000};$toLat;20.0;5;;\n'
      '${end == null ? '' : 'E;${start + 600000};$end;still\n'}',
);

Track walkAt(double lon) => Track.parse(
  '$lon',
  'S;$noon;0;60\nP;$noon;10.0;$lon;5;;\nP;${noon + 600000};10.009;$lon;5;;\nE;${noon + 600000};WALK;still\n',
);

void main() {
  test('ťuknutie vyberie najbližšiu trasu, ďaleko od čiar žiadnu', () {
    final a = walk(noon), b = walkAt(20.01);
    expect(walkNear([a, b], 10.005, 20.0001, 30), a);
    expect(walkNear([a, b], 10.005, 20.0099, 30), b);
    expect(walkNear([a, b], 10.005, 20.005, 30), isNull);
    expect(walkNear([a, b], 10.02, 20.0, 30), isNull); // za koncom čiary
  });

  test('vybraná trasa sa kreslí navrch a ostatné vyblednú', () {
    final a = walk(noon), b = walkAt(20.01);
    final features = walksGeoJson([a, b], selected: a)['features'] as List;
    expect(features.first['properties']['opacity'], 0.35);
    expect(features.last['properties']['opacity'], 1);
    expect(features.last['geometry']['coordinates'], [20.0, 10.0]);
  });

  test('GeoJSON má najprv dĺžku, potom šírku', () {
    final features = walksGeoJson([walk(noon)])['features'] as List;
    expect(features[0]['geometry']['coordinates'], [
      [20.0, 10.0],
      [20.0, 10.009],
    ]);
    expect(features[1]['properties'], {'part': 'run', 'color': '#1f8f66', 'opacity': 1});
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
}
