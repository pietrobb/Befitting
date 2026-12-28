import 'package:befitting_core/befitting_core.dart';
import 'package:befitting_core/database.dart';
import 'package:flutter/material.dart';

import 'ask_number.dart';
import 'design.dart';
import 'food_picker.dart';

typedef Drink = (String, double, double, double);

/// Predvolené hodnoty nápojov: decilitre, percentá a gramy sacharidov na deciliter.
/// Víno podľa hraníc zvyškového cukru v predpisoch EÚ, pivo podľa USDA. Všetko sa dá prepísať.
const List<Drink> drinks = [
  ('Pivo', 5.0, 5.0, 3.6),
  ('Suché víno', 2.0, 12.5, 0.4),
  ('Polosladké víno', 2.0, 11.0, 3.0),
  ('Destilát', 0.4, 40.0, 0.0),
  ('Likér', 0.4, 20.0, 25.0),
];

/// Alkohol v decilitroch a percentách (J7), `null` = používateľ si to rozmyslel.
Future<FoodDraft?> askDrink(BuildContext context, [Drink? drink]) =>
    showDialog<FoodDraft>(context: context, builder: (_) => _DrinkDialog(drink ?? drinks.first));

class _DrinkDialog extends StatefulWidget {
  const _DrinkDialog(this.drink);

  final Drink drink;

  @override
  State<_DrinkDialog> createState() => _DrinkDialogState();
}

class _DrinkDialogState extends State<_DrinkDialog> {
  String _name = '';
  final _dl = TextEditingController();
  final _percent = TextEditingController();
  final _carbs = TextEditingController();

  @override
  void initState() {
    super.initState();
    _choose(widget.drink);
  }

  @override
  void dispose() {
    for (final c in [_dl, _percent, _carbs]) {
      c.dispose();
    }
    super.dispose();
  }

  void _choose(Drink d) {
    _name = tr(d.$1);
    _dl.text = amountText(d.$2);
    _percent.text = amountText(d.$3);
    _carbs.text = amountText(d.$4);
  }

  FoodDraft? get _draft {
    final dl = parseNumber(_dl.text, min: 0.05, max: 50);
    final percent = parseNumber(_percent.text, min: 0, max: 96);
    final carbs = parseNumber(_carbs.text, min: 0, max: 60);
    if (dl == null || percent == null || carbs == null) return null;
    return FoodDraft(
      name: '$_name ${amountText(percent)} %',
      amount: dl * 100,
      unit: FoodUnit.ml,
      per100: drinkPer100(percent: percent, carbsG: carbs),
      source: ValueSource.manual,
    );
  }

  Widget _number(TextEditingController c, String label, String unit) => TextField(
    controller: c,
    keyboardType: const TextInputType.numberWithOptions(decimal: true),
    decoration: InputDecoration(labelText: label, suffixText: tr(unit)),
    onChanged: (_) => setState(() {}),
  );

  @override
  Widget build(BuildContext context) {
    final d = _draft;
    return AlertDialog(
      title: Text(tr('Alkohol')),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 6,
              children: [
                for (final p in drinks)
                  ChoiceChip(
                    label: Text(tr(p.$1), style: body(14, weight: 600)),
                    selected: _name == tr(p.$1),
                    selectedColor: Palette.mustardTint,
                    onSelected: (_) => setState(() => _choose(p)),
                  ),
              ],
            ),
            _number(_dl, tr('Množstvo'), 'dl'),
            _number(_percent, tr('Alkohol'), '%'),
            _number(_carbs, tr('Cukor a iné sacharidy v 1 dl'), 'g'),
            const SizedBox(height: 14),
            Text(
              d == null
                  ? tr('Skontrolujte čísla.')
                  : tr('{0} kcal, {1} g čistého alkoholu', [d.total.kcal.round(), amountText(d.total.alcohol)]),
              style: body(15, weight: 700),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(tr('Zrušiť'))),
        TextButton(onPressed: d == null ? null : () => Navigator.pop(context, d), child: Text(tr('Pridať'))),
      ],
    );
  }
}
