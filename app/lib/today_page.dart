import 'dart:async';
import 'dart:math';

import 'package:befitting_core/befitting_core.dart';
import 'package:befitting_core/database.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'ai_consent.dart';
import 'app_data.dart';
import 'app_menu.dart';
import 'cloche.dart';
import 'data_page.dart';
import 'day_bar.dart';
import 'day_energy.dart';
import 'day_note.dart';
import 'design.dart';
import 'macros.dart';
import 'meal_page.dart';
import 'profile_page.dart';
import 'settings_ui.dart';
import 'track_view.dart';
import 'tracking.dart';
import 'voice.dart';
import 'weigh_page.dart';

/// Obrazovka Jedlo. Dá sa pozrieť a doplniť aj starší deň.
class TodayPage extends StatefulWidget {
  const TodayPage(this.app, {required this.onMovement, this.now = DateTime.now, super.key});

  final AppData app;
  final VoidCallback onMovement;
  final DateTime Function() now;

  @override
  State<TodayPage> createState() => _TodayPageState();
}

class _TodayPageState extends State<TodayPage> with WidgetsBindingObserver {
  AppData get _app => widget.app;

  List<MealEntry> _meals = const [];
  TrackingStatus? _status;
  Profile? _profile;
  double? _weight;
  bool _closed = false;
  Day? _note;

  /// Nepotvrdené jedlá vo všetkých dňoch.
  ({int count, DateTime? oldest}) _unconfirmed = (count: 0, oldest: null);
  int _allMeals = 0;

  /// Gramy čistého alkoholu od pondelka po prezeraný deň.
  double _weekAlcohol = 0;

  /// Potvrdené jedlá dňa pred prezeraným, na zopakovanie celého dňa.
  List<MealEntry> _before = const [];
  DayEnergy? _energy;

  /// Energia pohybu prezeraného dňa.
  double _moved = 0;

  /// Bežná spotreba, z ktorej vychádza výdaj dňa aj nastavený deficit.
  UsualDay? _usual;
  bool _loaded = false;

