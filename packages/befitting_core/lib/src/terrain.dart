import 'dart:math';

import 'track.dart';

/// Výška terénu na mieste, kde bol používateľ vo chvíli [timeMs].
typedef HeightSample = ({int timeMs, double m});

/// Dlaždica výškového modelu, 256 × 256 bodov, pri nás má bod asi 25 m.
typedef TerrainTile = ({int x, int y});

const terrainZoom = 12;
const _side = 256;
const _tiles = 1 << terrainZoom;

/// Rozstup výšok na trase a polovica úseku, z ktorého sa berie priemer.
///
/// Model je hrubý, miestami má v sebe domy a stromy a poloha z GPS uhýba do svahu. Bez vyhladenia by z toho bolo na
/// skutočnej prechádzke po rovine popri kopci 150 m stúpania, takto je 80. Menej presné než barometer je to stále.
const _spacingM = 10.0;
const _halfWindowM = 60.0;

/// Menšia zmena výšky terénu sa do stúpania neráta.
const terrainStepM = 3.0;

/// Miesto na mape celého sveta v bodoch modelu.
(double, double) _pixel(TrackPoint p) {
  final s = sin(p.lat.clamp(-85, 85) * pi / 180);
  return ((p.lon + 180) / 360 * _tiles * _side - 0.5, (0.5 - log((1 + s) / (1 - s)) / (4 * pi)) * _tiles * _side - 0.5);
}

TerrainTile _tileOf(int px, int py) => (x: (px ~/ _side) % _tiles, y: (py ~/ _side).clamp(0, _tiles - 1));

/// Body trasy s rozstupom aspoň 10 m a ich vzdialenosť od začiatku.
List<(TrackPoint, double)> _spaced(List<TrackPoint> path) {
  final out = <(TrackPoint, double)>[];
  for (final p in path) {
    if (out.isEmpty) {
      out.add((p, 0));
      continue;
    }
    final (last, at) = out.last;
    final d = distanceBetween(last, p);
    if (d >= _spacingM) out.add((p, at + d));
  }
  return out;
}

/// Dlaždice, ktoré treba na výšky pozdĺž [path].
Set<TerrainTile> terrainTiles(List<TrackPoint> path) => {
  for (final (p, _) in _spaced(path))
    if (_pixel(p) case (final x, final y))
      for (final dx in [0, 1])
        for (final dy in [0, 1]) _tileOf(x.floor() + dx, y.floor() + dy),
};

/// Vyhladené výšky pozdĺž [path]. [height] vráti výšku bodu dlaždice v metroch.
List<HeightSample> terrainAlong(List<TrackPoint> path, double Function(TerrainTile tile, int x, int y) height) {
  double at(TrackPoint p) {
    final (x, y) = _pixel(p);
    final (x0, y0) = (x.floor(), y.floor());
    final (fx, fy) = (x - x0, y - y0);
    double m(int px, int py) => height(_tileOf(px, py), px % _side, py % _side);
    return (m(x0, y0) * (1 - fx) + m(x0 + 1, y0) * fx) * (1 - fy) +
        (m(x0, y0 + 1) * (1 - fx) + m(x0 + 1, y0 + 1) * fx) * fy;
  }

  final points = _spaced(path);
  final heights = [for (final (p, _) in points) at(p)];
  final out = <HeightSample>[];
  var (from, to, sum) = (0, 0, 0.0);
  for (final (p, along) in points) {
    while (to < points.length && points[to].$2 <= along + _halfWindowM) {
      sum += heights[to++];
    }
    while (points[from].$2 < along - _halfWindowM) {
      sum -= heights[from++];
    }
    out.add((timeMs: p.timeMs, m: sum / (to - from)));
  }
  return out;
}

/// Obsah súboru `.track` s výškami terénu. Sú pred koncom záznamu, ten musí zostať na konci súboru.
String withTerrain(String text, List<HeightSample> heights) {
  final lines = withoutTerrain(text).trimRight().split('\n');
  final end = lines.indexWhere((l) => l.startsWith('E;'));
  return [
    ...lines.take(end),
    for (final h in heights) 'Z;${h.timeMs};${h.m.toStringAsFixed(1)}',
    ...lines.skip(end),
    '',
  ].join('\n');
}

String withoutTerrain(String text) => text.split('\n').where((l) => !l.startsWith('Z;')).join('\n');
