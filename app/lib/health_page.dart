import 'package:befitting_core/befitting_core.dart';
import 'package:befitting_core/database.dart';
import 'package:flutter/material.dart';

import 'app_data.dart';
import 'design.dart';
import 'health.dart';
import 'settings_ui.dart';

/// Čo sa preberá z Health Connect alebo z appky Zdravie a ako sa to vypne.
class HealthPage extends StatefulWidget {
  const HealthPage(this.app, {super.key});

  final AppData app;

  @override
  State<HealthPage> createState() => _HealthPageState();
}

class _HealthPageState extends State<HealthPage> with WidgetsBindingObserver {
  AppData get _app => widget.app;

  HealthStatus? _status;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _check();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// Povolenia sa menia mimo appky.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _check();
  }

  Future<void> _check() async {
    final s = await Health.status();
    if (mounted) setState(() => _status = s);
  }

  void _say(String text) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));

  Future<void> _switch(bool on) async {
    setState(() => _busy = true);
    try {
      await (on ? _turnOn() : _turnOff());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _turnOn() async {
    final s = await Health.ask();
    if (!mounted) return;
    setState(() => _status = s);
    if (!Health.apple && s.granted.isEmpty) {
      return _say(tr('Nič nie je povolené. Povoliť sa to dá v Health Connect cez „Zmeniť povolenia“.'));
    }
    _app.healthOn = true;
    if (!await _app.syncHealth() && mounted) {
      _say(tr('Údaje sa nepodarilo načítať, skúsi sa to pri ďalšom otvorení appky.'));
    }
  }

  Future<void> _turnOff() async {
    var forget = false;
    if (await _app.db.hasHealth()) {
      if (!mounted) return;
      final answer = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(tr('Prestať preberať údaje?')),
          content: SingleChildScrollView(
            child: Text(tr('Čo už appka prevzala, môže v nej zostať, alebo to zmaže.'), style: body(15)),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: Text(tr('Zrušiť'))),
            TextButton(onPressed: () => Navigator.pop(context, true), child: Text(tr('Zmazať prevzaté'))),
            TextButton(onPressed: () => Navigator.pop(context, false), child: Text(tr('Ponechať'))),
          ],
        ),
      );
      if (answer == null) return;
      forget = answer;
    }
    await _app.stopHealth(forget: forget);
  }

  Widget _type(HealthType t) {
    final (icon, label, note) = switch (t) {
      HealthType.steps => (
        Icons.directions_walk_rounded,
        tr('Kroky'),
        tr('S krokmi telefónu sa nesčítajú, platí vyššie číslo.'),
      ),
      HealthType.weight => (
        Icons.monitor_weight_outlined,
        tr('Váha'),
        tr('Prvé váženie dňa. Keď váhu v ten deň zapíšete sami, platí vaša.'),
      ),
      HealthType.heart => (Icons.favorite_border_rounded, tr('Tep'), tr('Ukáže sa v štatistikách.')),
      HealthType.sleep => (
        Icons.bedtime_outlined,
        tr('Spánok'),
        tr('Ukáže sa v štatistikách. Noc patrí dňu, v ktorom ste sa zobudili.'),
      ),
    };
    final on = _status!.granted.contains(t);
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon, color: Palette.ink),
      title: Text(label, style: body(16, weight: 600)),
      subtitle: Text(on ? note : tr('Nie je povolené.'), style: body(13)),
      trailing: on && !Health.apple ? Icon(Icons.check_rounded, color: Palette.ink) : null,
    );
  }

  @override
  Widget build(BuildContext context) => SettingsScaffold(
    Health.name,
    _status == null
        ? null
        : [
            const SizedBox(height: 8),
            Text(
              Health.apple
                  ? tr(
                      'iPhone, hodinky, váhy a iné appky zapisujú údaje do appky Zdravie. Befitting z nej len číta, a len to, čo povolíte. Údaje zostanú v tomto telefóne a vo vašich zálohách.',
                    )
                  : tr(
                      'Do Health Connect zapisujú údaje hodinky, váhy a iné appky v telefóne. Befitting z neho len číta, a len to, čo povolíte. Údaje zostanú v tomto telefóne a vo vašich zálohách.',
                    ),
              style: body(15),
            ),
            const SizedBox(height: 8),
            ...switch (_status!.state) {
              HealthState.missing => [
                const SizedBox(height: 8),
                Text(tr('Tento telefón Health Connect nemá.'), style: body(15, weight: 600)),
              ],
              HealthState.update => [
                SettingsAction(
                  Icons.download_rounded,
                  tr('Nainštalovať Health Connect'),
                  tr('V telefóne chýba alebo je starý.'),
                  Health.openSettings,
                ),
              ],
              HealthState.ready => [
                SettingsSwitch(tr('Preberať údaje'), _app.healthOn, _busy ? null : _switch),
                if (_app.healthOn) ...[SettingsTitle(tr('Čo sa preberá')), for (final t in HealthType.values) _type(t)],
                if (!Health.apple)
                  SettingsAction(Icons.tune_rounded, tr('Zmeniť povolenia'), null, Health.openSettings)
                else if (_app.healthOn && _status!.granted.isEmpty) // Po obnove zo zálohy z iného telefónu.
                  SettingsAction(Icons.tune_rounded, tr('Zmeniť povolenia'), null, _turnOn)
                else if (_app.healthOn) ...[
                  SettingsAction(Icons.open_in_new_rounded, tr('Otvoriť Zdravie'), null, Health.openSettings),
                  SettingsNote(
                    tr(
                      'iPhone appkám neprezradí, čo ste im povolili. Ak niektorý údaj chýba, ťuknite v appke Zdravie na svoj profil, potom na Apky a na Befitting.',
                    ),
                  ),
                ],
                SettingsNote(
                  tr(
                    'Údaje sa načítajú pri otvorení appky, najviac {0} dní dozadu. Kroky, tep ani spánok nemenia energiu dňa, tú appka ráta z trás.',
                    [AppHealth.days],
                  ),
                ),
              ],
            },
          ],
  );
}
