import 'package:befitting_core/befitting_core.dart';
import 'package:test/test.dart';

void main() {
  test('deň sa končí o štvrtej ráno miestneho času', () {
    const cet = Duration(hours: 1);
    expect(dayOf(DateTime.utc(2026, 12, 28, 2, 59), cet), DateTime.utc(2026, 12, 27));
    expect(dayOf(DateTime.utc(2026, 12, 28, 3), cet), DateTime.utc(2026, 12, 28));
  });

  test('hranica dňa sa dá zmeniť', () {
    expect(dayOf(DateTime.utc(2026, 12, 28, 0, 30), Duration.zero, endHour: 0), DateTime.utc(2026, 12, 28));
  });

  test('zápis dňa tam a späť', () {
    expect(dayKey(DateTime.utc(2026, 3, 9)), '2026-03-09');
    expect(dayFromKey('2026-03-09'), DateTime.utc(2026, 3, 9));
  });
}
