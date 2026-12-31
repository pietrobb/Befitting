import 'package:befitting_core/befitting_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'app_data.dart';
import 'design.dart';
import 'settings_ui.dart';
import 'voice.dart';

/// Postava s hláškou v bubline. Bez hlášky mlčí a miesto nezaberá.
class Commentator extends StatelessWidget {
  const Commentator(this.line, this.who, {this.bubble, super.key});

  final String? line;
  final Persona who;

  /// Podklad hlášky, `null` = farba karty.
  final Color? bubble;

  @override
  Widget build(BuildContext context) => line == null
      ? const SizedBox.shrink()
      : Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          spacing: 14,
          children: [
            Portrait(who, width: 84),
            Expanded(
              child: Container(
                margin: const EdgeInsets.only(bottom: 6),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: bubble ?? Palette.surface,
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(20),
                    topRight: Radius.circular(20),
                    bottomRight: Radius.circular(20),
                    bottomLeft: Radius.circular(4),
                  ),
                ),
                child: Text(line!, style: voice.copyWith(fontSize: 18)),
              ),
            ),
          ],
        );
}

class Portrait extends StatelessWidget {
  const Portrait(this.who, {required this.width, super.key});

  final Persona who;
  final double width;

  @override
  Widget build(BuildContext context) => who == Persona.nobody
      ? SizedBox(
          width: width,
          child: Icon(Icons.voice_over_off_outlined, size: width * 0.6, color: Palette.ink),
        )
      : SvgPicture(
          SvgAssetLoader('assets/people/${who.name}.svg', colorMapper: Palette.dark ? const _LighterCoat() : null),
          width: width,
          semanticsLabel: personaName(who),
        );
}

/// Tmavý kabát by na tmavej obrazovke nebolo vidno.
class _LighterCoat extends ColorMapper {
  const _LighterCoat();

  @override
  Color substitute(String? id, String elementName, String attributeName, Color color) =>
      elementName == 'path' && attributeName == 'fill' && color == Palette.onAccent ? const Color(0xFF7A6496) : color;
}

/// Kto deň komentuje a čo všetko si smie dovoliť.
class CommentatorPage extends StatefulWidget {
  const CommentatorPage(this.app, {super.key});

  final AppData app;

  @override
  State<CommentatorPage> createState() => _CommentatorPageState();
}

class _CommentatorPageState extends State<CommentatorPage> {
  Voice get _voice => widget.app.voice;

  void _change(VoidCallback change) {
    setState(change);
    widget.app
      ..saveVoice()
      ..changed();
  }

  @override
  Widget build(BuildContext context) => SettingsScaffold(tr('Komentátor'), [
    const SizedBox(height: 8),
    for (final p in _voice.choices)
      ListTile(
        contentPadding: EdgeInsets.zero,
        minTileHeight: 72,
        selected: _voice.who == p,
        leading: ExcludeSemantics(child: Portrait(p, width: 52)),
        title: Text(personaName(p), style: body(17, weight: _voice.who == p ? 700 : 500)),
        subtitle: p == Persona.nobody ? Text(tr('Len vecné texty.'), style: body(13)) : null,
        trailing: _voice.who == p ? Icon(Icons.check_rounded, color: Palette.ink) : null,
        onTap: () => _change(() => _voice.chosen = p),
      ),
    if (_voice.who != Persona.nobody) ...[
      SettingsTitle(tr('Čo si smie dovoliť')),
      if (_voice.canBeRough)
        SettingsSwitch(
          tr('Drsnejšie hlášky'),
          _voice.rough,
          (on) => _change(() => _voice.rough = on),
          note: tr('Postavy smú aj zahrešiť.'),
        ),
      if (_voice.canTease)
        SettingsSwitch(
          tr('Uťahovať si z mojej postavy'),
          _voice.teasing,
          (on) => _change(() => _voice.teasing = on),
          note: tr('Napríklad „tučko“. Len ak máte podľa výšky a váhy BMI aspoň 25.'),
        ),
      SettingsSwitch(
        tr('Mám psa'),
        _voice.hasDog,
        (on) => _change(() => _voice.hasDog = on),
        note: tr('Komentátor ho smie spomenúť.'),
      ),
    ],
  ]);
}
