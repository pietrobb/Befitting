import 'package:befitting_core/befitting_core.dart';
import 'package:befitting_core/database.dart';
import 'package:drift/native.dart';
import 'package:test/test.dart';

void main() {
  test('hľadá bez ohľadu na diakritiku a veľkosť písmen v položkách aj v zápise', () async {
    final db = BefittingDb(NativeDatabase.memory());
    Future<String> eat(int day, String text, List<String> items) async {
      final id = await db.addMeal(DateTime(2026, 5, day, 12), text: text, status: MealStatus.toConfirm);
      for (final name in items) {
        await db.addItem(
          id,
          FoodDraft(name: name, amount: 100, per100: const Nutrients(kcal: 100), source: ValueSource.table),
        );
      }
      return id;
    }

    final lentil = await eat(1, 'obed u babky', ['Šošovicová polievka', 'Chlieb']);
    final pizza = await eat(3, 'pizza v meste', ['Żurek', 'Crème brûlée']);
    final deleted = await eat(4, 'pizza', ['Pizza']);
    await db.trash(db.meals, deleted, DateTime(2026, 5, 4));
    final again = await eat(2, '', ['šošovica', 'Rožok']);
    await db.removeItem((await db.mealById(again))!.items.last.id, DateTime(2026, 5, 2));

    final all = await db.mealTexts();
    List<String> find(String q) => [for (final m in searchMeals(q, all)) m.id];
    expect(find(''), [pizza, again, lentil]);
    expect(find('SOSOVIC'), [again, lentil]);
    expect(find('chlieb  šošov'), [lentil]);
    expect(find('babky'), [lentil]);
    expect(find('zurek creme brulee'), [pizza]);
    expect(find('rožok'), isEmpty, reason: 'odobraná položka');
    expect((await db.mealsByIds([lentil, deleted, pizza])).map((e) => e.meal.id), [lentil, pizza]);
    await db.close();
  });

  test('jedna iná samohláska neprekáža, presná zhoda je prvá', () {
    List<String> find(String q) => matching(q, ['Mysli čokoláda', 'Müsli tyčinka', 'Ryba', 'Ryža'], plain);
    expect(find('müsli'), ['Müsli tyčinka', 'Mysli čokoláda']);
    expect(find('mysl čok'), ['Mysli čokoláda']);
    expect(find('ryža'), ['Ryža'], reason: 'spoluhláska mení slovo');
    expect(find('mus'), ['Müsli tyčinka'], reason: 'krátke slovo by sadlo na hocičo');
  });

  test('plain zloží diakritiku všetkých jazykov appky', () {
    expect(
      [
        for (final s in [
          'Łosoś',
          'Köttbullar',
          'Smørrebrød',
          'Τζατζίκι',
          'İçli köfte',
          'Mămăligă',
          'c\u030Caj',
          'Ёжик',
        ])
          plain(s),
      ],
      ['losos', 'kottbullar', 'smorrebrod', 'τζατζικι', 'icli kofte', 'mamaliga', 'caj', 'ежик'],
    );
  });
}
