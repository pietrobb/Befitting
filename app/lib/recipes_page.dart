import 'package:befitting_core/database.dart';
import 'package:flutter/material.dart';

import 'app_data.dart';
import 'ask_number.dart';
import 'design.dart';
import 'food_picker.dart';
import 'food_values.dart';
import 'meal_page.dart';
import 'settings_ui.dart';
import 'track_view.dart';

/// Recepty z hrnca a potraviny, ktoré si appka zapamätala z obalov a čiarových kódov.
class FoodsPage extends StatefulWidget {
  const FoodsPage(this.app, {super.key});

  final AppData app;

  @override
  State<FoodsPage> createState() => _FoodsPageState();
}

class _FoodsPageState extends State<FoodsPage> {
  BefittingDb get _db => widget.app.db;

  List<RecipeEntry>? _recipes;
  List<Food> _foods = const [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final recipes = await _db.recipeEntries();
    final foods = await _db.ownFoods();
    if (!mounted) return;
    setState(() {
      _recipes = recipes;
      _foods = foods;
    });
  }

  Future<void> _open(String recipe) async {
    await Navigator.push(context, MaterialPageRoute<void>(builder: (_) => RecipePage(widget.app, recipe)));
    await _load();
  }

  Future<void> _create() async {
    final made = await showDialog<PotAnswer>(context: context, builder: (_) => const PotDialog());
    if (made == null) return;
    final r = await _db
        .into(_db.recipes)
        .insertReturning(RecipesCompanion.insert(name: made.name, cookedGrams: made.cooked));
    if (mounted) await _open(r.id);
  }

  Future<void> _edit(Food f) async {
    final d = await showDialog<FoodDraft>(
      context: context,
      builder: (_) => FoodValuesDialog(
        title: 'Upraviť potravinu',
        message: 'Zmena platí pre ďalšie jedlá, zapísané sa nezmenia.',
        name: f.name,
        per100: f.per100,
        drink: f.unit == FoodUnit.ml,
        askAmount: false,
      ),
    );
    if (d == null) return;
    await _db
        .update(_db.foods)
        .replace(
          f.copyWith(
            name: d.name,
            unit: d.unit,
            kcal: d.per100.kcal,
            protein: d.per100.protein,
            carbs: d.per100.carbs,
            fat: d.per100.fat,
            fiber: d.per100.fiber,
            source: ValueSource.manual,
          ),
        );
    await _load();
  }

  Future<void> _delete(Food f) async {
    final yes = await confirm(
      context,
      title: 'Zmazať „${f.name}“?',
      text: 'Zapísané jedlá sa nezmenia, len sa táto potravina prestane ponúkať.',
      yes: 'Zmazať',
    );
    if (!yes) return;
    await _db.trash(_db.foods, f.id, DateTime.now());
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final recipes = _recipes;
    return SettingsScaffold(
      'Potraviny a recepty',
      recipes == null
          ? null
          : [
              const SettingsTitle('Recepty z hrnca'),
              if (recipes.isEmpty)
                Text(
                  'Zapíšte suroviny ako bežné jedlo a potom ťuknite na „Uvarené v hrnci“. Recept sa vytvorí sám.',
                  style: body(15),
                ),
              for (final r in recipes)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(r.recipe.name, style: body(16, weight: 600)),
                  subtitle: Text('${r.per100.kcal.round()} kcal na 100 g', style: body(13)),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => _open(r.recipe.id),
                ),
              SettingsAction(Icons.add_rounded, 'Nový recept', null, _create),
              const SettingsTitle('Moje potraviny'),
              if (_foods.isEmpty)
                Text('Pribudnú samy z obalov, čiarových kódov a hodnôt zadaných ručne.', style: body(15)),
              for (final f in _foods)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(f.name, style: body(16, weight: 600)),
                  subtitle: Text(
                    '${f.per100.kcal.round()} kcal na 100 ${f.unit.name} · ${sourceTag(f.source).$1}',
                    style: body(13),
                  ),
                  trailing: IconButton(
                    tooltip: 'Zmazať ${f.name}',
                    onPressed: () => _delete(f),
                    icon: const Icon(Icons.delete_outline),
                  ),
                  onTap: () => _edit(f),
                ),
              if (_foods.any((f) => f.source == ValueSource.database))
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(
                    'Hodnoty z databázy sú z Open Food Facts, licencia ODbL. Dopĺňajú ich dobrovoľníci, '
                    'preto sa môžu od obalu líšiť.',
                    style: body(13),
                  ),
                ),
            ],
    );
  }
}

/// Jeden recept: suroviny, hmotnosť hotového jedla a čo z toho vychádza.
class RecipePage extends StatefulWidget {
  const RecipePage(this.app, this.id, {super.key});

  final AppData app;
  final String id;

  @override
  State<RecipePage> createState() => _RecipePageState();
}

class _RecipePageState extends State<RecipePage> {
  BefittingDb get _db => widget.app.db;

