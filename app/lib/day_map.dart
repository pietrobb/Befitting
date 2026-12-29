import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:befitting_core/befitting_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:maplibre_gl/maplibre_gl.dart';

import 'design.dart';
import 'pace_view.dart';

/// Čiary trás, ich úseky zafarbené podľa tempa, zastávky a začiatky. Pri vybranej trase ostatné vyblednú.
Map<String, dynamic> walksGeoJson(List<Track> walks, {Track? selected}) {
  Map<String, dynamic> feature(Track t, String part, String type, Object coordinates, [Color? color]) => {
    'type': 'Feature',
    'properties': {
      'part': part,
      'color': ?(color == null ? null : _hex(color)),
      'opacity': selected == null || t == selected ? 1 : 0.35,
    },
    'geometry': {'type': type, 'coordinates': coordinates},
  };
  List<double> at(TrackPoint p) => [p.lon, p.lat];
  return {
    'type': 'FeatureCollection',
    'features': [
      for (final t in [...walks.where((t) => t != selected), if (walks.contains(selected)) selected!]) ...[
        feature(t, 'route', 'LineString', [...t.path.map(at)]),
        for (final r in t.pace.runs) feature(t, 'run', 'LineString', [...r.points.map(at)], bandColor(r.band)),
        for (final s in t.pace.stops) feature(t, 'stop', 'Point', at(s.at)),
        feature(t, 'start', 'Point', at(t.path.first)),
      ],
    ],
  };
}

String _hex(Color c) => '#${(c.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';

LatLngBounds walksBounds(List<Track> walks) {
  final points = [for (final t in walks) ...t.path];
  final lats = points.map((p) => p.lat), lons = points.map((p) => p.lon);
  return LatLngBounds(
    southwest: LatLng(lats.reduce(min), lons.reduce(min)),
    northeast: LatLng(lats.reduce(max), lons.reduce(max)),
  );
}

/// Trasa najbližšie k ťuknutiu, najviac [withinM] metrov od neho.
Track? walkNear(List<Track> walks, double lat, double lon, double withinM) {
  const perDegree = 111194.93;
  final shrink = cos(lat * pi / 180);
  Offset at(TrackPoint p) => Offset((p.lon - lon) * shrink, p.lat - lat) * perDegree;
  Track? best;
  var nearest = withinM;
  for (final t in walks) {
    for (var i = 1; i < t.path.length; i++) {
      final (a, b) = (at(t.path[i - 1]), at(t.path[i]));
      final ab = b - a;
      final along = ab.distanceSquared == 0
          ? 0.0
          : (-(a.dx * ab.dx + a.dy * ab.dy) / ab.distanceSquared).clamp(0.0, 1.0);
      final d = (a + ab * along).distance;
      if (d <= nearest) (best, nearest) = (t, d);
    }
  }
  return best;
}

/// Podklad mapy. Bez internetu alebo po vypnutí ostane jednofarebný, trasa sa kreslí vždy (P11).
class MapBase {
  MapBase(this._dir) : _off = File('$_dir/map_off');

  static String get _url => 'https://tiles.openfreemap.org/styles/${Palette.dark ? 'fiord' : 'liberty'}';
  static String get plain =>
      '{"version":8,"sources":{},"layers":'
      '[{"id":"plain","type":"background","paint":{"background-color":"${_hex(Palette.mintTint)}"}}]}';

  final String _dir;
  File get _cache => File('$_dir/map_style${Palette.dark ? '_dark' : ''}.json');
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
      // Názvy miest v jazyku appky; kde taký nie je, ostane miestny.
      final local = text.replaceAll('"name_en"', '"name:${I18n.language == 'nb' ? 'no' : I18n.language}"');
      await _cache.writeAsString(local);
      return local;
    } on Exception {
      return _cache.existsSync() ? _cache.readAsString() : plain;
    } finally {
      client.close(force: true);
    }
  }
}

/// Mapa trás. Ťuknutie na čiaru ju vyberie, ťuknutie vedľa výber zruší.
class RouteMap extends StatefulWidget {
  const RouteMap(this.walks, {required this.base, required this.selected, required this.onPick, super.key});

  final List<Track> walks;
  final MapBase base;
  final Track? selected;
  final ValueChanged<Track?> onPick;

  @override
  State<RouteMap> createState() => _RouteMapState();
}

class _RouteMapState extends State<RouteMap> {
  late final Future<String> _style = widget.base.style();
  MapLibreMapController? _map;
  bool _drawn = false;

  Map<String, dynamic> get _shapes => walksGeoJson(widget.walks, selected: widget.selected);

  CameraUpdate get _view => CameraUpdate.newLatLngBounds(
    walksBounds(widget.walks.contains(widget.selected) ? [widget.selected!] : widget.walks),
    left: 40,
    top: 40,
    right: 40,
    bottom: 40,
  );

  @override
  void didUpdateWidget(RouteMap old) {
    super.didUpdateWidget(old);
    final picked = old.selected?.id != widget.selected?.id;
    if (!_drawn || !picked && listEquals(old.walks, widget.walks)) return;
    _map!.setGeoJsonSource('walks', _shapes);
    if (picked) _map!.animateCamera(_view);
  }

  Future<void> _draw() async {
    final map = _map!;
    await map.addGeoJsonSource('walks', _shapes);
    const opacity = ['get', 'opacity'];
    Future<void> line(String part, Object color, double width) => map.addLineLayer(
      'walks',
      'walks-$part',
      LineLayerProperties(
        lineColor: color,
        lineWidth: width,
        lineCap: 'round',
        lineJoin: 'round',
        lineOpacity: opacity,
      ),
      filter: ['==', 'part', part],
      enableInteraction: false,
    );
    Future<void> dot(String part, Color color, double radius, double stroke) => map.addCircleLayer(
      'walks',
      'walks-$part',
      CircleLayerProperties(
        circleRadius: radius,
        circleColor: _hex(color),
        circleStrokeColor: _hex(Palette.onAccent),
        circleStrokeWidth: stroke,
        circleOpacity: opacity,
        circleStrokeOpacity: opacity,
      ),
      filter: ['==', 'part', part],
      enableInteraction: false,
    );
    await line('route', '#FFFFFF', 9);
    await line('run', ['get', 'color'], 5);
    await dot('stop', Palette.mustard, 5, 2);
    await dot('start', Colors.white, 6, 4);
    // Výber sa mohol zmeniť, kým sa mapa kreslila.
    await map.setGeoJsonSource('walks', _shapes);
    _drawn = true;
  }

  Future<void> _tap(LatLng at) async {
    final meters = await _map!.getMetersPerPixelAtLatitude(at.latitude);
    if (mounted) widget.onPick(walkNear(widget.walks, at.latitude, at.longitude, 28 * meters));
  }

  @override
  Widget build(BuildContext context) {
    final bounds = walksBounds(widget.walks);
    final (sw, ne) = (bounds.southwest, bounds.northeast);
    return FutureBuilder(
      future: _style,
      builder: (context, style) => style.connectionState != ConnectionState.done
          ? ColoredBox(
              color: Palette.mintTint,
              child: Center(child: CircularProgressIndicator()),
            )
          : MapLibreMap(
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
                map.moveCamera(_view);
              },
              onStyleLoadedCallback: _draw,
              onMapClick: (_, at) => _tap(at),
            ),
    );
  }
}
