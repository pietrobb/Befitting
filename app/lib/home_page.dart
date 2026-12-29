import 'dart:io';

import 'package:befitting_core/befitting_core.dart';
import 'package:befitting_core/database.dart';
import 'package:flutter/material.dart';

import 'add_meal_page.dart';
import 'app_data.dart';
import 'background.dart';
import 'backup.dart';
import 'design.dart';
import 'favorites.dart';
import 'health.dart';
import 'inbox.dart';
import 'meal_page.dart';
import 'outbox.dart';
import 'stats_page.dart';
import 'today_page.dart';
import 'tracking.dart';
import 'tracking_page.dart';
import 'trouble_page.dart';
import 'weigh_page.dart';

enum _Tab { movement, food, stats }

/// Spodné menu: Pohyb, Jedlo, Pridať jedlo, Štatistiky. Hlasy pribudnú s ďalšími postavami.
class HomePage extends StatefulWidget {
  const HomePage({this.keys = const KeyStore(), super.key});

  final KeyStore keys;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> with WidgetsBindingObserver {
  AppData? _app;

  /// Prečo sa dáta nepodarilo otvoriť.
  ({Directory dir, Object error})? _trouble;
  var _tab = _Tab.movement;
  bool _asking = false;

  /// Deň posledného otvorenia. Na druhý deň sa začína dneškom, nie dňom prezeraným včera.
  DateTime? _opened;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    Tracking.onWork((job) async => _app == null || await work(_app!, job));
    _open();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _app?.db.close();
    super.dispose();
  }

