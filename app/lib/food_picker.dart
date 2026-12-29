import 'package:befitting_core/befitting_core.dart';
import 'package:befitting_core/database.dart';
import 'package:flutter/material.dart';

import 'alcohol.dart';
import 'app_data.dart';
import 'ask_number.dart';
import 'barcode.dart';
import 'design.dart';
import 'food_values.dart';
import 'meal_page.dart';

/// Množstvo bez zbytočnej desatiny: 50, 12,5.
String amountText(double v) =>
    v.toStringAsFixed(v == v.roundToDouble() || v >= 100 ? 0 : 1).replaceAll('.', I18n.decimal);

typedef FoodChoice = ({
  String name,
  Nutrients per100,
  FoodUnit unit,
  FoodState state,
  ValueSource source,
  double? pack,
  FoodGroup? group,
});

FoodChoice choiceOf(Food f) => (
  name: f.name,
  per100: f.per100,
  unit: f.unit,
  state: f.state,
  source: f.source == ValueSource.database ? ValueSource.database : ValueSource.own,
  pack: f.pack,
  group: f.foodGroup,
);

/// Recepty a potom vlastné potraviny. Recept zakryje potravinu s rovnakým názvom.
Future<List<FoodChoice>> ownChoices(BefittingDb db) async {
  final recipes = await db.recipeEntries();
  final names = {for (final r in recipes) r.recipe.name};
  return [
    for (final r in recipes)
      (
        name: r.recipe.name,
        per100: r.per100,
        unit: FoodUnit.g,
        state: FoodState.cooked,
        source: ValueSource.own,
        pack: null,
        group: null,
      ),
    for (final f in await db.ownFoods())
      if (!names.contains(f.name)) choiceOf(f),
  ];
}

/// Čo používateľ už jedol, naposledy zjedené prvé, za tým ostatné recepty a vlastné potraviny.
Future<List<FoodChoice>> knownChoices(BefittingDb db) async {
  final own = {for (final c in (await ownChoices(db)).reversed) (plain(c.name), c.unit): c};
  return [
    for (final i in (await db.eatenBefore()).foods)
      own.remove((plain(i.name), i.unit)) ??
          (
            name: i.name,
            per100: i.nutrients.portion(100, of: i.grams),
            unit: i.unit,
            state: i.state,
            source: i.source,
            pack: null,
            group: i.foodGroup,
          ),
    ...own.values.toList().reversed,
  ];
}

/// Známe potraviny pred tabuľkou. Každé slovo sa musí nachádzať v názve, pri známych smie byť jedna samohláska iná.
List<FoodChoice> searchFoods(String query, List<FoodChoice> own) {
  final words = plain(query).split(RegExp(r'\s+')).where((w) => w.isNotEmpty);
  final eaten = {
    for (final f in own)
      if (f.source == ValueSource.table) plain(f.name),
  };
  return [
    ...matching(query, own, (f) => plain(f.name)),
    for (final f in foodTable)
      if (plain(tr(f.name)) case final name when words.every(name.contains) && !eaten.contains(name))
        (
          name: tr(f.name),
          per100: f.per100,
          unit: FoodUnit.g,
          state: f.state,
          source: ValueSource.table,
          pack: null,
          group: groupOf(f.name),
        ),
  ];
}

/// Alkoholické nápoje podľa názvu, kým sa nič nehľadá, stačí spoločná voľba Alkohol.
List<Drink> searchDrinks(String query) {
  final words = plain(query).split(RegExp(r'\s+')).where((w) => w.isNotEmpty);
  return [
    if (words.isNotEmpty)
      for (final d in drinks)
        if (words.every(plain(tr(d.$1)).contains)) d,
  ];
}

String usualText(double amount, FoodUnit unit) => tr('Vaša bežná porcia, {0} {1}', [amountText(amount), tr(unit.name)]);

String lastText(double amount, FoodUnit unit) => tr('Naposledy {0} {1}', [amountText(amount), tr(unit.name)]);

