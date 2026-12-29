import 'dart:io';

import 'package:befitting_core/befitting_core.dart';
import 'package:befitting_core/database.dart';
import 'package:flutter/material.dart';

import 'app_data.dart';
import 'design.dart';
import 'track_view.dart';

/// Koľko obľúbených jedál sa zmestí do widgetu.
const widgetFavorites = 3;

void _tell(ScaffoldMessengerState bar, String text, String back, Future<void> Function() undo) => bar
  ..hideCurrentSnackBar()
  ..showSnackBar(
    SnackBar(
      persist: false,
      content: Text(text),
      action: SnackBarAction(label: back, onPressed: undo),
    ),
  );

/// Zapíše obľúbené jedlo. Vráti jedlo, ktoré treba ešte potvrdiť, `null` = je zapísané a ponúka sa vrátenie.
Future<String?> eatFavorite(
  ScaffoldMessengerState bar,
  AppData app,
  FavoriteEntry e,
  DateTime at, {
  bool review = false,
}) async {
  final (:meal, :confirmed) = await app.db.eatFavorite(e, at, review: review);
  app.changed();
  if (!confirmed) return meal;
  _tell(
    bar,
    tr('Zapísané: {0}, {1} kcal', [e.favorite.name, grouped(e.total.kcal.round())]),
    tr('Zrušiť zápis'),
    () async {
      await app.db.trash(app.db.meals, meal, DateTime.now());
      app.changed();
    },
  );
  return null;
}

/// Opýta sa na názov a zapamätá jedlo medzi obľúbené.
Future<void> addFavorite(BuildContext context, AppData app, MealEntry e) async {
  final name = await _askName(context, e.title);
  if (name == null) return;
  await app.db.saveFavorite(e, name, DateTime.now());
  app.changed();
}

Future<void> removeFavorite(ScaffoldMessengerState bar, AppData app, Favorite f, VoidCallback onChange) async {
  Future<void> change(Future<void> what) async {
    await what;
    app.changed();
    onChange();
  }

  await change(app.db.trash(app.db.favorites, f.id, DateTime.now()));
  _tell(
    bar,
    tr('Odobraté z obľúbených: {0}', [f.name]),
    tr('Vrátiť'),
    () => change(app.db.restore(app.db.favorites, f.id)),
  );
}

Future<String?> _askName(BuildContext context, String name) =>
    showDialog<String>(context: context, builder: (_) => _NameDialog(name));

enum _Choice { review, first, rename, remove }

/// Obľúbené jedlá: ťuknutie zapíše, ponuka vedľa jedlo upraví.
class FavoriteList extends StatelessWidget {
  const FavoriteList(this.app, this.favorites, {required this.onEat, required this.onChange, super.key});

  final AppData app;
  final List<FavoriteEntry> favorites;
  final void Function(FavoriteEntry e, {bool review}) onEat;
  final VoidCallback onChange;

  Future<void> _do(BuildContext context, _Choice c, FavoriteEntry e) async {
    final id = e.favorite.id;
    switch (c) {
      case _Choice.review:
        return onEat(e, review: true);
      case _Choice.remove:
        return removeFavorite(ScaffoldMessenger.of(context), app, e.favorite, onChange);
      case _Choice.first:
        await app.db.favoriteFirst(id);
      case _Choice.rename:
        final name = await _askName(context, e.favorite.name);
        if (name == null) return;
        await app.db.renameFavorite(id, name);
    }
    app.changed();
    onChange();
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(tr('Obľúbené'), style: display(20)),
      if (Platform.isAndroid)
        Text(tr('Prvé tri ponúkne aj widget na ploche, keď ho zväčšíte na výšku.'), style: body(13))
      else if (Platform.isIOS)
        Text(tr('Prvé tri ponúkne aj veľký widget na ploche.'), style: body(13)),
      for (final e in favorites)
        ListTile(
          contentPadding: EdgeInsets.zero,
          onTap: () => onEat(e),
          title: Text(e.favorite.name, maxLines: 2, overflow: TextOverflow.ellipsis, style: body(16, weight: 600)),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('${e.exact ? '' : '≈ '}${grouped(e.total.kcal.round())}', style: display(18)),
              PopupMenuButton<_Choice>(
                onSelected: (c) => _do(context, c, e),
                itemBuilder: (_) => [
                  for (final (c, label) in [
                    (_Choice.review, tr('Upraviť pred zápisom')),
                    if (e != favorites.first) (_Choice.first, tr('Dať na začiatok')),
                    (_Choice.rename, tr('Premenovať')),
                    (_Choice.remove, tr('Odobrať z obľúbených')),
                  ])
                    PopupMenuItem(value: c, child: Text(label)),
                ],
              ),
            ],
          ),
        ),
    ],
  );
}

class _NameDialog extends StatefulWidget {
  const _NameDialog(this.name);

  final String name;

  @override
  State<_NameDialog> createState() => _NameDialogState();
}

class _NameDialogState extends State<_NameDialog> {
  late final _name = TextEditingController(text: widget.name)
    ..selection = TextSelection(baseOffset: 0, extentOffset: widget.name.length);

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(tr('Názov obľúbeného jedla')),
    content: TextField(
      controller: _name,
      autofocus: true,
      textCapitalization: TextCapitalization.sentences,
      onChanged: (_) => setState(() {}),
    ),
    actions: [
      TextButton(onPressed: () => Navigator.pop(context), child: Text(tr('Zrušiť'))),
      TextButton(
        onPressed: _name.text.trim().isEmpty ? null : () => Navigator.pop(context, _name.text.trim()),
        child: Text(tr('Uložiť')),
      ),
    ],
  );
}
