import 'package:flutter/material.dart';

import 'app_data.dart';
import 'design.dart';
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

  static String _percent(double? v, String per) => v == null ? 'zatiaľ málo dát' : '${number(v)} % $per';

  @override
  Widget build(BuildContext context) {
    final movement = widget.app.movement;
    return ListenableBuilder(
      listenable: movement,
      builder: (context, _) {
        final s = movement.status;
        if (s == null) return const SettingsScaffold('Sledovanie pohybu', null);
        return SettingsScaffold('Sledovanie pohybu', [
          const SizedBox(height: 8),
          SettingsSwitch(
            'Zaznamenávať chôdzu automaticky',
            s.enabled,
            (on) async {
              await Tracking.setEnabled(on);
              await movement.refresh();
            },
            note: 'Bez toho sa trasa zapíše len po ťuknutí na „Idem von“ a kroky za deň sa nerátajú.',
          ),
          const SettingsTitle('Povolenia'),
          if (s.problems.isEmpty) Text('Všetko potrebné je povolené.', style: body(15)),
          for (final p in s.problems)
            ProblemRow(p, () async {
              await Tracking.fix(p.fix!);
              await movement.refresh();
            }),
          const SettingsTitle('Batéria'),
          Text(
            'Pri zázname ${_percent(movement.battery.activePercentPerHour, 'za hodinu')}, '
            'v pokoji ${_percent(movement.battery.idlePercentPerDay, 'za deň')}.\n${s.phone}',
            style: body(15),
          ),
          const SettingsTitle('Keď sledovanie nefunguje'),
          SettingsAction(
            Icons.bug_report_outlined,
            'Poslať podklady na kontrolu',
            'Súbory trás a denník batérie. Obsahujú presné miesta, kde ste boli.',
            Tracking.share,
          ),
        ]);
      },
    );
  }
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
            child: Text('Opraviť', style: body(15, weight: 700).copyWith(color: Colors.white)),
          ),
      ],
    ),
  );
}
