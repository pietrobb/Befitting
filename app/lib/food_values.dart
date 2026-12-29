import 'package:befitting_core/befitting_core.dart';
import 'package:befitting_core/database.dart';
import 'package:flutter/material.dart';

import 'ask_number.dart';
import 'design.dart';
import 'food_picker.dart';

/// Hodnoty potraviny na 100 g alebo 100 ml, ako sú na obale. Bez [askAmount] je množstvo vo výsledku 100.
class FoodValuesDialog extends StatefulWidget {
  const FoodValuesDialog({
    this.title,
    this.message,
    this.name = '',
    this.per100,
    this.drink = false,
    this.askAmount = true,
    super.key,
  });

  /// `null` = „Vlastné hodnoty“.
  final String? title;
  final String? message;
  final String name;
  final Nutrients? per100;
  final bool drink;
  final bool askAmount;

  @override
  State<FoodValuesDialog> createState() => _FoodValuesDialogState();
}

class _FoodValuesDialogState extends State<FoodValuesDialog> {
  static const _labels = ['Kalórie', 'Bielkoviny', 'Sacharidy', 'Tuky', 'Vláknina'];

  late final _name = TextEditingController(text: widget.name);
  final _amount = TextEditingController();
  late final _values = [
    for (final v in switch (widget.per100) {
      null => const <double?>[null, null, null, null, null],
      final n => [n.kcal, n.protein, n.carbs, n.fat, n.fiber],
    })
      TextEditingController(text: v == null ? '' : amountText(v)),
  ];

  /// Prázdna soľ znamená, že sa nevie, nie nulu.
  late final _salt = TextEditingController(
    text: switch (widget.per100?.salt) {
      null => '',
      final grams => amountText(grams),
    },
  );
  late final _percent = TextEditingController(
    text: switch (widget.per100?.alcohol ?? 0) {
      0 => '',
      final grams => amountText(grams / alcoholGrams(ml: 100, percent: 1)),
    },
  );
  late bool _drink = widget.drink;

  @override
  void dispose() {
    for (final c in [_name, _amount, _percent, _salt, ..._values]) {
      c.dispose();
    }
    super.dispose();
  }

  FoodDraft? get _draft {
    final amount = widget.askAmount ? parseNumber(_amount.text, min: 0.1, max: 5000) : 100.0;
    final v = [
      for (final (i, c) in _values.indexed)
        parseNumber(c.text.isEmpty && i > 0 ? '0' : c.text, min: 0, max: i == 0 ? 905 : 100),
    ];
    final percent = parseNumber(_percent.text.isEmpty ? '0' : _percent.text, min: 0, max: 96);
    final salt = _salt.text.isEmpty ? null : parseNumber(_salt.text, min: 0, max: 100);
    if (_name.text.trim().isEmpty || amount == null || percent == null || v.contains(null)) return null;
    if (salt == null && _salt.text.isNotEmpty) return null;
    final alcohol = _drink ? alcoholGrams(ml: 100, percent: percent) : widget.per100?.alcohol ?? 0;
    if (v[1]! + v[2]! + v[3]! + v[4]! + alcohol > 105) return null;
    return FoodDraft(
      name: _name.text.trim(),
      amount: amount,
      unit: _drink ? FoodUnit.ml : FoodUnit.g,
      per100: Nutrients(
        kcal: v[0]!,
        protein: v[1]!,
        carbs: v[2]!,
        fat: v[3]!,
        fiber: v[4]!,
        alcohol: alcohol,
        salt: salt,
      ),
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
    final unit = _drink ? 'ml' : 'g';
    return AlertDialog(
      title: Text(widget.title ?? tr('Vlastné hodnoty')),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (widget.message != null) Text(widget.message!, style: body(14)),
            TextField(
              controller: _name,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(labelText: tr('Názov')),
              onChanged: (_) => setState(() {}),
            ),
            if (widget.askAmount) _number(_amount, tr('Zjedené množstvo'), unit),
            for (final (i, label) in _labels.indexed)
              _number(_values[i], tr('{0} na 100 {1}', [tr(label), tr(unit)]), i == 0 ? 'kcal' : 'g'),
            _number(_salt, tr('{0} na 100 {1}', [tr('Soľ'), tr(unit)]), 'g'),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(tr('Nápoj')),
              value: _drink,
              onChanged: (on) => setState(() => _drink = on),
            ),
            if (_drink) _number(_percent, tr('Alkohol'), '%'),
            if (d != null && d.per100.mismatched)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Notice(
                  tr('Zo živín vychádza {0} kcal, zadané je {1}. Nie je v niektorom čísle preklep?', [
                    d.per100.macroKcal.round(),
                    d.per100.kcal.round(),
                  ]),
                  action: tr('Použiť {0} kcal', [d.per100.macroKcal.round()]),
                  onAction: () => setState(() => _values[0].text = '${d.per100.macroKcal.round()}'),
                ),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(tr('Zrušiť'))),
        TextButton(
          onPressed: d == null ? null : () => Navigator.pop(context, d),
          child: Text(widget.askAmount ? tr('Pridať') : tr('Uložiť')),
        ),
      ],
    );
  }
}
