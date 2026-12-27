import 'package:befitting_core/befitting_core.dart';
import 'package:test/test.dart';

/// Body na sever od vymysleného miesta, vzdialené [stepM] metrov.
String points(int n, double stepM, {int from = 0, double acc = 5}) => [
  for (var i = 0; i < n; i++) 'P;${1000 + (from + i) * 5000};${10 + (from + i) * stepM / 111194.93};20.0;$acc;;',
].join('\n');

void main() {
  test('prečíta hlavičku, kroky a koniec', () {
    final t = Track.parse('x', 'V;1\nS;1000;1;60\nK;5000;7\nK;9000;5\nE;61000;WALK;user\n');
    expect(t.manual, isTrue);
    expect(t.utcOffset, const Duration(minutes: 60));
    expect(t.steps, 12);
    expect(t.duration, const Duration(minutes: 1));
    expect(t.kind, TrackKind.walk);
    expect(t.endReason, 'user');
  });

  test('súbor bez hlavičky nie je trasa', () {
    expect(() => Track.parse('x', 'V;1\n'), throwsFormatException);
  });

  test('useknutý a neznámy riadok preskočí', () {
    final t = Track.parse('x', 'V;1\nS;1000;0;0\nP;2000;10.0;2\nQ;1\n\nK;3000;4\n');
    expect(t.points, isEmpty);
    expect(t.steps, 4);
    expect(t.kind, isNull, reason: 'ešte neuzavretá trasa');
  });

  test('vzdialenosť rovnej trasy', () {
    final t = Track.parse('x', 'S;1000;0;0\n${points(101, 7)}\nE;600000;WALK;still\n');
    expect(t.distanceM, closeTo(700, 1));
  });

  test('body horšie ako 30 m sa do vzdialenosti nerátajú', () {
    final t = Track.parse(
      'x',
      'S;1000;0;0\n${points(11, 10)}\nP;60000;10.5;20.0;31.0;;\n${points(10, 10, from: 12)}\n',
    );
    expect(t.distanceM, closeTo(210, 1));
  });

  test('chvenie GPS na mieste nevyrobí vzdialenosť', () {
    final jitter = [
      for (var i = 0; i < 200; i++) 'P;${1000 + i * 5000};${10 + (i.isEven ? 1 : -1) * 3 / 111194.93};20.0;8.0;;',
    ].join('\n');
    expect(Track.parse('x', 'S;1000;0;0\n$jitter\n').distanceM, lessThan(10));
  });

  test('skok GPS s dobrou presnosťou nepridá metre', () {
    final jump = [for (var i = 11; i < 13; i++) 'P;${1000 + i * 5000};10.01;20.0;5.0;;'].join('\n');
    final t = Track.parse('x', 'S;1000;0;0\n${points(11, 7)}\n$jump\n${points(11, 7, from: 13)}\n');
    expect(t.distanceM, closeTo(161, 1));
  });

  test('po dlhšom výpadku GPS sa priama vzdialenosť započíta', () {
    final t = Track.parse('x', 'S;1000;0;0\n${points(11, 7)}\n${points(11, 7, from: 100)}\n');
    expect(t.distanceM, closeTo(770, 1));
  });

  test('body, tlak a kroky po konci trasy sa ignorujú', () {
    final t = Track.parse(
      'x',
      'S;1000;0;0\n${points(11, 10)}\nP;90000;11.0;20.0;5.0;;\nB;90000;900.0\nK;90000;50\nE;60000;WALK;vehicle\n',
    );
    expect(t.distanceM, closeTo(100, 1));
    expect(t.pressures, isEmpty);
    expect(t.steps, 0);
  });

  test('bez barometra nie je stúpanie', () {
    expect(Track.parse('x', 'S;1000;0;0\n${points(11, 10)}\n').climbing, isNull);
  });
}
