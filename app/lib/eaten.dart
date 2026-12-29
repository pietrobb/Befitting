import 'package:befitting_core/befitting_core.dart';
import 'package:befitting_core/database.dart';
import 'package:flutter/material.dart';

import 'design.dart';
import 'food_picker.dart';
import 'track_view.dart';

/// Hľadanie v tom, čo používateľ už jedol.
class EatenSearch extends StatelessWidget {
  const EatenSearch(this.query, {required this.onChange, super.key});

  final TextEditingController query;
  final VoidCallback onChange;

  @override
  Widget build(BuildContext context) => TextField(
    controller: query,
    style: body(16),
    textInputAction: TextInputAction.search,
    onChanged: (_) => onChange(),
    decoration: InputDecoration(
      hintText: tr('Hľadať v tom, čo ste už jedli'),
      hintMaxLines: 1,
      isDense: true,
      filled: true,
      fillColor: Palette.field,
      prefixIcon: Icon(Icons.search_rounded, color: Palette.ink),
      suffixIcon: query.text.isEmpty
          ? null
          : IconButton(
              tooltip: tr('Zavrieť'),
              color: Palette.ink,
              onPressed: () {
                query.clear();
                onChange();
              },
              icon: const Icon(Icons.close_rounded),
            ),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(20), borderSide: BorderSide.none),
    ),
  );
}

/// Potravina z minula s posledným množstvom. Ťuknutie ju vyberie, druhé výber zruší.
class EatenFood extends StatelessWidget {
  const EatenFood(this.item, {required this.picked, required this.onTap, super.key});

  final MealItem item;
  final bool picked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ListTile(
    contentPadding: EdgeInsets.zero,
    selected: picked,
    onTap: onTap,
    title: Text(item.name, maxLines: 2, overflow: TextOverflow.ellipsis, style: body(16, weight: 600)),
    subtitle: Text(lastText(item.grams, item.unit), style: body(13)),
    trailing: Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 12,
      children: [
        Text('${item.gramsMin == null ? '' : '≈ '}${grouped(item.kcal.round())}', style: display(18)),
        Icon(picked ? Icons.check_circle_rounded : Icons.add_circle_outline_rounded, color: Palette.ink),
      ],
    ),
  );
}

/// Vybrané potraviny, ktoré sa zapíšu spolu.
class PickedFoods extends StatelessWidget {
  const PickedFoods(this.items, {required this.onRemove, super.key});

  final List<MealItem> items;
  final ValueChanged<MealItem> onRemove;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 8,
    children: [
      for (final i in items)
        InputChip(
          backgroundColor: Palette.tomatoTint,
          label: Text(
            '${i.name}, ${amountText(i.grams)} ${tr(i.unit.name)}',
            overflow: TextOverflow.ellipsis,
            style: body(14, weight: 600),
          ),
          deleteIconColor: Palette.ink,
          deleteButtonTooltipMessage: tr('Odobrať {0}', [i.name]),
          onDeleted: () => onRemove(i),
        ),
    ],
  );
}
