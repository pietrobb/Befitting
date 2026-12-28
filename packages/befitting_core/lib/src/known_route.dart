import 'dart:math';

import 'track.dart';

/// Tvar trasy na porovnanie: bod každých 50 m v metroch od prvého.
class RouteShape {
  RouteShape._(this.lat, this.lon, this.points, this.meters);

  /// `null` pre pohyb bez trasy a kratší než 300 m, tam by sa podobalo všetko.
  static RouteShape? of(Track t) {
    if (t.hasResults) return t.savedShape == null ? null : decode(t.savedShape!);
    if (!t.outside || t.kind == null || t.distanceM < 300) return null;
    return _sample([for (final p in t.path) (p.lat, p.lon)]);
  }

  /// Tvar uložený cez [encode].
  static RouteShape? decode(String text) {
    try {
      return _sample([
        for (final p in text.split(' '))
          if (p.split(',') case [final a, final b]) (double.parse(a), double.parse(b)),
      ]);
    } on FormatException {
      return null;
    }
  }

  static const _step = 50.0;
  static const _perDegree = 111194.93;

  static RouteShape? _sample(List<(double, double)> path) {
    if (path.length < 2) return null;
    final (lat, lon) = path.first;
    final shrink = cos(lat * pi / 180);
    Point<double> at((double, double) p) => Point((p.$2 - lon) * shrink * _perDegree, (p.$1 - lat) * _perDegree);
    // Chvenie GPS by cestu predĺžilo, preto sa berie bod až po 30 m.
    final coarse = [at(path.first)];
    for (final p in path.map(at)) {
      if (p.distanceTo(coarse.last) >= 30) coarse.add(p);
    }
    final end = at(path.last);
    if (coarse.last != end) coarse.add(end);
    final points = [coarse.first];
    var left = _step;
    var meters = 0.0;
    for (var i = 1; i < coarse.length; i++) {
      var a = coarse[i - 1];
      final b = coarse[i];
      var d = a.distanceTo(b);
      meters += d;
      while (d >= left) {
        a = a + (b - a) * (left / d);
        points.add(a);
        d -= left;
        left = _step;
      }
      left -= d;
    }
    points.add(end);
    return RouteShape._(lat, lon, points, meters);
  }

  final double lat;
  final double lon;
  final List<Point<double>> points;
  final double meters;

  String encode() {
    final shrink = cos(lat * pi / 180);
    return [
      for (final p in points)
        '${(lat + p.y / _perDegree).toStringAsFixed(5)},${(lon + p.x / _perDegree / shrink).toStringAsFixed(5)}',
    ].join(' ');
  }

  /// Rovnaká cesta, hoci aj opačným smerom: podobná dĺžka a aspoň 85 % každej z nich do 40 m od druhej.
  bool sameAs(RouteShape o) {
    if ((meters - o.meters).abs() > 0.15 * max(meters, o.meters)) return false;
    final shift = Point((o.lon - lon) * cos(lat * pi / 180) * _perDegree, (o.lat - lat) * _perDegree);
    if (shift.magnitude > meters) return false;
    final other = [for (final p in o.points) p + shift];
    return _near(points, other) && _near(other, points);
  }

  /// Vzdialenosť k bodom, nie k čiaram: pri kroku 50 m to pridá najviac niekoľko metrov.
  static bool _near(List<Point<double>> a, List<Point<double>> b) {
    var allowed = (0.15 * a.length).floor();
    for (final p in a) {
      if (b.any((q) => p.squaredDistanceTo(q) <= 47 * 47)) continue;
      if (--allowed < 0) return false;
    }
    return true;
  }
}
