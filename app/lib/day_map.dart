import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:befitting_core/befitting_core.dart';
import 'package:flutter/material.dart';
import 'package:maplibre_gl/maplibre_gl.dart';

import 'design.dart';
import 'track_view.dart';

/// Prechádzky dňa [day] (RRRR-MM-DD). Bežiaci záznam až vtedy, keď opustil okolie začiatku (P12).
List<Track> walksOf(List<Track> tracks, String day) => [
  for (final t in tracks)
    if (t.path.length > 1 &&
        dayKey(dayOf(DateTime.fromMillisecondsSinceEpoch(t.startMs, isUtc: true), t.utcOffset)) == day &&
        (t.kind == TrackKind.walk || t.kind == null && t.path.any((p) => distanceBetween(t.path.first, p) >= 50)))
      t,
];

String walksSummary(List<Track> walks) {
  if (walks.isEmpty) return 'zatiaľ žiadna trasa vonku';
  final km = walks.fold(0.0, (sum, t) => sum + t.distanceM) / 1000;
  final count = switch (walks.length) {
    1 => '1 trasa',
    2 || 3 || 4 => '${walks.length} trasy',
    final n => '$n trás',
  };
  return '$count, ${number(km, km < 1 ? 2 : 1)} km';
}

/// Čiary trás a body, kde sa začali.
Map<String, dynamic> walksGeoJson(List<Track> walks) {
  Map<String, dynamic> feature(String type, Object coordinates) => {
    'type': 'Feature',
    'properties': <String, dynamic>{},
    'geometry': {'type': type, 'coordinates': coordinates},
  };
  return {
    'type': 'FeatureCollection',
    'features': [
      for (final t in walks) ...[
        feature('LineString', [
          for (final p in t.path) [p.lon, p.lat],
        ]),
        feature('Point', [t.path.first.lon, t.path.first.lat]),
      ],
    ],
  };
}

LatLngBounds walksBounds(List<Track> walks) {
  final points = [for (final t in walks) ...t.path];
  final lats = points.map((p) => p.lat), lons = points.map((p) => p.lon);
  return LatLngBounds(
    southwest: LatLng(lats.reduce(min), lons.reduce(min)),
    northeast: LatLng(lats.reduce(max), lons.reduce(max)),
  );
}

/// Podklad mapy. Bez internetu alebo po vypnutí ostane jednofarebný, trasa sa kreslí vždy (P11).
class MapBase {
  MapBase(String dir) : _cache = File('$dir/map_style.json'), _off = File('$dir/map_off');

  static const _url = 'https://tiles.openfreemap.org/styles/liberty';
  static const plain =
      '{"version":8,"sources":{},"layers":'
      '[{"id":"plain","type":"background","paint":{"background-color":"#D6F5E7"}}]}';

  final File _cache;
  final File _off;

  bool get enabled => !_off.existsSync();
  set enabled(bool on) => on ? _off.deleteSync() : _off.createSync();

  Future<String> style() async {
    if (!enabled) return plain;
    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 5)
      ..userAgent = 'Befitting (github.com/pietrobb)';
    try {
      final text = await () async {
        final response = await (await client.getUrl(Uri.parse(_url))).close();
        if (response.statusCode != 200) throw HttpException('${response.statusCode}');
        return response.transform(utf8.decoder).join();
      }().timeout(const Duration(seconds: 8));
      jsonDecode(text);
      final slovak = text.replaceAll('"name_en"', '"name:sk"'); // Bez slovenského názvu ostane miestny.
      await _cache.writeAsString(slovak);
      return slovak;
    } on Exception {
      return _cache.existsSync() ? _cache.readAsString() : plain;
    } finally {
      client.close(force: true);
    }
  }
}

/// Kade sa dnes chodilo: všetky dnešné trasy na jednej mape.
class DayMapPage extends StatefulWidget {
  const DayMapPage({required this.walks, required this.steps, required this.base, super.key});