  RecipeEntry? _entry;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final e = await _db.recipeById(widget.id);
    if (mounted) setState(() => _entry = e);
  }

  Future<void> _change() async {
    final r = _entry!.recipe;
    final a = await showDialog<PotAnswer>(
      context: context,
      builder: (_) => PotDialog(name: r.name, cooked: r.cookedGrams, raw: _raw),
    );
    if (a == null) return;
    await _db.saveRecipe(r.copyWith(name: a.name, cookedGrams: a.cooked));
    await _load();
  }

  double get _raw => _entry!.ingredients.fold(0, (s, i) => s + i.item.grams);

  Future<void> _add() async {
    final d = await pickFood(context, widget.app);
    if (d == null) return;
    await _db.addIngredient(widget.id, d);
    await _load();
  }

  Future<void> _amount(Ingredient i) async {
    final v = await askNumber(
      context,
      title: i.food.name,
      unit: i.food.unit.name,
      value: i.item.grams,
      min: 0.1,
      max: 20000,
    );
    if (v == null) return;
    await _db.setIngredient(i.item.id, v);
    await _load();
  }

  Future<void> _remove(Ingredient i) async {
    await _db.trash(_db.recipeItems, i.item.id, DateTime.now());
    await _load();
  }

  Future<void> _delete() async {
    final yes = await confirm(context, title: 'Zmazať recept?', text: 'Zapísané jedlá sa nezmenia.', yes: 'Zmazať');
    if (!yes) return;
    await _db.trash(_db.recipes, widget.id, DateTime.now());
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final e = _entry;
    return SettingsScaffold(
      e?.recipe.name ?? '',
      e == null
          ? null
          : [
              Text(
                '${grouped(e.per100.kcal.round())} kcal a ${amountText(e.per100.protein)} g bielkovín na 100 g, '
                'celý hrniec ${grouped(e.total.kcal.round())} kcal',
                style: body(15, weight: 600),
              ),
              SettingsValue('Hotové jedlo', '${grouped(e.recipe.cookedGrams.round())} g', _change),
              const SettingsTitle('Suroviny'),
              for (final i in e.ingredients)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(i.food.name, style: body(16, weight: 600)),
                  subtitle: Text(
                    '${amountText(i.item.grams)} ${i.food.unit.name}, ${grouped(i.total.kcal.round())} kcal',
                    style: body(13),
                  ),
                  trailing: IconButton(
                    tooltip: 'Odobrať ${i.food.name}',
                    onPressed: () => _remove(i),
                    icon: const Icon(Icons.close_rounded),
                  ),
                  onTap: () => _amount(i),
                ),
              SettingsAction(Icons.add_rounded, 'Pridať surovinu', null, _add),
              const SizedBox(height: 12),
              SettingsAction(Icons.delete_outline, 'Zmazať recept', null, _delete),
            ],
    );
  }
}

typedef PotAnswer = ({String name, double cooked, double? eaten});

/// Názov, hmotnosť hotového jedla a pri zapisovaní jedla aj zjedená porcia.
class PotDialog extends StatefulWidget {
  const PotDialog({this.name = '', this.cooked, this.raw, this.askEaten = false, super.key});

  final String name;
  final double? cooked;

  /// Súčet surovín, pomôcka na kontrolu.
  final double? raw;
  final bool askEaten;

  @override
  State<PotDialog> createState() => _PotDialogState();
}

class _PotDialogState extends State<PotDialog> {
  late final _name = TextEditingController(text: widget.name);
  late final _cooked = TextEditingController(text: widget.cooked == null ? '' : amountText(widget.cooked!));
  final _eaten = TextEditingController();

  @override
  void dispose() {
    for (final c in [_name, _cooked, _eaten]) {
      c.dispose();
    }
    super.dispose();
  }

  PotAnswer? get _answer {
    final cooked = parseNumber(_cooked.text, min: 1, max: 30000);
    if (_name.text.trim().isEmpty || cooked == null) return null;
    final eaten = widget.askEaten ? parseNumber(_eaten.text, min: 0.1, max: cooked) : null;
    if (widget.askEaten && eaten == null) return null;
    return (name: _name.text.trim(), cooked: cooked, eaten: eaten);
  }

  Widget _grams(TextEditingController c, String label, {String? help}) => TextField(
    controller: c,
    keyboardType: const TextInputType.numberWithOptions(decimal: true),
    decoration: InputDecoration(labelText: label, suffixText: 'g', helperText: help, helperMaxLines: 3),
    onChanged: (_) => setState(() {}),
  );

  @override
  Widget build(BuildContext context) {
    final a = _answer;
    return AlertDialog(
      title: const Text('Uvarené v hrnci'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _name,
              autofocus: true,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(labelText: 'Názov jedla'),
              onChanged: (_) => setState(() {}),
            ),
            _grams(
              _cooked,
              'Hotové jedlo bez hrnca',
              help: widget.raw == null || widget.raw == 0
                  ? null
                  : 'Suroviny mali spolu ${grouped(widget.raw!.round())} g, voda nie je zarátaná.',
            ),
            if (widget.askEaten) _grams(_eaten, 'Z toho zjedené'),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Zrušiť')),
        TextButton(onPressed: a == null ? null : () => Navigator.pop(context, a), child: const Text('Uložiť')),
      ],
    );
  }
}
