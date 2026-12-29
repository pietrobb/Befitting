import 'package:befitting_core/befitting_core.dart';
import 'package:flutter/material.dart';

import 'design.dart';

/// Gramy sacharidov, tukov a vlákniny vedľa seba. Bielkoviny majú na obrazovkách vlastné miesto.
class Macros extends StatelessWidget {
  const Macros(this.of, {super.key});

  final Nutrients of;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
    decoration: BoxDecoration(color: Palette.field, borderRadius: BorderRadius.circular(16)),
    child: Row(
      spacing: 10,
      children: [
        for (final (name, grams) in [(tr('Sacharidy'), of.carbs), (tr('Tuky'), of.fat), (tr('Vláknina'), of.fiber)])
          Expanded(
            child: MergeSemantics(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _fit(Text(name, style: body(13))),
                  _fit(Text('${grams.round()} ${tr('g')}', style: body(16, weight: 700))),
                ],
              ),
            ),
          ),
      ],
    ),
  );

  /// Dlhé slovo sa zmenší, neoreže.
  static Widget _fit(Widget text) => FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: text);
}
