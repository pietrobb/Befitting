import 'package:befitting_core/befitting_core.dart';
import 'package:befitting_core/database.dart';
import 'package:flutter/material.dart';

import 'app_data.dart';
import 'day_bar.dart';
import 'design.dart';
import 'meal_page.dart';
import 'track_view.dart';

/// Všetky zapísané jedlá od najnovšieho s hľadaním. Ťuknutie jedlo otvorí, tlačidlo vedľa ho zopakuje.
class MealSearchPage extends StatefulWidget {
  const MealSearchPage(this.app, {this.day, super.key});

  final AppData app;

  /// Deň, do ktorého sa jedlo zopakuje, `null` = prezeraný.
  final DateTime? day;

  @override
  State<MealSearchPage> createState() => _MealSearchPageState();
}

class _MealSearchPageState extends State<MealSearchPage> {
  AppData get _app => widget.app;

  /// Koľko jedál sa číta naraz, ďalšie až pri posúvaní.
  static const _page = 30;

  final _query = TextEditingController();
  List<MealText>? _all;
  List<MealText> _found = const [];
  List<MealEntry> _shown = const [];

  /// Číslo posledného načítania. Odpoveď na staršie hľadanie sa zahodí.
  int _asked = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final all = await _app.db.mealTexts();
    if (!mounted) return;
    _all = all;
    await _search();
  }

  Future<void> _search() {
    _found = searchMeals(_query.text, _all ?? const []);
    return _read(_shown.length < _page ? _page : _shown.length);
  }

  Future<void> _read(int count) async {
    final asked = ++_asked;
    final shown = await _app.db.mealsByIds([for (final m in _found.take(count)) m.id]);
    if (mounted && asked == _asked) setState(() => _shown = shown);
  }

  Future<void> _open(MealEntry e) async {
    await Navigator.push(context, MaterialPageRoute<void>(builder: (_) => MealPage(_app, e.meal.id)));
    await _load();
  }

  /// Po potvrdení kópie sa ide na úvod, kde ju vidno, nie späť do hľadania.
  Future<void> _repeat(MealEntry e) async {
    final id = await _app.db.copyMeal(e, _app.timeOn(widget.day ?? _app.day));
    if (!mounted) return;
    await Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute<void>(builder: (_) => MealPage(_app, id)),
      (r) => r.isFirst,
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      backgroundColor: Palette.tomato,
      title: TextField(
        controller: _query,
        autofocus: true,
        style: body(18, weight: 600),
        onChanged: (_) => _search(),
        decoration: InputDecoration(hintText: tr('Hľadať v jedlách'), border: InputBorder.none),
      ),
    ),
    body: _all == null
        ? null
        : _found.isEmpty
        ? Padding(
            padding: const EdgeInsets.all(20),
            child: Text(
              _all!.isEmpty ? tr('Zatiaľ nie je zapísané žiadne jedlo.') : tr('Také jedlo v denníku nie je.'),
              style: body(16),
            ),
          )
        : ListView.builder(
            padding: EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom),
            itemCount: _shown.length,
            itemBuilder: (context, i) {
              if (i == _shown.length - 1 && _shown.length < _found.length) {
                WidgetsBinding.instance.addPostFrameCallback((_) => _read(i + 1 + _page));
              }
              return _row(_shown[i]);
            },
          ),
  );

  Widget _row(MealEntry e) {
    final day = dayFromKey(e.meal.day);
    return ListTile(
      onTap: () => _open(e),
      title: Text(e.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: body(16, weight: 600)),
      subtitle: Text(
        '${weekdayName(day)} ${shortDate(day, _app.today)}, ${hourMinute(e.localTime)}',
        style: body(13),
      ),
      trailing: e.items.isEmpty
          ? null
          : Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(grouped(e.total.kcal.round()), style: display(18)),
                IconButton(
                  tooltip: tr('Zopakovať'),
                  color: Palette.ink,
                  onPressed: () => _repeat(e),
                  icon: const Icon(Icons.replay_rounded),
                ),
              ],
            ),
    );
  }
}
