import '../food_groups.dart';
import 'database.dart';

/// Jedlo na hľadanie: názvy položiek a pôvodný zápis bez diakritiky.
typedef MealText = ({String id, String text});

/// Jedlá, v ktorých je každé slovo hľadania aspoň ako časť slova.
List<MealText> searchMeals(String query, List<MealText> all) => matching(query, all, (m) => m.text);

final _spaces = RegExp(r'\s+');

/// Čo má v texte každé slovo hľadania aspoň ako časť slova. Za tým to, kde sa slovo líši jednou samohláskou: „müsli“
/// nájde aj výrobok „Mysli“. [textOf] dáva text už bez diakritiky.
List<T> matching<T>(String query, Iterable<T> all, String Function(T) textOf) {
  final words = [...plain(query).split(_spaces).where((w) => w.isNotEmpty)];
  final exact = <T>[], near = <T>[];
  for (final x in all) {
    final text = textOf(x);
    if (words.every(text.contains)) {
      exact.add(x);
    } else if (words.every((w) => text.contains(w) || _near(w, text))) {
      near.add(x);
    }
  }
  return [...exact, ...near];
}

bool _near(String word, String text) {
  if (word.length < 4) return false;
  return text.split(_spaces).any((t) {
    if (t.length < word.length) return false;
    var other = 0;
    for (var i = 0; i < word.length; i++) {
      if (t[i] == word[i]) continue;
      if (!'aeiouy'.contains(t[i]) || !'aeiouy'.contains(word[i]) || ++other > 1) return false;
    }
    return true;
  });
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
