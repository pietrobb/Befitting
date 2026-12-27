import 'package:flutter/material.dart';

import 'add_meal_page.dart';
import 'app_data.dart';
import 'design.dart';
import 'today_page.dart';
import 'tracking.dart';
import 'tracking_page.dart';
import 'weigh_page.dart';

/// Spodné menu: Dnes, Pridať, Pohyb. Štatistiky a Hlasy pribudnú, keď budú hotové.
class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> with WidgetsBindingObserver {
  AppData? _app;
  bool _movement = false;
  bool _asking = false;

  /// Deň posledného otvorenia. Na druhý deň sa začína dneškom, nie dňom prezeraným včera.
  DateTime? _opened;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _open();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _app?.db.close();
    super.dispose();
  }

  Future<void> _open() async {
    final app = await AppData.open(await Tracking.status());
    if (!mounted) return app.db.close();
    setState(() => _app = app);
    await _resumed();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _app != null) _resumed();
  }

  Future<void> _resumed() async {
    final app = _app!;
    if (_opened != app.today) app.showDay(null);
    _opened = app.today;
    app.processWaiting();
    if (_asking || !await app.weightDue(DateTime.now()) || !mounted) return;
    // Rozpísané jedlo ani inú otvorenú obrazovku otázka na váhu neprekryje.
    if (!(ModalRoute.of(context)?.isCurrent ?? true)) return;
    _asking = true;
    await Navigator.push(context, MaterialPageRoute<void>(builder: (_) => WeighPage(app, daily: true)));
    _asking = false;
  }

  /// Ťuknutie na už otvorenú záložku vráti na dnešok.
  void _go({required bool movement}) =>
      movement == _movement ? _app!.showDay(null) : setState(() => _movement = movement);

  @override
  Widget build(BuildContext context) {
    final app = _app;
    if (app == null) return const Scaffold(backgroundColor: Palette.pink);
    return Scaffold(
      backgroundColor: Palette.ink,
      body: _movement ? TrackingPage(app) : TodayPage(app, onMovement: () => setState(() => _movement = true)),
      bottomNavigationBar: ColoredBox(
        color: Palette.ink,
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 80,
            child: Row(
              children: [
                _tab('Dnes', Icons.room_service_outlined, !_movement, () => _go(movement: false)),
                Expanded(
                  child: Center(
                    child: SizedBox.square(
                      dimension: 58,
                      child: IconButton.filled(
                        style: IconButton.styleFrom(backgroundColor: Palette.tomato, foregroundColor: Palette.ink),
                        tooltip: 'Pridať jedlo',
                        onPressed: () =>
                            Navigator.push(context, MaterialPageRoute<void>(builder: (_) => AddMealPage(app))),
                        icon: const Icon(Icons.add_rounded, size: 34),
                      ),
                    ),
                  ),
                ),
                _tab('Pohyb', Icons.landscape_outlined, _movement, () => _go(movement: true)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _tab(String label, IconData icon, bool on, VoidCallback onTap) {
    final color = on ? Palette.pink : Colors.white;
    return Expanded(
      child: Semantics(
        selected: on,
        button: true,
        child: InkResponse(
          onTap: onTap,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            spacing: 4,
            children: [
              Icon(icon, color: color),
              Text(label, style: body(12, weight: 600).copyWith(color: color)),
            ],
          ),
        ),
      ),
    );
  }
}
