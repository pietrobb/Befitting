import 'package:befitting_core/befitting_core.dart';
import 'package:test/test.dart';

void main() {
  test('kalórie z obalu sa porovnajú so živinami, len keď sú vyplnené a rozdiel nie je zaokrúhlenie', () {
    expect(const Nutrients(kcal: 372, protein: 13, carbs: 59, fat: 7, fiber: 10).mismatched, isFalse);
    expect(const Nutrients(kcal: 137, protein: 13, carbs: 59, fat: 7, fiber: 10).mismatched, isTrue);
    expect(const Nutrients(kcal: 372).mismatched, isFalse);
    expect(const Nutrients(kcal: 18, protein: 1, carbs: 3).mismatched, isFalse);
  });

  test('T2 hrniec: porcia podľa odvážených gramov', () {
    const soup = Nutrients(kcal: 332, protein: 16);
    final portion = soup.portion(282, of: 800);
    expect(portion.kcal, closeTo(117, 1));
    expect(portion.protein, closeTo(5.64, 0.01));
  });

  test('T3 víno: 3 dl, 12,5 %', () {
    final grams = alcoholGrams(ml: 300, percent: 12.5);
    expect(grams, closeTo(29.6, 0.05));
    expect(alcoholKcal(grams), closeTo(207, 0.5));
  });

  test('zvyškový cukor vo víne sa pripočíta', () {
    expect(alcoholKcal(29.6, sugarG: 3), closeTo(219.2, 0.01));
  });

  test('hodnoty na 100 g sa prepočítajú na gramy a sčítajú', () {
    const oil = Nutrients(kcal: 884, fat: 100);
    const bread = Nutrients(kcal: 250, protein: 8, carbs: 48, fat: 2, fiber: 5);
    final sum = oil.portion(10) + bread.portion(50);
    expect(sum.kcal, closeTo(213.4, 0.001));
    expect(sum.fat, closeTo(11, 0.001));
    expect(sum.fiber, closeTo(2.5, 0.001));
  });

  group('kontrola makier', () {
    test('sedí, keď je odchýlka do 10 %', () {
      const n = Nutrients(kcal: 372, protein: 13.5, carbs: 58.7, fat: 7, fiber: 10);
      expect(n.macroKcal, closeTo(371.8, 0.01));
      expect(n.needsReview, isFalse);
    });

    test('preklep v tukoch sa označí', () {
      expect(const Nutrients(kcal: 372, protein: 13.5, carbs: 58.7, fat: 17, fiber: 10).needsReview, isTrue);
    });

    test('alkohol patrí do súčtu', () {
      expect(const Nutrients(kcal: 207, alcohol: 29.6).needsReview, isFalse);
    });

    test('nula kalórií s makrami je podozrivá, voda nie', () {
      expect(const Nutrients(kcal: 0, fat: 5).needsReview, isTrue);
      expect(const Nutrients(kcal: 0).needsReview, isFalse);
    });
  });
}
