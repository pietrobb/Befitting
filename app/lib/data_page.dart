import 'package:befitting_core/befitting_core.dart';
import 'dart:io';

import 'package:befitting_core/database.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app_data.dart';
import 'backup.dart';
import 'design.dart';
import 'settings_ui.dart';
import 'track_view.dart';
import 'tracking.dart';

/// Čo appka uchováva, export, záloha, obnova a zmazanie.
class DataPage extends StatefulWidget {
  const DataPage(this.app, {super.key});

  final AppData app;

  @override
  State<DataPage> createState() => _DataPageState();
}

class _DataPageState extends State<DataPage> {
  AppData get _app => widget.app;

  ({int meals, int tracks, int measures, int photos})? _counts;
  int _bytes = 0;
  bool _hideHome = true;

  /// Čo sa práve robí, medzitým sa nedá spustiť nič iné.
  String? _busy;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final c = await _app.db.counts();
    if (!mounted) return;
    setState(() {
      _counts = c;
      _bytes = _app.storedBytes;
    });
  }

  void _say(String text) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));

  Future<void> _run(String what, Future<void> Function() job) async {
    setState(() => _busy = what);
    try {
      await job();
    } on FormatException catch (e) {
      if (mounted) _say(e.message);
    } on FileSystemException {
      if (mounted) _say(tr('Nepodarilo sa zapísať súbor. Skontrolujte voľné miesto v telefóne.'));
    } on PlatformException {
      if (mounted) _say(tr('Súbor sa na vybrané miesto nepodarilo uložiť alebo prečítať.'));
    } finally {
      if (mounted) setState(() => _busy = null);
    }
    if (mounted) await _load();
  }

  /// Pripraví súbor a opýta sa, kam s ním.
  Future<void> _export(String name, Future<void> Function(File) write, {String note = ''}) =>
      _run(tr('Pripravujem súbor…'), () async {
        final file = File('${await Tracking.exportDir()}/$name');
        await write(file);
        if (!mounted) return;
        final size = _size(file.lengthSync());
        final save = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text(tr('Súbor je pripravený')),
            content: SingleChildScrollView(child: Text('$name, $size$note', style: body(15))),
            actions: [
              TextButton(onPressed: () => Navigator.pop(context, false), child: Text(tr('Poslať'))),
              TextButton(onPressed: () => Navigator.pop(context, true), child: Text(tr('Uložiť'))),
            ],
          ),
        );
        if (save == null) return;
        if (!save) return Tracking.sendFile(file.path);
        if (await Tracking.saveFile(file.path) && mounted) _say(tr('Uložené: {0}', [name]));
      });

  /// Skutočný dátum a čas do názvu súboru, napr. `2026-12-28-2034`.
  static String get _stamp => DateTime.now().toString().substring(0, 16).replaceFirst(' ', '-').replaceFirst(':', '');

  static String _size(int bytes) => bytes < 1000000 ? '${(bytes / 1000).ceil()} kB' : '${number(bytes / 1000000)} MB';

  Future<void> _backup() async {
    final password = await _askPassword(
      title: tr('Úplná záloha'),
      text: tr(
        'Obsahuje jedlá, fotky, merania, trasy a nastavenia. Kľúč AI v nej nie je.\n\nHeslo je nepovinné. Zabudnuté heslo sa nedá obnoviť.',
      ),
      yes: tr('Pokračovať'),
      optional: true,
    );
    if (password == null) return;
    await _export(
      'befitting-zaloha-$_stamp.zip',
      (f) => _app.writeBackup(f, password: password.isEmpty ? null : password),
      note: password.isEmpty
          ? tr('. Záloha nie je chránená heslom, uložte ju na súkromné miesto.')
          : tr('. Chránená heslom.'),
    );
  }

  Future<String?> _askPassword({
    required String title,
    required String text,
    required String yes,
    bool optional = false,
  }) => _password(context, title: title, text: text, yes: yes, optional: optional);

  Future<void> _weekly() async {
    final w = _app.weekly;
    if (w != null) {
      final off = await confirm(
        context,
        title: tr('Vypnúť týždennú zálohu?'),
        text: tr('Zálohy, ktoré už v priečinku „{0}“ sú, tam zostanú.', [w.folder]),
        yes: tr('Vypnúť'),
      );
      if (off) await _app.stopWeekly();
      if (mounted) setState(() {});
      return;
    }
    await _run(tr('Zapínam týždennú zálohu…'), () async {
      final password = await _askPassword(
        title: tr('Heslo zálohy'),
        text: tr(
          'Každá záloha bude zašifrovaná týmto heslom. Zabudnuté heslo sa nedá obnoviť a bez neho zálohu nikto neotvorí, ani vy. Zapíšte si ho mimo telefónu.',
        ),
        yes: tr('Vybrať priečinok'),
      );
      if (password == null) return;
      final folder = await Tracking.pickFolder();
      if (folder == null) return;
      final done = await _app.startWeekly(uri: folder.uri, folder: folder.name, password: password);
      if (mounted) {
        _say(done ? tr('Prvá záloha je v priečinku „{0}“.', [folder.name]) : tr('Do priečinka sa nepodarilo zapísať.'));
      }
    });
  }

  String get _weeklyNote {
    final w = _app.weekly;
    if (w == null) return tr('Zašifrovaná, do priečinka, ktorý vyberiete. Uchovajú sa štyri posledné.');
    final last = w.last;
    final values = [
      w.failed ? tr('Posledný pokus sa nepodaril. Vypnite ju a vyberte priečinok znova. ') : '',
      w.folder,
      last == null ? tr('zatiaľ žiadna záloha') : tr('naposledy {0}', [fullDate(last)]),
    ];
    // iPhone ju bez otvorenia robí tiež (Background.swift), ale kedy, nezaručí a na telefóne to zatiaľ overené nie je.
    return Platform.isIOS
        ? tr('{0}Priečinok „{1}“, {2}. Spraví sa pri otvorení appky.', values)
        : tr('{0}Priečinok „{1}“, {2}. Spraví sa aj bez otvorenia appky.', values);
  }

  Future<bool> _recording() async {
    final s = await Tracking.status();
    if (s.state == 'IDLE') return false;
    if (mounted) _say(tr('Práve sa zaznamenáva pohyb. Skúste to po jeho skončení.'));
    return true;
  }

  Future<void> _restore() => _run(tr('Čítam zálohu…'), () async {
    if (await _recording()) return;
    if (!mounted) return;
    final b = await openBackup(context);
    if (b == null || !mounted) return;
    final d = b.created;
    final yes = await confirm(
      context,
      title: tr('Obnoviť zálohu z {0}. {1}. {2}?', [d.day, d.month, d.year]),
      text: tr(
        'V zálohe: jedlá {0}, trasy {1}, merania {2}.\n\nNahradí všetko, čo je teraz v appke. Doterajší stav odložím, dá sa tu vrátiť.',
        [b.meals, b.tracks, b.measures],
      ),
      yes: tr('Obnoviť'),
    );
    if (!yes) return;
    await _app.restore(b);
    if (mounted) _say(tr('Záloha je obnovená.'));
  });

  Future<void> _undo() => _run(tr('Vraciam pôvodný stav…'), () async {
    if (await _recording() || !mounted) return;
    final yes = await confirm(
      context,
      title: tr('Vrátiť stav pred obnovou?'),
      text: tr('Čo ste zapísali po obnove zálohy, sa stratí.'),
      yes: tr('Vrátiť'),
    );
    if (!yes) return;
    await _app.undoRestore();
    if (mounted) _say(tr('Pôvodný stav je späť.'));
  });

  Future<void> _wipe() => _run(tr('Mažem…'), () async {
    if (await _recording() || !mounted) return;
    final sure = await confirm(
      context,
      title: tr('Zmazať všetky dáta?'),
      text: tr(
        'Zmažú sa jedlá, fotky, merania, trasy, kroky, ciele aj kľúče AI. Vrátiť sa to nedá, len zo zálohy, ktorú ste si uložili mimo appky.\n\nKópie fotiek v galérii telefónu zostanú, tie zmažete v galérii.',
      ),
      yes: tr('Pokračovať'),
    );
    if (!sure || !mounted) return;
    final really = await confirm(
      context,
      title: tr('Naozaj všetko?'),
      text: tr('Po tomto kroku bude appka prázdna.'),
      yes: tr('Zmazať všetko'),
    );
    if (!really) return;
    await _app.wipe();
    if (mounted) _say(tr('Appka je prázdna.'));
  });

  @override
  Widget build(BuildContext context) {
    final c = _counts;
    VoidCallback? on(VoidCallback action) => _busy == null ? action : null;
    return SettingsScaffold(
      tr('Dáta a zálohy'),
      c == null
          ? null
          : [
              SettingsTitle(tr('V tomto telefóne')),
              Text(
                tr('Jedlá {0}, fotky {1}, trasy a pohyb {2}, merania {3}. Spolu {4}.{5}', [
                  c.meals,
                  c.photos,
                  c.tracks,
                  c.measures,
                  _size(_bytes),
                  _app.weekly == null ? tr('\nNikam inam sa neukladajú, preto si občas spravte zálohu.') : '',
                ]),
                style: body(15),
              ),
              if (_busy != null)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 6,
                    children: [
                      Text(_busy!, style: body(15, weight: 600)),
                      const LinearProgressIndicator(),
                    ],
                  ),
                ),
              SettingsTitle(tr('Záloha')),
              SettingsAction(
                Icons.archive_outlined,
                tr('Vytvoriť úplnú zálohu'),
                tr('Jeden súbor so všetkým, aj na prenos do nového telefónu'),
                on(_backup),
              ),
              SettingsSwitch(
                tr('Automaticky každý týždeň'),
                _app.weekly != null,
                _busy == null ? (_) => _weekly() : null,
                note: _weeklyNote,
              ),
              SettingsAction(
                Icons.settings_backup_restore_rounded,
                tr('Obnoviť zo zálohy'),
                tr('Nahradí to, čo je teraz v appke'),
                on(_restore),
              ),
              if (_app.canUndoRestore)
                SettingsAction(
                  Icons.undo_rounded,
                  tr('Vrátiť stav pred obnovou'),
                  tr('Keď ste obnovili nesprávnu zálohu'),
                  on(_undo),
                ),
              SettingsTitle(tr('Export')),
              SettingsAction(
                Icons.table_chart_outlined,
                tr('Tabuľky pre Excel (CSV)'),
                tr('Dni, jedlá, položky, merania a aktivity'),
                on(() => _export('befitting-tabulky-$_stamp.zip', _app.writeCsv)),
              ),
              SettingsAction(
                Icons.route_outlined,
                tr('Trasy pre mapy (GPX)'),
                tr('Otvoria ich napríklad Mapy.com, Garmin alebo Strava'),
                on(
                  () => _export(
                    'befitting-trasy-$_stamp.gpx',
                    (f) => _app.writeGpx(f, hideHome: _hideHome),
                    note: _hideHome ? '' : tr('. Vidno v ňom aj miesto, kde bývate.'),
                  ),
                ),
              ),
              SettingsSwitch(
                tr('Vynechať okolie domova'),
                _hideHome,
                _busy == null ? (v) => setState(() => _hideHome = v) : null,
                note: tr('V GPX bude chýbať 200 m okolo začiatku a konca každej trasy.'),
              ),
              SettingsTitle(tr('Zmazanie')),
              SettingsAction(
                Icons.delete_forever_outlined,
                tr('Zmazať všetky dáta'),
                tr('Najprv si spravte zálohu, ak ich ešte budete chcieť'),
                on(_wipe),
              ),
            ],
    );
  }
}

