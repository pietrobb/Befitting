import 'package:befitting_core/befitting_core.dart';
import 'package:test/test.dart';

void main() {
  tearDown(() => I18n.use('sk', const {}));

  String stops(int n) => trCount(n, '{0} zastávka', '{0} zastávky', '{0} zastávok');

  test('slovenčina je zdroj a nepotrebuje súbor', () {
    expect(tr('Spolu {0} z {1}', [3, 'x']), 'Spolu 3 z x');
    expect([1, 2, 5, 22].map(stops), ['1 zastávka', '2 zastávky', '5 zastávok', '22 zastávok']);
    expect(I18n.decimal, ',');
  });

  test('čo v jazyku chýba, ukáže sa po anglicky, potom po slovensky', () {
    I18n.use(
      'pl',
      {
        '{0} zastávka|{0} zastávky|{0} zastávok': ['{0} postój', '{0} postoje', '{0} postojów'],
      },
      english: {
        'Uložiť': 'Save',
        '{0} deň|{0} dni|{0} dní': ['{0} day', '{0} days'],
      },
    );
    expect([1, 2, 5, 12, 22].map(stops), ['1 postój', '2 postoje', '5 postojów', '12 postojów', '22 postoje']);
    expect((tr('Uložiť'), tr('Zrušiť')), ('Save', 'Zrušiť'));
    expect(trCount(3, '{0} deň', '{0} dni', '{0} dní'), '3 days');
  });

  test('preklad smie poradie hodnôt zmeniť', () {
    I18n.use('en', {'{0} z {1}': '{1}: {0}'});
    expect(tr('{0} z {1}', ['a', 'b']), 'b: a');
    expect(I18n.decimal, '.');
  });
}