  Future<void> _open() async {
    final status = await Tracking.status();
    final AppData app;
    try {
      app = await AppData.open(status, keys: widget.keys);
    } on Object catch (e) {
      if (mounted) setState(() => _trouble = (dir: Directory(status.tracksDir).parent, error: e));
      return;
    }
    if (!mounted) return app.db.close();
    setState(() {
      _app = app;
      _trouble = null;
    });
    app.addListener(app.tellPhone);
    app.tellPhone();
    await _resumed();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _app != null) _resumed();
    if (state == AppLifecycleState.hidden) _app?.tellPhone();
  }

  Future<void> _resumed() async {
    final app = _app!;
    if (_opened != app.today) app.showDay(null);
    _opened = app.today;
    app.processWaiting();
    app.sendProducts();
    app.backUpWeekly(DateTime.now());
    final health = app.syncHealth();
    if (await _openShared(app) || await _openFromWidget(app)) return;
    // Kto sa už dnes zvážil na váhe s Health Connect, otázku nedostane.
    await health.timeout(const Duration(seconds: 3), onTimeout: () => false);
    if (_asking || !await app.weightDue(DateTime.now()) || !mounted) return;
    // Rozpísané jedlo ani inú otvorenú obrazovku otázka na váhu neprekryje.
    if (!(ModalRoute.of(context)?.isCurrent ?? true)) return;
    _asking = true;
    await Navigator.push(context, MaterialPageRoute<void>(builder: (_) => WeighPage(app, daily: true)));
    _asking = false;
  }

  final _shown = <String>{};

  /// Zdieľaný obsah má prednosť pred otázkou na váhu, patrí k dnešku.
  Future<bool> _openShared(AppData app) async {
    final fresh = readInbox(app.dir).where((s) => _shown.add(s.dir.path)).toList();
    if (fresh.isEmpty) return false;
    app.showDay(null);
    for (final s in fresh) {
      if (!mounted) return true;
      await _addMeal(app, shared: s);
    }
    return true;
  }

  /// Po návrate je na obrazovke Jedlo, kde pridané jedlo vidno.
  Future<void> _addMeal(AppData app, {Shared? shared}) {
    setState(() => _tab = _Tab.food);
    return Navigator.push(context, MaterialPageRoute<void>(builder: (_) => AddMealPage(app, shared: shared)));
  }

  /// Widget na ploche alebo pripomienka uzavretia dňa.
  Future<bool> _openFromWidget(AppData app) async {
    final by = await Tracking.launchedBy();
    if (by == null || !mounted) return false;
    app.showDay(null);
    if (by == 'meal') {
      await _addMeal(app);
      return true;
    }
    if (by == 'confirm') {
      final oldest = (await app.db.unconfirmed()).oldest;
      if (!mounted) return true;
      Navigator.popUntil(context, (r) => r.isFirst);
      app.showDay(oldest);
      setState(() => _tab = _Tab.food);
      return true;
    }
    if (by == 'food') {
      setState(() => _tab = _Tab.food);
      return true;
    }
    Navigator.popUntil(context, (r) => r.isFirst);
    if (by.startsWith(_favorite)) {
      setState(() => _tab = _Tab.food);
      await _eatFavorite(app, by.substring(_favorite.length));
      return true;
    }
    setState(() => _tab = _Tab.movement);
    if (!(await Tracking.status()).recording && mounted) await goOut(context, app);
    return true;
  }

  static const _favorite = 'favorite:';

  /// Widget môže ukazovať aj jedlo, ktoré už medzi obľúbenými nie je.
  Future<void> _eatFavorite(AppData app, String id) async {
    final e = (await app.db.favoriteMeals()).where((f) => f.favorite.id == id).firstOrNull;
    if (e == null || !mounted) return;
    final meal = await eatFavorite(ScaffoldMessenger.of(context), app, e, DateTime.now());
    if (meal != null && mounted) {
      await Navigator.push(context, MaterialPageRoute<void>(builder: (_) => MealPage(app, meal)));
    }
  }

  /// Výška ikon v spodnom menu, aby boli popisy v jednom riadku.
  static const _iconBox = 42.0;

  /// Ťuknutie na už otvorenú záložku vráti na dnešok.
  void _go(_Tab tab) => tab == _tab ? _app!.showDay(null) : setState(() => _tab = tab);

  @override
  Widget build(BuildContext context) {
    final app = _app;
    if (_trouble case (:final dir, :final error)?) return TroublePage(dir, error, onRetry: _open);
    if (app == null) return Scaffold(backgroundColor: Palette.pinkPage);
    return Scaffold(
      backgroundColor: Palette.bar,
      body: switch (_tab) {
        _Tab.movement => TrackingPage(app),
        _Tab.food => TodayPage(app, onMovement: () => _go(_Tab.movement)),
        _Tab.stats => StatsPage(app),
      },
      bottomNavigationBar: ColoredBox(
        color: Palette.bar,
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 80,
            child: Row(
              children: [
                _item(_Tab.movement, tr('Pohyb'), Icons.landscape_outlined, Palette.mint),
                _item(_Tab.food, tr('Jedlo'), Icons.room_service_outlined, Palette.pink),
                Expanded(
                  child: Semantics(
                    button: true,
                    child: InkResponse(
                      onTap: () => _addMeal(app),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        spacing: 2,
                        children: [
                          const CircleAvatar(
                            radius: _iconBox / 2,
                            backgroundColor: Palette.tomato,
                            foregroundColor: Palette.onAccent,
                            child: Icon(Icons.add_rounded, size: 28),
                          ),
                          Text(
                            tr('Pridať jedlo'),
                            maxLines: 1,
                            style: body(12, weight: 600).copyWith(color: Colors.white),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                _item(_Tab.stats, tr('Štatistiky'), Icons.bar_chart_rounded, Palette.mustard),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _item(_Tab tab, String label, IconData icon, Color active) {
    final color = tab == _tab ? active : Colors.white;
    return Expanded(
      child: Semantics(
        selected: tab == _tab,
        button: true,
        child: InkResponse(
          onTap: () => _go(tab),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            spacing: 2,
            children: [
              SizedBox(
                height: _iconBox,
                child: Icon(icon, color: color),
              ),
              Text(label, style: body(12, weight: 600).copyWith(color: color)),
            ],
          ),
        ),
      ),
    );
  }
}
