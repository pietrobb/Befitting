import 'dart:async';

import 'package:befitting_core/befitting_core.dart';
import 'package:flutter/material.dart';

import 'tracking.dart';

/// Obrazovka prototypu etapy 1: stav sledovania a zoznam trás, zámerne bez vzhľadu.
class TrackingPage extends StatefulWidget {
  const TrackingPage({super.key});

  @override
  State<TrackingPage> createState() => _TrackingPageState();
}

class _TrackingPageState extends State<TrackingPage> with WidgetsBindingObserver {
  TrackingStatus? _status;
  List<Track> _tracks = const [];
  BatteryReport _battery = const BatteryReport();
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _resume();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) =>
      state == AppLifecycleState.resumed ? _resume() : _timer?.cancel();

  void _resume() {
    _timer?.cancel();
    _refresh();
    _timer = Timer.periodic(const Duration(seconds: 3), (_) => _refresh());
  }

  Future<void> _refresh() async {
    final status = await Tracking.status();
    final tracks = await Tracking.tracks(status.tracksDir);
    final battery = await Tracking.battery(status.tracksDir);
    if (!mounted) return;
    setState(() {
      _status = status;
      _tracks = tracks;
      _battery = battery;
    });
  }

  Future<void> _do(Future<void> Function() action) async {
    await action();
    await _refresh();
  }

  Future<void> _goOut() async {
    final started = await Tracking.goOut();
    if (!started && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Najprv povoľte polohu.')));
    }
    await _refresh();
  }

  Future<void> _delete(Track t) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Zmazať trasu?'),
        content: const Text('Trasa sa zmaže natrvalo.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Nechať')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Zmazať')),
        ],
      ),
    );
    if (yes ?? false) await _do(() => Tracking.delete(t.id));
  }

  @override
  Widget build(BuildContext context) {
    final s = _status;
    if (s == null) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    return Scaffold(
      appBar: AppBar(
        title: const Text('Befitting · prototyp pohybu'),
        actions: [IconButton(onPressed: Tracking.share, tooltip: 'Zdieľať trasy a denník', icon: const Icon(Icons.share))],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(s.headline, style: Theme.of(context).textTheme.headlineSmall),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Automaticky zaznamenávať chôdzu'),
            value: s.enabled,
            onChanged: (on) => _do(() => Tracking.setEnabled(on)),
          ),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(64)),
            onPressed: s.recording ? () => _do(Tracking.stop) : _goOut,
            child: Text(s.recording ? 'Ukončiť' : 'Idem von', style: const TextStyle(fontSize: 22)),
          ),
          for (final p in s.problems)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.warning_amber),
              title: Text(p.text),
              trailing: p.fix == null
                  ? null
                  : TextButton(onPressed: () => _do(() => Tracking.fix(p.fix!)), child: const Text('Opraviť')),
            ),
          const Divider(),
          Text('Trasy (${_tracks.length})', style: Theme.of(context).textTheme.titleMedium),
          for (final t in _tracks) TrackTile(t, onDelete: () => _delete(t), onDecide: (keep) => _do(() => Tracking.decide(t.id, keep: keep))),
          const Divider(),
          Text(
            'Batéria: záznam ${_percent(_battery.activePercentPerHour, 'za hodinu')}, '
            'pokoj ${_percent(_battery.idlePercentPerDay, 'za deň')}\n${s.phone}',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }

  static String _percent(double? v, String per) => v == null ? 'zatiaľ málo dát' : '${number(v)} % $per';
}

String number(double v, [int digits = 1]) => v.toStringAsFixed(digits).replaceAll('.', ',');

class TrackTile extends StatelessWidget {
  const TrackTile(this.track, {required this.onDelete, required this.onDecide, super.key});

  final Track track;
  final VoidCallback onDelete;
  final void Function(bool keep) onDecide;

  @override
  Widget build(BuildContext context) {
    final t = track;
    final d = t.localStart;
    String two(int n) => '$n'.padLeft(2, '0');
    final climb = t.climbing;
    final facts = [
      '${t.duration.inMinutes} min',
      if (t.kind != TrackKind.indoor) '${number(t.distanceM / 1000, 2)} km',
      if (t.kind != TrackKind.indoor)
        climb == null ? 'stúpanie nezmerané' : '↑ ${climb.ascentM.round()} m ↓ ${climb.descentM.round()} m',
      '${t.steps} krokov',
    ];
    final title = switch (t.kind) {
      null => 'Prebieha',
      TrackKind.indoor => 'Pohyb doma',
      TrackKind.ask => 'Nevzdialili ste sa 50 m. Uložiť trasu?',
      TrackKind.walk => t.manual ? 'Trasa (Idem von)' : 'Trasa',
    };
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text('${d.day}. ${d.month}. ${two(d.hour)}:${two(d.minute)} · $title'),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(facts.join(' · ')),
          if (t.kind == TrackKind.ask)
            Wrap(
              children: [
                TextButton(onPressed: () => onDecide(true), child: const Text('Uložiť trasu')),
                TextButton(onPressed: () => onDecide(false), child: const Text('Len čas a kroky')),
              ],
            ),
        ],
      ),
      trailing: t.kind == null
          ? null
          : IconButton(onPressed: onDelete, tooltip: 'Zmazať', icon: const Icon(Icons.delete_outline)),
    );
  }
}
