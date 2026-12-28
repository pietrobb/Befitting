import 'dart:io';

import 'package:befitting_core/befitting_core.dart';
import 'package:flutter/material.dart';

import 'backup.dart';
import 'data_page.dart';
import 'design.dart';
import 'settings_ui.dart';
import 'tracking.dart';

/// Ukáže sa namiesto appky, keď sa databáza nedá otvoriť.
class TroublePage extends StatefulWidget {
  const TroublePage(this.dir, this.error, {required this.onRetry, super.key});

  final Directory dir;
  final Object error;
  final Future<void> Function() onRetry;

  @override
  State<TroublePage> createState() => _TroublePageState();
}

class _TroublePageState extends State<TroublePage> {
  bool _busy = false;

  Future<void> _run(Future<void> Function() job) async {
    setState(() => _busy = true);
    var problem = '';
    try {
      await job();
    } on FormatException catch (e) {
      problem = e.message;
    } on FileSystemException {
      problem = tr('Nepodarilo sa zapísať súbor. Skontrolujte voľné miesto v telefóne.');
    } on Exception {
      problem = tr('Súbor sa na vybrané miesto nepodarilo uložiť alebo prečítať.');
    }
    if (!mounted) return;
    setState(() => _busy = false);
    if (problem.isNotEmpty) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(problem)));
  }

  Future<void> _restore() async {
    final b = await openBackup(context);
    if (b == null || !mounted) return;
    final d = b.created;
    final yes = await confirm(
      context,
      title: tr('Obnoviť zálohu z {0}. {1}. {2}?', [d.day, d.month, d.year]),
      text: tr(
        'V zálohe: jedlá {0}, trasy {1}, merania {2}.\n\nNovšie trasy a fotky v telefóne zostanú. Poškodený súbor sa odloží, nezmaže sa.',
        [b.meals, b.tracks, b.measures],
      ),
      yes: tr('Obnoviť'),
    );
    if (!yes) return;
    await recover(widget.dir, b);
    await widget.onRetry();
  }

  Future<void> _send() async {
    final file = File('${await Tracking.exportDir()}/befitting-chyba.zip');
    await writeTrouble(file, widget.dir, widget.error);
    await Tracking.sendFile(file.path);
  }

  Future<void> _startOver() async {
    final yes = await confirm(
      context,
      title: tr('Začať odznova?'),
      text: tr(
        'Jedlá, merania a ciele budú prázdne, trasy sa doplnia zo svojich súborov. Poškodený súbor sa odloží, nezmaže sa.',
      ),
      yes: tr('Začať odznova'),
    );
    if (!yes) return;
    await recover(widget.dir, null);
    await widget.onRetry();
  }

  @override
  Widget build(BuildContext context) {
    VoidCallback? on(Future<void> Function() job) => _busy ? null : () => _run(job);
    return SettingsScaffold(tr('Dáta sa neotvorili'), [
      const SizedBox(height: 12),
      Text(
        tr(
          'Súbor s jedlami a meraniami sa nepodarilo otvoriť. Zaznamenané trasy a fotky sú uložené zvlášť, tie v telefóne zostali.',
        ),
        style: body(16),
      ),
      const SizedBox(height: 12),
      _busy ? const LinearProgressIndicator() : const SizedBox(height: 4),
      SettingsAction(
        Icons.refresh_rounded,
        tr('Skúsiť znova'),
        tr('Niekedy stačí uvoľniť miesto v telefóne'),
        on(widget.onRetry),
      ),
      SettingsAction(
        Icons.settings_backup_restore_rounded,
        tr('Obnoviť zo zálohy'),
        tr('Vyberiete súbor so zálohou'),
        on(_restore),
      ),
      SettingsAction(
        Icons.send_outlined,
        tr('Poslať podklady k chybe'),
        tr('Je v nich aj poškodený súbor s vašimi jedlami, meraniami a polohou trás'),
        on(_send),
      ),
      SettingsAction(Icons.restart_alt_rounded, tr('Začať odznova'), tr('Keď zálohu nemáte'), on(_startOver)),
      SettingsNote('${widget.error}'.split('\n').first),
    ]);
  }
}
