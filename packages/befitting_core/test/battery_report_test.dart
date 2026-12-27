import 'package:befitting_core/befitting_core.dart';
import 'package:test/test.dart';

const h = 3600000;

void main() {
  test('oddelí záznam od pokoja', () {
    final r = BatteryReport.parse(
      '0;state;IDLE still;80;0;0\n'
      '${10 * h};state;RECORDING confirmed;79;0;0\n'
      '${11 * h};track_end;WALK still;75;0;0\n'
      '${11 * h};state;IDLE still;75;0;0\n'
      '${25 * h};app_open;;74;0;0\n',
    );
    expect(r.activePercentPerHour, closeTo(4, 0.001));
    expect(r.idlePercentPerDay, closeTo(2, 0.001));
  });

  test('nabíjanie sa nepočíta', () {
    final r = BatteryReport.parse('0;state;IDLE x;50;0;0\n$h;app_open;;60;0;1\n${2 * h};app_open;;90;0;1\n');
    expect(r.idlePercentPerDay, isNull);
  });

  test('krátky čas výsledok nedá', () {
    final r = BatteryReport.parse('0;state;RECORDING x;50;0;0\n60000;state;IDLE x;49;0;0\n');
    expect(r.activePercentPerHour, isNull);
  });

  test('poškodený riadok preskočí', () {
    expect(BatteryReport.parse('abc\n1;2\n\n').activePercentPerHour, isNull);
  });
}