  DateTime get _day => _app.day;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _app.addListener(_load);
    _load();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _app.removeListener(_load);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _load();
  }

  Future<void> _load() async {
    final day = dayKey(_day);
    final meals = await _app.db.mealsOn(day);
    final closed = await _app.db.isClosed(day, today: _app.today);
    final note = await _app.db.dayNote(day);
    final profile = await _app.db.profile();
    final weight = (await _app.db.measures(MeasureKind.weight, limit: 1)).firstOrNull?.value;
    final all = await _app.db.confirmedMeals();
    final unconfirmed = await _app.db.unconfirmed();
    final monday = DateTime(_day.year, _day.month, _day.day - _day.weekday + 1);
    final weekAlcohol = await _app.db.alcoholBetween(dayKey(monday), day);
    final before = [
      for (final m in await _app.db.mealsOn(dayKey(_day.subtract(const Duration(days: 1)))))
        if (m.meal.status == MealStatus.confirmed) m,
    ];
    await _app.movement.refresh();
    final usual = await _app.db.usualOn(_day, today: _app.today);
    if (!mounted || day != dayKey(_day)) return;
    final movement = _app.movement;
    final moved = movement.energyOn(_day);
    setState(() {
      _meals = meals;
      _closed = closed;
      _note = note;
      _profile = profile;
      _weight = weight;
      _allMeals = all;
      _unconfirmed = unconfirmed;
      _weekAlcohol = weekAlcohol;
      _before = before;
      _status = movement.status;
      _usual = usual;
      _moved = moved;
      _energy = switch (usual) {
        UsualDay(:final resting?) => DayEnergy(usual, resting: resting, movement: moved),
        _ => null,
      };
      _loaded = true;
    });
    await _askNotifications();
  }

  /// Pripomienka nepotvrdených jedál je zapnutá od začiatku, povolenie na ňu treba, až keď má čo pripomenúť.
  Future<void> _askNotifications() async {
    if (_unconfirmed.count == 0 || _app.confirmReminder == null || (_status?.notificationsAllowed ?? true)) return;
    if (ModalRoute.of(context)?.isCurrent ?? true) await Tracking.askNotifications();
  }

  Future<void> _push(Widget page) async {
    await Navigator.push(context, MaterialPageRoute<void>(builder: (_) => page));
    await _load();
  }

  /// Čakajúce jedlo sa ťuknutím skúsi poslať znova, ostatné sa otvoria.
  Future<void> _open(MealEntry e) async {
    if (_app.busy.contains(e.meal.id)) return;
    if (e.meal.status == MealStatus.waiting && _app.hasAi && await askAiConsent(context, _app)) {
      final failure = await _app.analyze(e.meal.id);
      if (!mounted) return;
      if (failure != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(failureText(failure, _app.provider)),
            action: SnackBarAction(label: tr('Ručne'), onPressed: () => _push(MealPage(_app, e.meal.id))),
          ),
        );
        return;
      }
    }
    if (mounted) await _push(MealPage(_app, e.meal.id));
  }

  Future<void> _toggleClosed() async {
    await _app.db.setClosed(dayKey(_day), closed: !_closed);
    await _load();
  }

  Future<void> _editNote() async {
    final day = dayKey(_day);
    final n = await askDayNote(context, _note);
    if (n == null) return;
    await _app.db.saveDayNote(day, sleep: n.sleep, mood: n.mood, note: n.note);
    await _load();
  }

  Future<void> _repeatDay() async {
    final kcal = _before.fold(0.0, (s, m) => s + m.total.kcal);
    final yes = await confirm(
      context,
      title: tr('Zapísať to isté?'),
      text: [
        for (final m in _before) '${hourMinute(m.localTime)} ${m.title}',
        tr('\nSpolu {0} kcal. Čo má podľa hodín ešte len prísť, bude čakať na potvrdenie.', [grouped(kcal.round())]),
      ].join('\n'),
      yes: tr('Zapísať'),
    );
    if (!yes) return;
    await _app.db.copyDay(dayKey(_day.subtract(const Duration(days: 1))), _day, now: DateTime.now());
    _app.changed();
  }

  List<Cue> _cues() => [
    if (_closed) const ('day_closed', {}),
    if (_meals.any((m) => _app.failures[m.meal.id]?.failure == LlmFailure.offline)) const ('offline', {}),
    if (_allMeals == 1 && _meals.any((m) => m.meal.status == MealStatus.confirmed)) const ('first_entry', {}),
  ];

  @override
  Widget build(BuildContext context) {
    if (!_loaded) return ColoredBox(color: Palette.pinkPage, child: SizedBox.expand());
    final eaten = [
      for (final m in _meals)
        if (m.meal.status == MealStatus.confirmed) m,
    ];
    final open = _meals.length - eaten.length;
    final total = eaten.fold(const Nutrients(), (s, m) => s + m.total);
    final goal = _profile?.goalKcal;
    final dayGoal = goal == null ? null : DayGoal(goal, usual: _usual, sex: _profile?.sex, movement: _moved);
    final running = _day == _app.today && !_closed;
    final line = _app.say('today ${dayKey(_day)}${_closed ? ' closed' : ''}', _cues());
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: Palette.overlay,
      child: ColoredBox(
        color: Palette.pinkPage,
        child: SafeArea(
          bottom: false,
          child: DaySwipe(
            _app,
            child: LayoutBuilder(
              builder: (context, box) => SingleChildScrollView(
                physics: const ClampingScrollPhysics(),
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: box.maxHeight),
                  child: IntrinsicHeight(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Padding(padding: const EdgeInsets.fromLTRB(8, 8, 8, 0), child: _header()),
                        Padding(padding: const EdgeInsets.fromLTRB(20, 8, 20, 0), child: Butler(line)),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(20, 8, 20, 10),
                          child: Center(
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 420),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                spacing: 14,
                                children: [
                                  // Starší deň bez zápisu nehovorí, že sa nejedlo.
                                  if (dayGoal != null && (running || eaten.isNotEmpty || _closed))
                                    RoomLeft(dayGoal.kcal - total.kcal.round(), open: running),
                                  Cloche(
                                    meals: [for (final m in eaten) m.total.kcal],
                                    goal: dayGoal?.kcal.toDouble(),
                                    onGoal: () => _push(ProfilePage(_app)),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
                            decoration: BoxDecoration(
                              color: Palette.surface,
                              borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              spacing: 8,
                              children: [
                                _Protein(total.protein, _profile?.goalProteinG),
                                if (eaten.isNotEmpty) Macros(total),
                                if (_weekAlcohol >= 1)
                                  Text(
                                    tr('Alkohol {0} g, od pondelka {1} g', [
                                      total.alcohol.round(),
                                      _weekAlcohol.round(),
                                    ]),
                                    style: body(14),
                                  ),
                                DayEnergyCard(
                                  _energy,
                                  eaten: eaten.isEmpty && !_closed ? null : total.kcal.round(),
                                  usual: _usual,
                                  planned: goal == null || _usual == null ? null : _usual!.kcal.round() - goal.round(),
                                  goal: dayGoal,
                                  open: running,
                                  onProfile: () => _push(ProfilePage(_app)),
                                ),
                                const SizedBox(height: 4),
                                if (_status case final s?
                                    when s.stoppedBySystem || s.problems.any((p) => p.fix != null))
                                  _Row(
                                    color: Palette.mustardTint,
                                    icon: Icons.warning_amber_rounded,
                                    iconColor: Palette.mustard,
                                    title: s.stoppedBySystem ? s.headline : tr('Sledovanie pohybu treba nastaviť'),
                                    subtitle: tr('Ťuknutím sa otvorí oprava'),
                                    onTap: widget.onMovement,
                                  ),
                                if (_unconfirmed.oldest case final day? when day.isBefore(_day))
                                  _Row(
                                    color: Palette.mustardTint,
                                    icon: Icons.question_mark_rounded,
                                    iconColor: Palette.mustard,
                                    title: tr('Nepotvrdené jedlá: {0}', [_unconfirmed.count]),
                                    subtitle: tr('Do súčtu sa zatiaľ nerátajú. Najstaršie je z {0}.', [
                                      shortDate(day, _app.today),
                                    ]),
                                    onTap: () => _app.showDay(day),
                                  ),
                                if (_app.weekly?.failed ?? false)
                                  _Row(
                                    color: Palette.mustardTint,
                                    icon: Icons.warning_amber_rounded,
                                    iconColor: Palette.mustard,
                                    title: tr('Týždenná záloha sa nepodarila'),
                                    subtitle: tr('Ťuknutím sa otvoria zálohy'),
                                    onTap: () => _push(DataPage(_app)),
                                  ),
                                if (_meals.isEmpty)
                                  Text(
                                    _day == _app.today
                                        ? tr('Zatiaľ žiadne jedlo. Pridáte ho tlačidlom plus.')
                                        : tr('V tento deň nie je žiadne jedlo. Doplníte ho tlačidlom plus.'),
                                    style: body(15),
                                  ),
                                if (_meals.isEmpty && _before.isNotEmpty && !_closed)
                                  Align(
                                    alignment: Alignment.centerLeft,
                                    child: TextButton.icon(
                                      onPressed: _repeatDay,
                                      icon: const Icon(Icons.copy_all_rounded),
                                      label: Text(
                                        _day == _app.today ? tr('To isté ako včera') : tr('To isté ako deň predtým'),
                                        style: body(15, weight: 700),
                                      ),
                                    ),
                                  ),
                                for (final m in _meals) _meal(m),
                                _Row(
                                  color: Palette.field,
                                  icon: Icons.edit_note_rounded,
                                  iconColor: Palette.sky,
                                  title: dayNoteTitle(_note),
                                  subtitle: switch (_note) {
                                    Day(:final note?) => note,
                                    Day(sleep: != null) || Day(mood: != null) => null,
                                    _ => tr('Spánok, nálada a pár slov, nepovinné'),
                                  },
                                  subtitleLines: 3,
                                  onTap: _editNote,
                                ),
                                const Spacer(),
                                if (_closed || _app.canClose(_day, widget.now())) ...[
                                  const SizedBox(height: 8),
                                  Text(
                                    !_closed
                                        ? tr(
                                            'Máte zapísané všetko? Uzavretý deň sa ráta do skutočnej spotreby. Jedlo sa dá doplniť aj potom.',
                                          )
                                        : open > 0
                                        ? tr('Deň je uzavretý, ale ráta sa až po potvrdení všetkých jedál.')
                                        : tr('Deň je uzavretý. Ak ste na niečo zabudli, pokojne to doplňte.'),
                                    style: body(14),
                                  ),
                                  OutlinedButton(
                                    style: outlined,
                                    onPressed: open > 0 && !_closed ? null : _toggleClosed,
                                    child: Text(
                                      _closed
                                          ? tr('Znova otvoriť deň')
                                          : open > 0
                                          ? tr('Najprv potvrďte všetky jedlá')
                                          : tr('Uzavrieť deň'),
                                      style: body(16, weight: 700),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _header() => DayBar(
    _app,
    actions: [
      FilledButton(
        style: FilledButton.styleFrom(
          backgroundColor: Palette.sky,
          foregroundColor: Palette.onAccent,
          minimumSize: const Size(0, 44),
          padding: const EdgeInsets.symmetric(horizontal: 16),
        ),
        onPressed: () => _push(WeighPage(_app)),
        child: Text(
          _weight == null ? tr('Váha') : '${number(_weight!)} ${tr('kg')}',
          style: body(15, weight: 700).copyWith(color: Palette.onAccent),
        ),
      ),
      AppMenu(_app),
    ],
  );

  Widget _meal(MealEntry e) {
    final t = e.localTime;
    final time = '${t.hour}:${'${t.minute}'.padLeft(2, '0')}';
    final busy = _app.busy.contains(e.meal.id);
    final waiting = e.meal.status == MealStatus.waiting;
    return _Row(
      color: e.meal.status == MealStatus.confirmed ? Palette.tomatoTint : Palette.mustardTint,
      icon: switch (e.meal.status) {
        MealStatus.waiting => Icons.hourglass_empty_rounded,
        MealStatus.toConfirm => Icons.question_mark_rounded,
        MealStatus.confirmed => Icons.room_service,
      },
      iconColor: e.meal.status == MealStatus.confirmed ? Palette.tomato : Palette.mustard,
      title: e.title,
      subtitle: switch (e.meal.status) {
        _ when busy => tr('{0}, spracúva sa…', [time]),
        MealStatus.waiting when _app.hasAi && e.meal.failure != null => tr(
          '{0}, AI to nezvládla, ťuknutím skúsiť znova',
          [time],
        ),
        MealStatus.waiting =>
          _app.hasAi ? tr('{0}, čaká na AI, ťuknutím skúsiť znova', [time]) : tr('{0}, čaká na zapísanie', [time]),
        MealStatus.toConfirm => tr('{0}, treba potvrdiť', [time]),
        MealStatus.confirmed => tr('{0}, {1} g bielkovín', [time, e.total.protein.round()]),
      },
      trailing: waiting ? null : grouped(e.total.kcal.round()),
      onTap: () => _open(e),
    );
  }
}

/// Komorník s hláškou v bubline. Bez hlášky mlčí a miesto nezaberá.
class Butler extends StatelessWidget {
  const Butler(this.line, {this.bubble, super.key});

  final String? line;

  /// Podklad hlášky, `null` = farba karty.
  final Color? bubble;

  @override
  Widget build(BuildContext context) => line == null
      ? const SizedBox.shrink()
      : Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          spacing: 14,
          children: [
            SvgPicture(
              SvgAssetLoader('assets/people/komornik.svg', colorMapper: Palette.dark ? const _LighterCoat() : null),
              width: 84,
              semanticsLabel: tr('Komorník'),
            ),
            Expanded(
              child: Container(
                margin: const EdgeInsets.only(bottom: 6),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: bubble ?? Palette.surface,
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(20),
                    topRight: Radius.circular(20),
                    bottomRight: Radius.circular(20),
                    bottomLeft: Radius.circular(4),
                  ),
                ),
                child: Text(line!, style: voice.copyWith(fontSize: 18)),
              ),
            ),
          ],
        );
}

/// Tmavý kabát by na tmavej obrazovke nebolo vidno.
class _LighterCoat extends ColorMapper {
  const _LighterCoat();

  @override
  Color substitute(String? id, String elementName, String attributeName, Color color) =>
      elementName == 'path' && attributeName == 'fill' && color == Palette.onAccent ? const Color(0xFF7A6496) : color;
}

class _Protein extends StatelessWidget {
  const _Protein(this.eaten, this.goal);

  final double eaten;
  final double? goal;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 8,
    children: [
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(tr('Bielkoviny'), style: body(15, weight: 600)),
          Text(
            goal == null ? '${eaten.round()} ${tr('g')}' : tr('{0} z {1} g', [eaten.round(), goal!.round()]),
            style: body(15, weight: 600),
          ),
        ],
      ),
      if (goal != null)
        LinearProgressIndicator(
          value: min(1, eaten / goal!),
          minHeight: 12,
          borderRadius: BorderRadius.circular(6),
          color: Palette.proteinBlue,
          backgroundColor: Palette.skyTint,
          semanticsLabel: tr('Bielkoviny'),
        ),
    ],
  );
}

class _Row extends StatelessWidget {
  const _Row({
    required this.color,
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.subtitleLines,
    this.trailing,
  });

  final Color color;
  final IconData icon;
  final Color iconColor;
  final String title;
  final String? subtitle;

  /// Koľko riadkov sa ukáže, `null` = všetky.
  final int? subtitleLines;
  final String? trailing;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: color,
    borderRadius: BorderRadius.circular(20),
    clipBehavior: Clip.antiAlias,
    // ListTile tu byť nesmie: IntrinsicHeight by nezarátal druhý riadok názvu a spodok obrazovky by sa odrezal.
    child: MergeSemantics(
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 70),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 24, 8),
            child: Row(
              spacing: 16,
              children: [
                CircleAvatar(
                  radius: 16,
                  backgroundColor: iconColor,
                  child: Icon(icon, size: 20, color: Palette.onAccent),
                ),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, maxLines: 2, overflow: TextOverflow.ellipsis, style: body(16, weight: 700)),
                      if (subtitle != null)
                        Text(
                          subtitle!,
                          maxLines: subtitleLines,
                          overflow: subtitleLines == null ? null : TextOverflow.ellipsis,
                          style: body(13),
                        ),
                    ],
                  ),
                ),
                if (trailing != null) Text(trailing!, style: display(20)),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
