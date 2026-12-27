import 'package:befitting_core/befitting_core.dart';
import 'package:befitting_core/database.dart';
import 'package:flutter/material.dart';

import 'design.dart';
import 'meal_page.dart';
import 'weight_row.dart';

/// Množstvo bez zbytočnej desatiny: 50, 12,5.
String amountText(double v) => v.toStringAsFixed(v == v.roundToDouble() || v >= 100 ? 0 : 1).replaceAll('.', ',');

/// Text na hľadanie: bez diakritiky a veľkých písmen.
String plain(String s) {
  const from = 'áäčďéěíĺľňóôöŕřšťúůüýž';
  const to = 'aacdeeillnooorrstuuuyz';
  return s.toLowerCase().split('').map((c) {
    final i = from.indexOf(c);
    return i < 0 ? c : to[i];
  }).join();
}

typedef FoodChoice = ({String name, Nutrients per100, FoodUnit unit, FoodState state, ValueSource source});

/// Vlastné potraviny pred tabuľkou. Každé slovo sa musí nachádzať v názve.
List<FoodChoice> searchFoods(String query, List<Food> own) {
  final words = plain(query).split(RegExp(r'\s+')).where((w) => w.isNotEmpty);
  final all = <FoodChoice>[
    for (final f in own) (name: f.name, per100: f.per100, unit: f.unit, state: f.state, source: ValueSource.own),
    for (final f in foodTable)
      (name: f.name, per100: f.per100, unit: FoodUnit.g, state: f.state, source: ValueSource.table),
  ];
  return [
    for (final f in all)
      if (words.every(plain(f.name).contains)) f,
  ];
}

Future<FoodDraft?> pickFood(BuildContext context, BefittingDb db) async {
  final own = await db.ownFoods();
  if (!context.mounted) return null;
  return Navigator.push(context, MaterialPageRoute<FoodDraft>(builder: (_) => FoodPicker(own)));
}

/// Hľadanie potraviny bez AI a bez internetu, prípadne vlastné hodnoty.
class FoodPicker extends StatefulWidget {
  const FoodPicker(this.own, {super.key});

  final List<Food> own;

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

  Future<void> _choose(FoodChoice f) async {
    final amount = await askNumber(context, title: f.name, unit: f.unit.name, min: 0.1, max: 5000);
    if (amount == null || !mounted) return;
    Navigator.pop(
      context,
      FoodDraft(name: f.name, amount: amount, per100: f.per100, unit: f.unit, state: f.state, source: f.source),
    );
  }

  Future<void> _own() async {
    final d = await showDialog<FoodDraft>(context: context, builder: (_) => _OwnFoodDialog(_query.text.trim()));
    if (d != null && mounted) Navigator.pop(context, d);
  }

  @override
  Widget build(BuildContext context) {
    final found = searchFoods(_query.text, widget.own);
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Palette.tomato,
        title: TextField(
          controller: _query,
          autofocus: true,
          style: body(18, weight: 600),
          onChanged: (_) => setState(() {}),
          decoration: const InputDecoration(hintText: 'Hľadať potravinu', border: InputBorder.none),
        ),
      ),
      body: ListView(
        children: [
          ListTile(
            leading: const Icon(Icons.edit_outlined, color: Palette.ink),
            title: Text('Zadať vlastné hodnoty', style: body(16, weight: 700)),
            subtitle: Text('napríklad z obalu', style: body(13)),
            onTap: _own,
          ),
          for (final f in found)
            ListTile(
              title: Text(f.name, style: body(16, weight: 600)),
              subtitle: Text(
                '${f.per100.kcal.round()} kcal, ${f.per100.protein.round()} g bielkovín na 100 ${f.unit.name} · '
                '${sourceTag(f.source).$1}',
                style: body(13),
              ),
              onTap: () => _choose(f),
            ),
        ],
      ),
    );
  }
}

class _OwnFoodDialog extends StatefulWidget {
  const _OwnFoodDialog(this.name);

  final String name;

  @override
  State<_OwnFoodDialog> createState() => _OwnFoodDialogState();
}

class _OwnFoodDialogState extends State<_OwnFoodDialog> {
  static const _labels = ['Množstvo', 'Kalórie', 'Bielkoviny', 'Sacharidy', 'Tuky'];

  late final _name = TextEditingController(text: widget.name);
  final _values = [for (final _ in _labels) TextEditingController()];
  bool _drink = false;

  @override
  void dispose() {
    for (final c in [_name, ..._values]) {
      c.dispose();
    }
    super.dispose();
  }

  FoodDraft? get _draft {
    final v = [
      for (final (i, max) in const [5000.0, 905.0, 100.0, 100.0, 100.0].indexed)
        parseNumber(_values[i].text.isEmpty && i > 1 ? '0' : _values[i].text, min: i == 0 ? 0.1 : 0, max: max),
    ];
    if (_name.text.trim().isEmpty || v.contains(null)) return null;
    return FoodDraft(
      name: _name.text.trim(),
      amount: v[0]!,
      unit: _drink ? FoodUnit.ml : FoodUnit.g,
      per100: Nutrients(kcal: v[1]!, protein: v[2]!, carbs: v[3]!, fat: v[4]!),
      source: ValueSource.manual,
    );
  }

  @override
  Widget build(BuildContext context) {
    final d = _draft;
    final unit = _drink ? 'ml' : 'g';
    return AlertDialog(
      title: const Text('Vlastné hodnoty'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _name,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(labelText: 'Názov'),
              onChanged: (_) => setState(() {}),
            ),
            for (final (i, label) in _labels.indexed)
              TextField(
                controller: _values[i],
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  labelText: i == 0 ? label : '$label na 100 $unit',
                  suffixText: switch (i) {
                    0 => unit,
                    1 => 'kcal',
                    _ => 'g',
                  },
                ),
                onChanged: (_) => setState(() {}),
              ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Nápoj'),
              value: _drink,
              onChanged: (on) => setState(() => _drink = on),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Zrušiť')),
        TextButton(onPressed: d == null ? null : () => Navigator.pop(context, d), child: const Text('Pridať')),
      ],
    );
  }
}
