import 'package:befitting_core/befitting_core.dart';
import 'package:test/test.dart';

void main() {
  String track(List<String> beats) => ['S;0;1;60', ...beats, 'E;600000;INDOOR;user', ''].join('\n');
  final steady = [for (var t = 0; t <= 600; t += 5) 'R;${t * 1000};${t < 300 ? 100 : 140}'];

  test('priemer je vážený časom a výpadok sa neráta', () {
    final h = Track.parse('x', track(['R;0;100', 'R;10000;100', 'R;100000;160', 'R;110000;160'])).heart!;
    expect((h.mean, h.top, h.measured), (130, 160, const Duration(seconds: 20)));
    expect(Track.parse('x', track([])).heart, isNull);
    expect(Track.parse('x', track(['R;0;100'])).heart, isNull);
  });

  test('tep prežije uloženie výsledkov a orezanie', () {
    final t = Track.parse('x', track(steady));
    final saved = Track.saved('x', t.toJson(), () => throw StateError('súbor netreba'));
    expect((saved.heart!.mean, saved.heart!.top), (t.heart!.mean, 140));
    expect(t.cut(0, 200000).heart!.mean, 100);
    expect(Track.saved('x', Track.parse('x', track([])).toJson(), () => throw StateError('')).heart, isNull);
  });

  test('odhad z tepu je navyše oproti pokoju a pri slabých údajoch mlčí', () {
    double? kcal(double bpm, {int measured = 10}) => heartKcal(
      HeartSummary(
        mean: bpm,
        top: 150,
        measured: Duration(minutes: measured),
      ),
      duration: const Duration(minutes: 10),
      sex: Sex.male,
      weightKg: 80,
      age: 40,
      restingPerDay: 1728,
    );
    // (−55,0969 + 0,6309 · 120 + 0,1988 · 80 + 0,2017 · 40) / 4,184 = 10,64 kcal/min, v pokoji 1,2.
    expect(kcal(120), closeTo(94.4, 0.3));
    expect(kcal(80), isNull);
    expect(kcal(120, measured: 7), isNull);
  });
}
