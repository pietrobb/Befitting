import 'dart:io';

import 'package:befitting_core/befitting_core.dart';
import 'package:flutter/material.dart';

import 'app_data.dart';
import 'settings_ui.dart';
import 'tracking.dart';

/// Najviac dve pripomienky denne. Nepotvrdené jedlá ohlási pri zapnutom uzavretí dňa pripomienka uzavretia.
class RemindersPage extends StatefulWidget {
  const RemindersPage(this.app, {super.key});

  final AppData app;

  @override
  State<RemindersPage> createState() => _RemindersPageState();
}

class _RemindersPageState extends State<RemindersPage> {
  AppData get _app => widget.app;

  Future<void> _set(void Function() change) async {
    setState(change);
    await _app.tellPhone();
    if (!(await Tracking.status()).notificationsAllowed) await Tracking.fix('notifications');
  }

  List<Widget> _reminder(String label, String note, int usual, int? now, ValueChanged<int?> set, {bool time = true}) =>
      [
        SettingsSwitch(label, now != null, (on) => _set(() => set(on ? usual : null)), note: note),
        if (now != null && time)
          SettingsValue(tr('Čas'), '${now ~/ 60}:${'${now % 60}'.padLeft(2, '0')}', () async {
            final t = await askTime(context, TimeOfDay(hour: now ~/ 60, minute: now % 60), tr('Kedy pripomenúť'));
            if (t != null) await _set(() => set(t.hour * 60 + t.minute));
          }),
      ];

  @override
  Widget build(BuildContext context) => SettingsScaffold(tr('Pripomienky'), [
    const SizedBox(height: 8),
    ..._reminder(
      tr('Ranné váženie'),
      tr('Keď váha ešte nie je zapísaná.'),
      7 * 60 + 30,
      _app.weighReminder,
      (v) => _app.weighReminder = v,
    ),
    ..._reminder(
      tr('Uzavretie dňa'),
      tr('Keď deň ešte nie je uzavretý. Len uzavreté dni sa rátajú do skutočnej spotreby.'),
      21 * 60,
      _app.closeReminder,
      (v) => _app.closeReminder = v,
    ),
    ..._reminder(
      tr('Nepotvrdené jedlá'),
      _app.closeReminder == null
          ? tr('Keď niektoré jedlo ešte čaká na potvrdenie. Dovtedy sa do súčtu neráta.')
          : tr('Príde spolu s uzavretím dňa v jeho čase.'),
      AppData.usualConfirmReminder,
      _app.confirmReminder,
      (v) => _app.confirmReminder = v,
      time: _app.closeReminder == null,
    ),
    SettingsNote(
      Platform.isIOS
          ? tr(
              'Pripomienka príde vo zvolenom čase. Naplánované sú na 30 dní dopredu, ďalšie pribudnú, keď appku otvoríte.',
            )
          : tr(
              'Pripomienka príde do desiatich minút od zvoleného času. Dlho odložený telefón ju ukáže, až keď ho vezmete do ruky.',
            ),
    ),
  ]);
}
