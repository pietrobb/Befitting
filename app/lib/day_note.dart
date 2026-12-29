import 'package:befitting_core/befitting_core.dart';
import 'package:befitting_core/database.dart';
import 'package:flutter/material.dart';

import 'design.dart';

typedef DayNote = ({Feeling? sleep, Feeling? mood, String note});

String _word(Feeling f) => switch (f) {
  Feeling.good => tr('dobre'),
  Feeling.fair => tr('tak-tak'),
  Feeling.bad => tr('zle'),
};

IconData _face(Feeling f) => switch (f) {
  Feeling.good => Icons.sentiment_satisfied_rounded,
  Feeling.fair => Icons.sentiment_neutral_rounded,
  Feeling.bad => Icons.sentiment_dissatisfied_rounded,
};

/// Spánok a nálada v jednom riadku, bez nich názov poznámky.
String dayNoteTitle(Day? d) {
  final parts = [
    if (d?.sleep case final f?) tr('Spánok: {0}', [_word(f)]),
    if (d?.mood case final f?) tr('Nálada: {0}', [_word(f)]),
  ];
  return parts.isEmpty ? tr('Poznámka ku dňu') : parts.join(' · ');
}

/// Opýta sa na spánok, náladu a poznámku, `null` = nič sa nemení. Ťuknutie vedľa rozpísaný text nezahodí.
Future<DayNote?> askDayNote(BuildContext context, Day? now) =>
    showDialog<DayNote>(context: context, barrierDismissible: false, builder: (_) => _DayNoteDialog(now));

class _DayNoteDialog extends StatefulWidget {
  const _DayNoteDialog(this.now);

  final Day? now;

  @override
  State<_DayNoteDialog> createState() => _DayNoteDialogState();
}

class _DayNoteDialogState extends State<_DayNoteDialog> {
  late var _sleep = widget.now?.sleep;
  late var _mood = widget.now?.mood;
  late final _note = TextEditingController(text: widget.now?.note);

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  /// Druhé ťuknutie voľbu zruší.
  Widget _ask(String title, Feeling? value, ValueChanged<Feeling?> set) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(title, style: body(15, weight: 700)),
      Wrap(
        spacing: 8,
        children: [
          for (final f in Feeling.values.reversed)
            ChoiceChip(
              showCheckmark: false,
              selectedColor: Palette.mint,
              avatar: Icon(_face(f), color: f == value ? Palette.onAccent : Palette.ink),
              label: Text(_word(f), style: body(15, weight: 600).copyWith(color: f == value ? Palette.onAccent : null)),
              selected: f == value,
              onSelected: (on) => setState(() => set(on ? f : null)),
            ),
        ],
      ),
    ],
  );

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(tr('Poznámka ku dňu')),
    content: SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          _ask(tr('Spánok'), _sleep, (f) => _sleep = f),
          _ask(tr('Nálada'), _mood, (f) => _mood = f),
          TextField(
            controller: _note,
            minLines: 2,
            maxLines: 6,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(labelText: tr('Poznámka')),
          ),
          Text(tr('Zostane v telefóne a v zálohách, AI ju nedostane.'), style: body(13)),
        ],
      ),
    ),
    actions: [
      TextButton(onPressed: () => Navigator.pop(context), child: Text(tr('Zrušiť'))),
      TextButton(
        onPressed: () => Navigator.pop(context, (sleep: _sleep, mood: _mood, note: _note.text)),
        child: Text(tr('Uložiť')),
      ),
    ],
  );
}
