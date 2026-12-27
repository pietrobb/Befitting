import 'package:flutter/material.dart';

import 'design.dart';
import 'track_view.dart';

/// Číslo s čiarkou alebo bodkou, `null` ak to nie je číslo od [min] do [max].
double? parseNumber(String text, {required double min, required double max}) {
  final v = double.tryParse(text.trim().replaceAll(',', '.'));
  return v != null && v >= min && v <= max ? v : null;
}

/// Opýta sa na jedno číslo, `null` = používateľ si to rozmyslel.
Future<double?> askNumber(
  BuildContext context, {
  required String title,
  required String unit,
  required double min,
  required double max,
  double? value,
}) => showDialog<double>(context: context, builder: (_) => _NumberDialog(title, unit, value, min, max));

Future<double?> askWeight(BuildContext context, double? kg) =>
    askNumber(context, title: 'Dnešná váha', unit: 'kg', value: kg, min: 20, max: 400);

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

class _NumberDialog extends StatefulWidget {
  const _NumberDialog(this.title, this.unit, this.value, this.min, this.max);

  final String title;
  final String unit;
  final double? value;
  final double min;
  final double max;

  @override
  State<_NumberDialog> createState() => _NumberDialogState();
}

class _NumberDialogState extends State<_NumberDialog> {
  late final _text = TextEditingController(text: _shown(widget.value));

  static String _shown(double? v) => v == null ? '' : number(v, v == v.roundToDouble() ? 0 : 1);

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _text,
    builder: (context, _) {
      final v = parseNumber(_text.text, min: widget.min, max: widget.max);
      return AlertDialog(
        title: Text(widget.title),
        content: TextField(
          controller: _text,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(suffixText: widget.unit),
          onSubmitted: (_) {
            if (v != null) Navigator.pop(context, v);
          },
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Zrušiť')),
          TextButton(onPressed: v == null ? null : () => Navigator.pop(context, v), child: const Text('Uložiť')),
        ],
      );
    },
  );
}
