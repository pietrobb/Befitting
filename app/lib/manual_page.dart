import 'package:befitting_core/befitting_core.dart';
import 'package:flutter/material.dart';

import 'app_data.dart';
import 'ask_number.dart';
import 'day_bar.dart';
import 'design.dart';
import 'settings_ui.dart';
import 'sport.dart';

/// Pohyb zapísaný ručne, keď telefón zostal doma (P9). S [track] opraví starší zápis.
class ManualPage extends StatefulWidget {
  const ManualPage(this.app, {this.track, super.key});

  final AppData app;
  final Track? track;

  @override
  State<ManualPage> createState() => _ManualPageState();
}

class _ManualPageState extends State<ManualPage> {
  Track? get _old => widget.track;
  late final DateTime _day = _old?.day ?? widget.app.day;
  late var _sport = _old?.sport ?? Sport.walk;
  late TimeOfDay _time = _old == null ? _guess() : TimeOfDay.fromDateTime(_old!.localStart);
  late final _minutes = TextEditingController(text: _old == null ? '' : '${_old!.duration.inMinutes}');
  late final _km = TextEditingController(text: _shown(_old?.byHand?.meters, 1000));
  late final _up = TextEditingController(text: _shown(_old?.byHand?.ascentM, 1));
  bool _saving = false;

  static String _shown(double? v, double unit) =>
      v == null ? '' : (v / unit).toStringAsFixed(2).replaceFirst(RegExp(r'\.?0+$'), '').replaceAll('.', I18n.decimal);

  /// Dnes pred hodinou, v staršom dni doobeda.
  TimeOfDay _guess() {
    if (_day != widget.app.today) return const TimeOfDay(hour: 10, minute: 0);
    final t = DateTime.now().subtract(const Duration(hours: 1));
    // Tesne po 4:00 by hodina dozadu patrila ešte včerajšku.
    if (AppData.dayKeyOf(t) != dayKey(_day)) return const TimeOfDay(hour: 4, minute: 0);
    return TimeOfDay(hour: t.hour, minute: t.minute ~/ 5 * 5);
  }

  @override
  void dispose() {
    _minutes.dispose();
    _km.dispose();
    _up.dispose();
    super.dispose();
  }

  /// Hodiny po polnoci patria ešte k predošlému dňu, ten sa končí o 4:00.
  DateTime get _start => DateTime(_day.year, _day.month, _day.day + (_time.hour < 4 ? 1 : 0), _time.hour, _time.minute);

  double? get _duration => parseNumber(_minutes.text, min: 1, max: 1440);
  double? get _meters {
    final km = parseNumber(_km.text, min: 0.05, max: 500);
    return km == null ? null : km * 1000;
  }

  /// Čo treba opraviť, prázdny text = ešte chýba čas.
  String? get _problem {
    final minutes = _duration;
    if (minutes == null) return _minutes.text.trim().isEmpty ? '' : tr('Trvanie zadajte v minútach, najviac 1 440.');
    if (_km.text.trim().isNotEmpty && _meters == null) return tr('Dĺžku zadajte v kilometroch, napríklad 4,5.');
    if (_up.text.trim().isNotEmpty && parseNumber(_up.text, min: 0, max: 9000) == null) {
      return tr('Stúpanie zadajte v metroch.');
    }
    if (_start.add(Duration(minutes: minutes.round())).isAfter(DateTime.now())) {
      return tr('Taký pohyb by sa skončil až v budúcnosti. Skontrolujte začiatok a trvanie.');
    }
    if (_meters case final m?) {
      final kmh = m * 0.06 / minutes;
      if (kmh > (_sport == Sport.walk ? 25 : 90)) {
        return tr('To by bolo {0} km/h. Skontrolujte kilometre a trvanie.', [kmh.round()]);
      }
    }
    return null;
  }

  Future<void> _pickTime() async {
    final t = await askTime(context, _time, tr('Začiatok'));
    if (t != null) setState(() => _time = t);
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    await widget.app.movement.saveByHand(
      handTrack(
        start: _start,
        duration: Duration(minutes: _duration!.round()),
        sport: _sport,
        meters: _meters,
        ascentM: parseNumber(_up.text, min: 0, max: 9000),
      ),
      id: _old?.id,
    );
    widget.app.changed();
    if (mounted) Navigator.pop(context);
  }

  Widget _field(TextEditingController c, String label, String unit, {bool first = false}) => TextField(
    controller: c,
    autofocus: first,
    keyboardType: const TextInputType.numberWithOptions(decimal: true),
    textInputAction: TextInputAction.next,
    decoration: InputDecoration(labelText: label, suffixText: tr(unit)),
    onChanged: (_) => setState(() {}),
  );

  @override
  Widget build(BuildContext context) {
    final problem = _problem;
    final good = problem == null && !_saving;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Palette.mintPage,
        foregroundColor: Palette.ink,
        titleSpacing: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _old == null ? tr('Pridať pohyb') : tr('Opraviť pohyb'),
              style: display(22, weight: 800).copyWith(height: 1.1),
            ),
            Text(
              '${dayName(_day, widget.app.today)}, ${dayDate(_day, widget.app.today)}',
              style: body(13, weight: 600),
            ),
          ],
        ),
      ),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (final s in Sport.values)
                  ChoiceChip(
                    selected: s == _sport,
                    showCheckmark: false,
                    avatar: Icon(sportIcon(s), size: 18, color: s == _sport ? Palette.onInk : Palette.ink),
                    label: Text(
                      s == Sport.walk ? tr('Pešo') : sportTitle(s),
                      style: body(14, weight: 700).copyWith(color: s == _sport ? Palette.onInk : null),
                    ),
                    selectedColor: Palette.ink,
                    backgroundColor: Palette.mintTint,
                    side: BorderSide.none,
                    shape: const StadiumBorder(),
                    onSelected: (_) => setState(() => _sport = s),
                  ),
              ],
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(tr('Začiatok'), style: body(16, weight: 600)),
              trailing: Text('${_time.hour}:${'${_time.minute}'.padLeft(2, '0')}', style: display(20)),
              onTap: _pickTime,
            ),
            _field(_minutes, tr('Trvanie'), 'min', first: _old == null),
            const SizedBox(height: 8),
            _field(_km, tr('Dĺžka, ak ju poznáte'), 'km'),
            const SizedBox(height: 8),
            _field(_up, tr('Stúpanie, ak ho poznáte'), 'm'),
            const SizedBox(height: 14),
            if (problem != null && problem.isNotEmpty)
              Notice(problem)
            else
              Text(
                _sport == Sport.walk
                    ? tr('Body aj energia sa odhadnú z dĺžky a trvania. Bez dĺžky sa ráta len čas ako svižná chôdza.')
                    : tr('Každá minúta je jeden bod. Energia sa odhadne, len ak zadáte dĺžku.'),
                style: body(13),
              ),
            const SizedBox(height: 14),
            FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
              onPressed: good ? _save : null,
              child: Text(
                tr('Uložiť pohyb'),
                style: body(17, weight: 700).copyWith(color: good ? Palette.onInk : null),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