  final List<Track> walks;
  final int? steps;
  final MapBase base;

  @override
  State<DayMapPage> createState() => _DayMapPageState();
}

class _DayMapPageState extends State<DayMapPage> {
  late Future<String> _style = widget.base.style();
  MapLibreMapController? _map;

  Future<void> _draw() async {
    final map = _map!;
    await map.addGeoJsonSource('walks', walksGeoJson(widget.walks));
    Future<void> line(String id, String color, double width) => map.addLineLayer(
      'walks',
      id,
      LineLayerProperties(lineColor: color, lineWidth: width, lineCap: 'round', lineJoin: 'round'),
      filter: ['==', r'$type', 'LineString'],
      enableInteraction: false,
    );
    await line('walks-edge', '#FFFFFF', 9);
    await line('walks-line', '#FF6A48', 5);
    await map.addCircleLayer(
      'walks',
      'walks-start',
      const CircleLayerProperties(
        circleRadius: 6,
        circleColor: '#FFFFFF',
        circleStrokeColor: '#23112F',
        circleStrokeWidth: 4,
      ),
      filter: ['==', r'$type', 'Point'],
      enableInteraction: false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final bounds = walksBounds(widget.walks);
    final (sw, ne) = (bounds.southwest, bounds.northeast);
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Palette.mint,
        foregroundColor: Palette.ink,
        title: Text('Kade som dnes chodil', style: display(22, weight: 800)),
      ),
      body: Column(
        children: [
          Expanded(
            child: FutureBuilder(
              future: _style,
              builder: (context, style) => style.connectionState != ConnectionState.done
                  ? const ColoredBox(
                      color: Palette.mintTint,
                      child: Center(child: CircularProgressIndicator()),
                    )
                  : MapLibreMap(
                      key: ValueKey(style.data),
                      styleString: style.data!,
                      initialCameraPosition: CameraPosition(
                        target: LatLng((sw.latitude + ne.latitude) / 2, (sw.longitude + ne.longitude) / 2),
                        zoom: 14,
                      ),
                      minMaxZoomPreference: const MinMaxZoomPreference(null, 18),
                      rotateGesturesEnabled: false,
                      tiltGesturesEnabled: false,
                      onMapCreated: (map) {
                        _map = map;
                        map.moveCamera(CameraUpdate.newLatLngBounds(bounds, left: 40, top: 40, right: 40, bottom: 40));
                      },
                      onStyleLoadedCallback: _draw,
                    ),
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 8,
                children: [
                  Text(walksSummary(widget.walks), style: display(26, weight: 800)),
                  if (widget.steps case final steps?)
                    Text('Kroky za celý deň: ${grouped(steps)}', style: body(15, weight: 600)),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    activeTrackColor: Palette.hillGreen,
                    title: Text('Mapový podklad z internetu', style: body(15, weight: 600)),
                    subtitle: Text('Server mapy uvidí približnú oblasť, trasu nie.', style: body(13)),
                    value: widget.base.enabled,
                    onChanged: (on) => setState(() {
                      widget.base.enabled = on;
                      _style = widget.base.style();
                    }),
                  ),
                  Text('© OpenStreetMap, OpenMapTiles, OpenFreeMap', style: body(12)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Vstup na mapu z obrazovky Pohyb.
class WalksToday extends StatelessWidget {
  const WalksToday(this.walks, {required this.onTap, super.key});

  final List<Track> walks;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: Palette.mintTint,
    borderRadius: BorderRadius.circular(20),
    clipBehavior: Clip.antiAlias,
    child: ListTile(
      onTap: walks.isEmpty ? null : onTap,
      leading: const Icon(Icons.map_outlined, color: Palette.ink),
      title: Text('Kade som dnes chodil', style: body(15, weight: 600)),
      subtitle: Text(walksSummary(walks), style: body(13)),
      trailing: walks.isEmpty ? null : const Icon(Icons.chevron_right, color: Palette.ink),
    ),
  );
}
