import 'package:befitting_core/befitting_core.dart';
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
  String? note,
  List<(String, double)> quick = const [],
}) => showDialog<double>(context: context, builder: (_) => _NumberDialog(title, unit, value, min, max, note, quick));

Future<double?> askWeight(BuildContext context, double? kg) =>
    askNumber(context, title: tr('Dnešná váha'), unit: 'kg', value: kg, min: 20, max: 400);

class _NumberDialog extends StatefulWidget {
  const _NumberDialog(this.title, this.unit, this.value, this.min, this.max, this.note, this.quick);

  final String title;
  final String unit;
  final double? value;
  final double min;
  final double max;
  final String? note;

  /// Voľby, ktoré stačí ťuknúť.
  final List<(String, double)> quick;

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
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 8,
            children: [
              if (widget.note != null) Text(widget.note!, style: body(14)),
              for (final (label, amount) in widget.quick)
                ActionChip(
                  label: Text(label, style: body(14, weight: 600)),
                  onPressed: () => Navigator.pop(context, amount),
                ),
              TextField(
                controller: _text,
                autofocus: true,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(suffixText: tr(widget.unit)),
                onSubmitted: (_) {
                  if (v != null) Navigator.pop(context, v);
                },
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: Text(tr('Zrušiť'))),
          TextButton(onPressed: v == null ? null : () => Navigator.pop(context, v), child: Text(tr('Uložiť'))),
        ],
      );
    },
  );
}
