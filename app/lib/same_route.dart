import 'package:befitting_core/befitting_core.dart';
import 'package:flutter/material.dart';

import 'app_data.dart';
import 'design.dart';
import 'pace_view.dart';

/// Porovnanie s predošlými prechodmi tej istej cesty, od tretieho sa dá pomenovať (P4).
class SameRouteCard extends StatelessWidget {
  const SameRouteCard(this.app, this.track, {required this.onOpen, super.key});

  final AppData app;
  final Track track;
  final ValueChanged<Track> onOpen;

  static const _shown = 5;

  Future<void> _name(BuildContext context, String? old) async {
    final answer = await showDialog<String>(context: context, builder: (_) => _NameDialog(old));
    if (answer == null) return;
    answer.isEmpty ? await app.movement.forgetName(track) : await app.movement.name(track, answer);
    app.changed();
  }

  @override
  Widget build(BuildContext context) {
    final passes = app.movement.passesOf(track);
    if (passes.length < 2) return const SizedBox.shrink();
    final name = app.movement.nameOf(track)?.name;
    final order = passes.reversed.toList().indexOf(track) + 1;
    int ms(Track t) => t.pace.moving.inMilliseconds;
    final others = passes.where((t) => t != track);
    final mean = Duration(milliseconds: others.fold(0, (s, t) => s + ms(t)) ~/ others.length);
    final best = passes.reduce((a, b) => ms(b) < ms(a) ? b : a);
    final diff = track.pace.moving - mean;
    final climbs = [
      for (final t in passes)
        if (t.climbing case final c?) c.ascentM,
    ];
    return Container(
      margin: const EdgeInsets.only(top: 14),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      decoration: BoxDecoration(color: Palette.mustardTint, borderRadius: BorderRadius.circular(20)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: Text(name ?? tr('Rovnaká trasa'), style: display(20))),
              if (name != null)
                IconButton(
                  tooltip: tr('Premenovať trasu'),
                  onPressed: () => _name(context, name),
                  icon: const Icon(Icons.edit_outlined),
                ),
            ],
          ),
          Text(
            tr('{0}. prechod z {1}{2}', [
              order,
              passes.length,
              climbs.isEmpty
                  ? ''
                  : tr(', stúpanie zvyčajne {0} m', [(climbs.reduce((a, b) => a + b) / climbs.length).round()]),
            ]),
            style: body(14),
          ),
          const SizedBox(height: 6),
          Text(
            best == track && passes.length > 2
                ? tr('Toto je zatiaľ najrýchlejší prechod.')
                : diff.inSeconds.abs() < 15
                ? tr('V pohybe rovnako dlho ako zvyčajne.')
                : diff.isNegative
                ? tr('V pohybe o {0} kratšie než zvyčajne.', [clock(diff.abs())])
                : tr('V pohybe o {0} dlhšie než zvyčajne.', [clock(diff.abs())]),
            style: body(15, weight: 700),
          ),
          const SizedBox(height: 4),
          for (final t in passes.take(_shown))
            InkWell(
              onTap: t == track ? null : () => onOpen(t),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${fullDate(t.localStart)}${t == best ? tr(', najrýchlejšie') : ''}',
                        style: body(14, weight: t == track ? 700 : 500),
                      ),
                    ),
                    Text(clock(t.pace.moving), style: body(14, weight: 700)),
                  ],
                ),
              ),
            ),
          if (name == null && passes.length >= 3)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: () => _name(context, null),
                icon: const Icon(Icons.label_outline_rounded),
                label: Text(tr('Pomenovať trasu'), style: body(15, weight: 700)),
              ),
            ),
        ],
      ),
    );
  }
}

/// Vráti názov, prázdny text = názov zabudnúť.
class _NameDialog extends StatefulWidget {
  const _NameDialog(this.old);

  final String? old;

  @override
  State<_NameDialog> createState() => _NameDialogState();
}

class _NameDialogState extends State<_NameDialog> {
  late final _name = TextEditingController(text: widget.old);

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(tr('Názov trasy')),
    content: TextField(
      controller: _name,
      autofocus: true,
      maxLength: 40,
      textCapitalization: TextCapitalization.sentences,
      decoration: InputDecoration(hintText: tr('Napríklad: Okolo jazera')),
      onChanged: (_) => setState(() {}),
    ),
    actions: [
      if (widget.old != null) TextButton(onPressed: () => Navigator.pop(context, ''), child: Text(tr('Zabudnúť'))),
      TextButton(onPressed: () => Navigator.pop(context), child: Text(tr('Zrušiť'))),
      TextButton(
        onPressed: _name.text.trim().isEmpty ? null : () => Navigator.pop(context, _name.text.trim()),
        child: Text(tr('Uložiť')),
      ),
    ],
  );
}
