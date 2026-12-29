import 'package:befitting_core/befitting_core.dart';
import 'package:befitting_core/database.dart';
import 'package:flutter/material.dart';

import 'app_data.dart';
import 'design.dart';
import 'settings_ui.dart';
import 'track_view.dart';
import 'tracking.dart';

/// Zmazané jedlá, trasy, merania, potraviny, recepty a obľúbené, kým z telefónu nezmiznú natrvalo.
class TrashPage extends StatefulWidget {
  const TrashPage(this.app, {super.key});

  final AppData app;

  @override
  State<TrashPage> createState() => _TrashPageState();
}

class _TrashPageState extends State<TrashPage> {
  AppData get _app => widget.app;

  /// Od naposledy zmazaného, trasa ako [Track].
  List<Trashed>? _all;

  @override
  void initState() {
    super.initState();
    _load();
  }

  static DateTime _gone(Trashed t) => t.at.add(const Duration(days: BefittingDb.trashDays));

  Future<void> _load() async {
    final dir = (_app.movement.status ?? await Tracking.status()).tracksDir;
    final now = DateTime.now();
    final all = <Trashed>[
      // Potravina zo živého receptu v databáze zostáva dlhšie, v koši už nie.
      for (final t in await _app.db.trashed())
        if (_gone(t).isAfter(now)) t,
      for (final (:track, :at) in await Tracking.trashed(dir)) (record: track, at: at),
    ]..sort((a, b) => b.at.compareTo(a.at));
    if (mounted) setState(() => _all = all);
  }

  Future<void> _restore(Trashed t) async {
    final bar = ScaffoldMessenger.of(context);
    final (_, name, _) = _show(t.record);
    switch (t.record) {
      case final Track track:
        await _app.movement.restore(track, t.at);
      case final record:
        await _app.db.restoreTrashed(record, DateTime.now());
    }
    _app.changed();
    await _load();
    bar
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(tr('Obnovené: {0}', [name]))));
  }

  /// Ikona, názov a podrobnosť, podľa ktorej sa záznam spozná.
  (IconData, String, String) _show(Object record) {
    String kcal(double v) => '${grouped(v.round())} ${tr('kcal')}';
    String day(String key) => shortDate(dayFromKey(key), _app.today);
    return switch (record) {
      final Track t => (
        Icons.landscape_outlined,
        trackTitle(t),
        [
          '${shortDate(t.day, _app.today)} ${hourMinute(t.localStart)}',
          if (t.hasDistance) kmText(t.distanceM),
        ].join(', '),
      ),
      final MealEntry e => (
        Icons.room_service_outlined,
        e.title,
        '${day(e.meal.day)} ${hourMinute(e.localTime)}, ${kcal(e.total.kcal)}',
      ),
      final BodyMeasure m when m.kind == MeasureKind.weight => (
        Icons.monitor_weight_outlined,
        tr('Váha {0}', [day(m.day)]),
        '${number(m.value)} ${tr('kg')}',
      ),
      final BodyMeasure m => (Icons.straighten_rounded, tr('Pás {0}', [day(m.day)]), '${number(m.value)} ${tr('cm')}'),
      final Food f => (
        Icons.shopping_basket_outlined,
        f.name,
        tr('{0} kcal na 100 {1}{2}', [f.kcal.round(), tr(f.unit.name), '']),
      ),
      final Recipe r => (Icons.soup_kitchen_outlined, r.name, tr('Recepty z hrnca')),
      final Favorite f => (Icons.star_outline_rounded, f.name, tr('Obľúbené')),
      _ => throw ArgumentError.value(record),
    };
  }

  @override
  Widget build(BuildContext context) => SettingsScaffold(
    tr('Kôš'),
    _all == null
        ? null
        : [
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(
                _all!.isEmpty
                    ? tr('Kôš je prázdny. Čo zmažete, tu na vás počká 30 dní.')
                    : tr('Zmazané záznamy tu na vás počkajú 30 dní, potom z telefónu zmiznú natrvalo.'),
                style: body(15),
              ),
            ),
            for (final t in _all!) _row(t),
          ],
  );

  Widget _row(Trashed t) {
    final (icon, name, detail) = _show(t.record);
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon, color: Palette.ink),
      title: Text(name, maxLines: 2, overflow: TextOverflow.ellipsis, style: body(16, weight: 600)),
      subtitle: Text('$detail\n${tr('zmizne {0}', [shortDate(_gone(t), DateTime.now())])}', style: body(13)),
      trailing: IconButton(
        tooltip: tr('Obnoviť {0}', [name]),
        color: Palette.ink,
        onPressed: () => _restore(t),
        icon: const Icon(Icons.restore_from_trash_outlined),
      ),
    );
  }
}