Future<String?> _password(
  BuildContext context, {
  required String title,
  required String text,
  required String yes,
  bool optional = false,
}) => showDialog<String>(context: context, builder: (_) => _PasswordDialog(title, text, yes, optional));

/// Záloha, ktorú používateľ vybral a odomkol, `null` = rozmyslel si to.
Future<Backup?> openBackup(BuildContext context) async {
  final path = await Tracking.openFile();
  if (path == null) return null;
  String? password;
  while (true) {
    try {
      return await readBackup(path, password: password);
    } on WrongPassword {
      if (!context.mounted) return null;
      password = await _password(
        context,
        title: tr('Záloha má heslo'),
        text: password == null ? tr('Zadajte heslo, ktorým ste ju chránili.') : tr('Heslo nesedí, skúste to znova.'),
        yes: tr('Otvoriť'),
      );
      if (password == null) return null;
    }
  }
}

/// Vráti heslo, pri nepovinnom aj prázdne. `null` = zrušené.
class _PasswordDialog extends StatefulWidget {
  const _PasswordDialog(this.title, this.text, this.yes, this.optional);

  final String title;
  final String text;
  final String yes;
  final bool optional;

  @override
  State<_PasswordDialog> createState() => _PasswordDialogState();
}

class _PasswordDialogState extends State<_PasswordDialog> {
  final _password = TextEditingController();
  bool _hidden = true;

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.title),
    content: SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 12,
        children: [
          Text(widget.text, style: body(15)),
          TextField(
            controller: _password,
            obscureText: _hidden,
            autocorrect: false,
            enableSuggestions: false,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              labelText: widget.optional ? tr('Heslo (nepovinné)') : tr('Heslo'),
              suffixIcon: IconButton(
                tooltip: _hidden ? tr('Ukázať heslo') : tr('Skryť heslo'),
                onPressed: () => setState(() => _hidden = !_hidden),
                icon: Icon(_hidden ? Icons.visibility_outlined : Icons.visibility_off_outlined),
              ),
            ),
          ),
        ],
      ),
    ),
    actions: [
      TextButton(onPressed: () => Navigator.pop(context), child: Text(tr('Zrušiť'))),
      TextButton(
        onPressed: !widget.optional && _password.text.isEmpty ? null : () => Navigator.pop(context, _password.text),
        child: Text(widget.yes),
      ),
    ],
  );
}
