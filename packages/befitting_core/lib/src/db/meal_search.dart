import '../food_groups.dart';
import 'database.dart';

/// Jedlo na hľadanie: názvy položiek a pôvodný zápis bez diakritiky.
typedef MealText = ({String id, String text});

/// Jedlá, v ktorých je každé slovo hľadania aspoň ako časť slova.
List<MealText> searchMeals(String query, List<MealText> all) {
  final words = plain(query).split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
  return [
    for (final m in all)
      if (words.every(m.text.contains)) m,
  ];
}

extension MealSearchDb on BefittingDb {
  /// Všetky jedlá od najnovšieho. SQLite písmená s diakritikou porovnať nevie, preto sa hľadá až v Darte.
  Future<List<MealText>> mealTexts() async => [
    for (final r in await customSelect(
      '''
      SELECT m.id AS id, coalesce(m.original_text, '') || ' ' || coalesce(group_concat(i.name, ' '), '') AS text
      FROM meals m LEFT JOIN meal_items i ON i.meal = m.id AND i.deleted_at IS NULL
      WHERE m.deleted_at IS NULL GROUP BY m.id ORDER BY m.at DESC''',
      readsFrom: {meals, mealItems},
    ).get())
      (id: r.read<String>('id'), text: plain(r.read<String>('text'))),
  ];
}
