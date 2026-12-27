import 'package:flutter/material.dart';

import 'design.dart';
import 'track_view.dart';

/// Zadaná váha v kg, `null` ak to nie je rozumné číslo.
double? parseWeight(String text) {
  final kg = double.tryParse(text.trim().replaceAll(',', '.'));
  return kg != null && kg >= 20 && kg <= 400 ? kg : null;
}

/// Opýta sa na dnešnú váhu, `null` = používateľ si to rozmyslel.
Future<double?> askWeight(BuildContext context, double? kg) =>
    showDialog<double>(context: context, builder: (_) => _WeightDialog(kg));

/// Váha na výpočet energie, ťuknutím sa dá zadať.
class WeightRow extends StatelessWidget {
  const WeightRow(this.kg, {required this.onChanged, super.key});

  final double? kg;
  final ValueChanged<double> onChanged;

  Future<void> _ask(BuildContext context) async {
    final entered = await askWeight(context, kg);
    if (entered != null) onChanged(entered);
  }

  @override
  Widget build(BuildContext context) => Material(
    color: Palette.field,
    borderRadius: BorderRadius.circular(20),
    clipBehavior: Clip.antiAlias,
    child: ListTile(
      minTileHeight: 58,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16),
      onTap: () => _ask(context),
      title: Text(kg == null ? 'Zadajte váhu, treba ju na energiu' : 'Váha', style: body(15, weight: 600)),
      trailing: kg == null
          ? const Icon(Icons.edit_outlined, color: Palette.ink)
          : Text('${number(kg!)} kg', style: display(20)),
    ),
  );
}

class _WeightDialog extends StatefulWidget {
  const _WeightDialog(this.kg);

  final double? kg;

  @override
  State<_WeightDialog> createState() => _WeightDialogState();
}

class _WeightDialogState extends State<_WeightDialog> {
  late final _text = TextEditingController(text: widget.kg == null ? '' : number(widget.kg!));

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _text,
    builder: (context, _) {
      final kg = parseWeight(_text.text);
      return AlertDialog(
        title: const Text('Dnešná váha'),
        content: TextField(
          controller: _text,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(suffixText: 'kg'),
          onSubmitted: (_) {
            if (kg != null) Navigator.pop(context, kg);
          },
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Zrušiť')),
          TextButton(onPressed: kg == null ? null : () => Navigator.pop(context, kg), child: const Text('Uložiť')),
        ],
      );
    },
  );
}
