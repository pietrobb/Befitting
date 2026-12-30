import 'dart:io';

import 'package:befitting_core/befitting_core.dart';
import 'package:flutter/material.dart';

import 'app_data.dart';
import 'design.dart';
import 'heart_page.dart';
import 'settings_ui.dart';
import 'track_view.dart';
import 'tracking.dart';

/// Automatické sledovanie, povolenia a spotreba batérie.
class TrackingSettingsPage extends StatefulWidget {
  const TrackingSettingsPage(this.app, {super.key});

  final AppData app;

  @override
  State<TrackingSettingsPage> createState() => _TrackingSettingsPageState();
}

class _TrackingSettingsPageState extends State<TrackingSettingsPage> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.app.movement.refresh();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// Návrat zo systémovej otázky na povolenie.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) widget.app.movement.refresh();
  }

  static String _percent(double? v, String per) => v == null ? tr('zatiaľ málo dát') : '${number(v)} % $per';

  @override
  Widget build(BuildContext context) {
    final movement = widget.app.movement;
    return ListenableBuilder(
      listenable: movement,
      builder: (context, _) {
        final s = movement.status;
        if (s == null) return SettingsScaffold(tr('Sledovanie pohybu'), null);
        return SettingsScaffold(tr('Sledovanie pohybu'), [
          const SizedBox(height: 8),
          SettingsSwitch(
            tr('Zaznamenávať chôdzu automaticky'),
            s.enabled,
            (on) async {
              await Tracking.setEnabled(on);
              await movement.refresh();
            },
            note: tr('Bez toho sa trasa zapíše len po ťuknutí na „Idem von“ a kroky za deň sa nerátajú.'),
          ),
          if (!Platform.isIOS)
            SettingsAction(
              Icons.favorite_border_rounded,
              tr('Snímač tepu'),
              s.heart.name ?? tr('Hrudný pás alebo náramok s Bluetooth'),
              () async {
                await Navigator.push(context, MaterialPageRoute<void>(builder: (_) => const HeartPage()));
                await movement.refresh();
              },
            ),
          SettingsTitle(tr('Povolenia')),
          if (s.problems.isEmpty) Text(tr('Všetko potrebné je povolené.'), style: body(15)),
          for (final p in s.problems)
            ProblemRow(p, () async {
              await fixProblem(context, p);
              await movement.refresh();
            }),
          SettingsTitle(tr('Batéria')),
          Text(
            tr('Pri zázname {0}, v pokoji {1}.\n{2}', [
              _percent(movement.battery.activePercentPerHour, tr('za hodinu')),
              _percent(movement.battery.idlePercentPerDay, tr('za deň')),
              s.phone,
            ]),
            style: body(15),
          ),
          SettingsTitle(tr('Keď sledovanie nefunguje')),
          SettingsAction(
            Icons.bug_report_outlined,
            tr('Poslať podklady na kontrolu'),
            tr('Súbory trás a denník batérie. Obsahujú presné miesta, kde ste boli.'),
            Tracking.share,
          ),
        ]);
      },
    );
  }
}

/// Google žiada, aby appka pred otázkou na polohu „vždy“ sama vysvetlila, načo ju zbiera.
Future<void> fixProblem(BuildContext context, TrackingProblem problem) async {
  if (problem.fix == 'background' && !Platform.isIOS) {
    final agreed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(tr('Poloha aj pri zavretej appke')),
        content: SingleChildScrollView(
          child: Text(
            tr(
              'Befitting zaznamenáva polohu, aby sám uložil trasu, vzdialenosť a stúpanie vašej chôdze, aj keď je appka zavretá alebo ju nepoužívate. Trasy zostávajú v telefóne.',
            ),
            style: body(16),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: Text(tr('Zrušiť'))),
          TextButton(onPressed: () => Navigator.pop(context, true), child: Text(tr('Pokračovať'))),
        ],
      ),
    );
    if (agreed != true) return;
  }
  await Tracking.fix(problem.fix!);
}

/// Čo sledovaniu bráni a tlačidlo na nápravu.
class ProblemRow extends StatelessWidget {
  const ProblemRow(this.problem, this.onFix, {super.key});

  final TrackingProblem problem;
  final VoidCallback onFix;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 8),
    padding: const EdgeInsets.fromLTRB(16, 10, 10, 10),
    constraints: const BoxConstraints(minHeight: 64),
    decoration: BoxDecoration(color: Palette.tomatoTint, borderRadius: BorderRadius.circular(20)),
    child: Row(
      spacing: 10,
      children: [
        Expanded(child: Text(problem.text, style: body(15, weight: 600))),
        if (problem.fix != null)
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
            onPressed: onFix,
            child: Text(tr('Opraviť'), style: body(15, weight: 700).copyWith(color: Palette.onInk)),
          ),
      ],
    ),
  );
}
