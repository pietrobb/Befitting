import 'dart:convert';

import 'package:befitting_core/befitting_core.dart';
import 'package:test/test.dart';

String answer(List<Object?> items) => jsonEncode({'items': items});
Map<String, Object?> item(Object? name, Object? minutes, Object? met) => {'name': name, 'minutes': minutes, 'met': met};

void main() {
  test('jedna činnosť sa prevezme, viac sa spojí podľa času', () {
    expect(parseActivity('```json\n${answer([item(' sneh ', 30, 6)])}\n```'), (name: 'sneh', minutes: 30.0, met: 6.0));
    expect(parseActivity(answer([item('joga', 30, 2), item('drepy', 10, 6)])), (
      name: 'joga, drepy',
      minutes: 40.0,
      met: 3.0,
    ));
  });

  test('opis bez pohybu nie je chyba', () => expect(parseActivity(answer([])), isNull));

  test('nezmysly od modelu neprejdú', () {
    for (final bad in [
      'neviem',
      '{"items": 5}',
      answer(['sneh']),
      answer([item('', 30, 6)]),
      answer([item('sneh', 0, 6)]),
      answer([item('sneh', 30, 60)]),
      answer([item('sneh', 30, null)]),
      answer([item('a', 1000, 2), item('b', 1000, 2)]),
    ]) {
      expect(() => parseActivity(bad), throwsFormatException, reason: bad);
    }
  });
}
