import 'dart:io';

import 'package:befitting_core/befitting_core.dart';
import 'package:test/test.dart';

const h = 3600000;

void main() {
  late File file;
  setUp(() => file = File('${Directory.systemTemp.createTempSync('befitting').path}/diag.csv'));
  tearDown(() => file.parent.deleteSync(recursive: true));

  Future<BatteryReport> report(String text) {
    file.writeAsStringSync(text);
    return BatteryLog(file).load();
  }

  test('oddelí záznam od pokoja', () async {
    final r = await report(
      '0;state;IDLE still;80;0;0\n'
      '${10 * h};state;RECORDING confirmed;79;0;0\n'
      '${11 * h};track_end;WALK still;75;0;0\n'
      '${11 * h};state;IDLE still;75;0;0\n'
      '${25 * h};app_open;;74;0;0\n',
    );
    expect(r.activePercentPerHour, closeTo(4, 0.001));
    expect(r.idlePercentPerDay, closeTo(2, 0.001));
  });

  test('nabíjanie sa nepočíta', () async {
    final r = await report('0;state;IDLE x;50;0;0\n$h;app_open;;60;0;1\n${2 * h};app_open;;90;0;1\n');
    expect(r.idlePercentPerDay, isNull);
  });

  test('krátky čas výsledok nedá', () async {
    final r = await report('0;state;RECORDING x;50;0;0\n60000;state;IDLE x;49;0;0\n');
    expect(r.activePercentPerHour, isNull);
  });

  test('poškodený riadok preskočí, chýbajúci denník nevadí', () async {
    expect((await report('abc\n1;2\n\n')).activePercentPerHour, isNull);
    file.deleteSync();
    expect((await BatteryLog(file).load()).idlePercentPerDay, isNull);
  });

  test('druhé čítanie berie len nové riadky, aj keď posledný ešte nebol celý', () async {
    final first = '0;state;RECORDING x;80;0;0\n$h;app_open;;78;0;0\n';
    file.writeAsStringSync('$first${2 * h};app');
    final log = BatteryLog(file);
    expect((await log.load()).activePercentPerHour, closeTo(2, 0.001));
    // Kto by čítal začiatok znova, našiel by v ňom nezmysel.
    file.writeAsStringSync('${'x' * first.length}${2 * h};app_open;;72;0;0\n');
    expect((await log.load()).activePercentPerHour, closeTo(4, 0.001));
    expect((await log.load()).activePercentPerHour, closeTo(4, 0.001));
  });

  test('po odložení plného denníka sa začne odznova', () async {
    file.writeAsStringSync('0;state;RECORDING x;80;0;0\n$h;app_open;;78;0;0\n${2 * h};app_open;;70;0;0\n');
    final log = BatteryLog(file);
    await log.load();
    file.writeAsStringSync('0;state;RECORDING x;60;0;0\n$h;app_open;;59;0;0\n');
    expect((await log.load()).activePercentPerHour, closeTo(1, 0.001));
  });
}
