import 'dart:async';

import 'package:befitting_core/befitting_core.dart';
import 'package:flutter/material.dart';

import 'design.dart';
import 'settings_ui.dart';
import 'tracking.dart';

/// Pripojenie snímača tepu. Kým je otvorená, ukazuje tep naživo.
class HeartPage extends StatefulWidget {
  const HeartPage({super.key});

  @override
  State<HeartPage> createState() => _HeartPageState();
}

class _HeartPageState extends State<HeartPage> with WidgetsBindingObserver {
  HeartStatus? _status;
  bool _searched = false;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _open();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    Tracking.heart('close');
    super.dispose();
  }

  /// Na pozadí snímač potrebuje len záznam trasy.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _open();
    if (state == AppLifecycleState.paused) {
      _timer?.cancel();
      Tracking.heart('close');
    }
  }

  void _open() {
    _timer?.cancel();
    _do('open');
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _do('state'));
  }

  Future<void> _do(String what, {String? address, String? name}) async {
    final s = await Tracking.heart(what, address: address, name: name);
    if (mounted) setState(() => _status = s);
  }

  void _search() {
    _searched = true;
    _do('search');
  }

  @override
  Widget build(BuildContext context) {
    final s = _status;
    return SettingsScaffold(
      tr('Snímač tepu'),
      s == null
          ? null
          : [
              const SizedBox(height: 8),
              Text(
                tr(
                  'Pripojiť sa dá hrudný pás alebo náramok, ktorý vysiela tep cez Bluetooth. Pri zázname sa potom pripojí sám a tep sa uloží k trase.',
                ),
                style: body(15),
              ),
              const SizedBox(height: 8),
              Text(tr('So skutočným snímačom to ešte nie je vyskúšané.'), style: body(15, weight: 600)),
              const SizedBox(height: 14),
              ...switch (s.state) {
                'missing' => [Text(tr('Tento telefón nemá Bluetooth.'), style: body(15, weight: 600))],
                'denied' => [
                  Notice(
                    tr('Bez povolenia sa snímač nedá nájsť.'),
                    action: tr('Povoliť'),
                    onAction: () => _do('allow'),
                  ),
                ],
                'off' => [Notice(tr('Bluetooth je vypnuté.'), action: tr('Zapnúť'), onAction: () => _do('turnOn'))],
                _ => _ready(s),
              },
              SettingsNote(
                tr(
                  'Kalórie ani cieľ tep nemení, tie sa rátajú z trasy a stúpania. Pri trase uvidíte odhad podľa tepu na porovnanie.',
                ),
              ),
            ],
    );
  }

  List<Widget> _ready(HeartStatus s) => [
    if (s.name case final name? when !s.searching) ...[
      Text(name, style: body(17, weight: 700)),
      if (s.bpm case final bpm?)
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          spacing: 10,
          children: [
            Icon(Icons.favorite_rounded, color: Palette.tomato, size: 34),
            Text('$bpm', style: display(56, weight: 800)),
            Flexible(child: Text(tr('tepov/min'), style: body(16, weight: 600))),
          ],
        )
      else
        Text(
          s.connected ? tr('Pripojený, čakám na tep. Snímač sa musí dotýkať kože.') : tr('Hľadám ho, nasaďte si ho.'),
          style: body(15),
        ),
      SettingsAction(Icons.link_off_rounded, tr('Zabudnúť snímač'), null, () => _do('forget')),
    ],
    if (s.searching) ...[
      Text(tr('Hľadám snímače v okolí…'), style: body(15, weight: 600)),
      const SizedBox(height: 10),
      const LinearProgressIndicator(),
    ] else
      SettingsAction(
        Icons.bluetooth_searching_rounded,
        s.name == null ? tr('Hľadať snímač') : tr('Hľadať iný snímač'),
        tr('Najprv si ho nasaďte. Spojený s inou appkou alebo hodinkami sa nemusí ozvať.'),
        _search,
      ),
    if (_searched)
      for (final f in s.found)
        SettingsAction(
          Icons.favorite_border_rounded,
          f.name,
          tr('Ťuknutím pripojiť'),
          () => _do('pick', address: f.address, name: f.name),
        ),
    if (_searched && !s.searching && s.found.isEmpty)
      Text(tr('Žiadny snímač sa neozval.'), style: body(15, weight: 600)),
  ];
}