/// Koľko sa z potraviny zjedlo, pri bežnej porcii alebo známom balení stačí ťuknúť.
Future<FoodDraft?> askAmount(BuildContext context, AppData app, FoodChoice f) async {
  final unit = tr(f.unit.name);
  final usual = await app.db.usualPortion(f.name, f.unit);
  final last = usual == null ? await app.db.lastPortion(f.name, f.unit) : null;
  if (!context.mounted) return null;
  final amount = await askNumber(
    context,
    title: f.name,
    unit: unit,
    min: 0.1,
    max: 5000,
    note: tr('{0} kcal na 100 {1}{2}', [
      f.per100.kcal.round(),
      unit,
      f.source == ValueSource.database ? tr(', údaj z Open Food Facts') : '',
    ]),
    quick: [
      if (usual != null) (usualText(usual, f.unit), usual),
      if (last != null && last != f.pack) (lastText(last, f.unit), last),
      if (f.pack case final p?) ...[
        (tr('Celé balenie, {0} {1}', [amountText(p), unit]), p),
        (tr('Polovica, {0} {1}', [amountText(p / 2), unit]), p / 2),
      ],
    ],
  );
  if (amount == null) return null;
  return FoodDraft(
    name: f.name,
    amount: amount,
    per100: f.per100,
    unit: f.unit,
    state: f.state,
    source: f.source,
    group: f.group,
  );
}

Future<FoodDraft?> pickFood(BuildContext context, AppData app) async {
  final own = await knownChoices(app.db);
  if (!context.mounted) return null;
  return Navigator.push(context, MaterialPageRoute<FoodDraft>(builder: (_) => FoodPicker(app, own)));
}

/// Hľadanie potraviny bez AI a bez internetu, čiarový kód, alkohol alebo vlastné hodnoty.
class FoodPicker extends StatefulWidget {
  const FoodPicker(this.app, this.own, {super.key});

  final AppData app;
  final List<FoodChoice> own;

  @override
  State<FoodPicker> createState() => _FoodPickerState();
}

class _FoodPickerState extends State<FoodPicker> {
  final _query = TextEditingController();

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  /// Výber sa zavrie, až keď je jasné, čo a koľko sa zjedlo.
  Future<void> _finish(Future<FoodDraft?> choice) async {
    final d = await choice;
    if (d != null && mounted) Navigator.pop(context, d);
  }

  @override
  Widget build(BuildContext context) {
    final query = _query.text.trim();
    final found = searchFoods(query, widget.own);
    final code = productCode(query);
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Palette.tomatoPage,
        title: TextField(
          controller: _query,
          autofocus: true,
          style: body(18, weight: 600),
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(hintText: tr('Hľadať potravinu'), border: InputBorder.none),
        ),
      ),
      body: ListView(
        children: [
          if (code != null)
            _action(
              Icons.search_rounded,
              tr('Vyhľadať kód {0}', [query]),
              tr('v databáze výrobkov'),
              () => _finish(foodByCode(context, widget.app, code)),
            )
          else ...[
            _action(
              Icons.qr_code_scanner_rounded,
              tr('Naskenovať čiarový kód'),
              tr('hodnoty z databázy Open Food Facts'),
              () => _finish(scanFood(context, widget.app)),
            ),
            _action(
              Icons.wine_bar_outlined,
              tr('Alkohol'),
              tr('v decilitroch a percentách'),
              () => _finish(askDrink(context)),
            ),
            _action(
              Icons.edit_outlined,
              tr('Zadať vlastné hodnoty'),
              tr('napríklad z obalu'),
              () => _finish(
                showDialog<FoodDraft>(
                  context: context,
                  builder: (_) => FoodValuesDialog(name: query),
                ),
              ),
            ),
          ],
          for (final d in searchDrinks(query))
            _action(
              Icons.wine_bar_outlined,
              tr(d.$1),
              tr('v decilitroch a percentách'),
              () => _finish(askDrink(context, d)),
            ),
          for (final f in found)
            ListTile(
              title: Text(f.name, style: body(16, weight: 600)),
              subtitle: Text(
                tr('{0} kcal, {1} g bielkovín na 100 {2} · {3}', [
                  f.per100.kcal.round(),
                  f.per100.protein.round(),
                  tr(f.unit.name),
                  sourceTag(f.source).$1,
                ]),
                style: body(13),
              ),
              onTap: () => _finish(askAmount(context, widget.app, f)),
            ),
        ],
      ),
    );
  }

  static Widget _action(IconData icon, String title, String note, VoidCallback onTap) => ListTile(
    leading: Icon(icon, color: Palette.ink),
    title: Text(title, style: body(16, weight: 700)),
    subtitle: Text(note, style: body(13)),
    onTap: onTap,
  );
}
