import 'dart:math';

import 'package:befitting_core/befitting_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'design.dart';
import 'pace_view.dart';

/// Najvyššie miesto trasy, `null` na rovine alebo bez barometra.
({int timeMs, double heightM})? summit(Track t) {
  final h = t.heights;
  if (h == null) return null;
  final top = h.reduce(max);
  if (top - h.reduce(min) < 10) return null;
  return (timeMs: t.pressures[h.indexOf(top)].timeMs, heightM: top);
}

/// Popis k profilu: čo je od štartu ďalej, vrchol alebo dno údolia. `null` na rovine alebo bez barometra.
String? extremeLabel(Track t) {
  final top = summit(t)?.heightM;
  if (top == null) return null;
  final depth = -t.heights!.reduce(min);
  return depth > top
      ? tr('najviac {0} m pod štartom', [depth.round()])
      : tr('najviac {0} m nad štartom', [top.round()]);
}

/// Tvar trasy bez mapového podkladu. Vrstevnice okolo nej sú len ozdoba, nie terén.
class RoutePainter extends CustomPainter {
  RoutePainter(this.tracks);

  /// Každá má aspoň dva body.
  final List<Track> tracks;
  final bool _dark = Palette.dark;

  @override
  void paint(Canvas canvas, Size size) {
    final shrink = cos(tracks.first.path.first.lat * pi / 180);
    Offset project(TrackPoint p) => Offset(p.lon * shrink, -p.lat);
    final flat = [for (final t in tracks) ...t.path.map(project)];
    final left = flat.map((p) => p.dx).reduce(min), right = flat.map((p) => p.dx).reduce(max);
    final top = flat.map((p) => p.dy).reduce(min), bottom = flat.map((p) => p.dy).reduce(max);
    // Najmenej asi 50 m na šírku, aby sa z chvenia na mieste nestala veľká trasa.
    final scale = min(size.width / max(right - left, 0.00045), size.height / max(bottom - top, 0.00045));
    final middle = Offset((left + right) / 2, (top + bottom) / 2);
    final lines = [
      for (final t in tracks) [for (final p in t.path) (project(p) - middle) * scale + size.center(Offset.zero)],
    ];

    final all = Path();
    for (final line in lines) {
      all.addPolygon(line, false);
    }
    void stroke(double width, Color color, [Path? part]) => canvas.drawPath(
      part ?? all,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = width
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = color,
    );
    for (final (i, width) in const [150.0, 96.0, 46.0, 11.0].indexed) {
      stroke(width, Palette.contours[i]);
    }
    for (final (i, t) in tracks.indexed) {
      _route(canvas, t, lines[i], stroke);
    }
  }

  void _route(Canvas canvas, Track track, List<Offset> line, void Function(double, Color, [Path?]) stroke) {
    final points = track.path;
    var from = 0;
    for (final r in track.pace.runs) {
      final to = from + r.points.length - 1;
      stroke(6, bandColor(r.band), Path()..addPolygon(line.sublist(from, to + 1), false));
      from = to;
    }

    final ink = Paint()..color = Palette.ink;
    for (final s in track.pace.stops) {
      final at = line[points.indexOf(s.at)];
      canvas.drawCircle(at, 6, ink);
      canvas.drawCircle(at, 4, Paint()..color = Palette.mustard);
    }
    canvas.drawCircle(line.first, 11, ink);
    canvas.drawCircle(line.first, 4, Paint()..color = Palette.surface);

    if (summit(track) case final s?) {
      var i = points.indexWhere((p) => p.timeMs >= s.timeMs);
      if (i < 0) i = points.length - 1;
      final foot = line[i];
      final tip = foot - const Offset(0, 36);
      canvas.drawLine(
        foot,
        tip,
        ink
          ..strokeWidth = 3
          ..strokeCap = StrokeCap.round,
      );
      canvas.drawPath(
        Path()..addPolygon([
          tip,
          tip + const Offset(26, 0),
          tip + const Offset(20, 8),
          tip + const Offset(26, 16),
          tip + const Offset(0, 16),
        ], true),
        Paint()..color = Palette.mustard,
      );
    }
  }

  @override
  bool shouldRepaint(RoutePainter old) => old._dark != _dark || !listEquals(old.tracks, tracks);
}

/// Výškový profil podľa času. Výška je nad začiatkom, nadmorskú barometer sám nepozná.
class ProfilePainter extends CustomPainter {
  ProfilePainter(this.track);

  final Track track;
  final bool _dark = Palette.dark;

  @override
  void paint(Canvas canvas, Size size) {
    final h = track.heights!;
    final low = h.reduce(min);
    // Najmenej 20 m na výšku, aby rovina vyzerala ako rovina.
    final range = max(h.reduce(max) - low, 20);
    final t0 = track.pressures.first.timeMs;
    final span = track.pressures.last.timeMs - t0;
    Offset at(int timeMs, double height) =>
        Offset(size.width * (timeMs - t0) / span, size.height - 18 - (size.height - 58) * (height - low) / range);

    final line = [for (var i = 0; i < h.length; i++) at(track.pressures[i].timeMs, h[i])];
    canvas.drawPath(
      Path()..addPolygon([Offset(0, size.height), ...line, Offset(size.width, size.height)], true),
      Paint()..color = Palette.hillGreen,
    );

    if (summit(track) case final s?) {
      final top = at(s.timeMs, s.heightM);
      final dash = Paint()
        ..color = Palette.mintTint
        ..strokeWidth = 2;
      for (var y = top.dy; y < size.height - 18; y += 8) {
        canvas.drawLine(Offset(top.dx, y), Offset(top.dx, y + 3), dash);
      }
      canvas.drawCircle(top, 7.25, Paint()..color = Palette.ink);
      canvas.drawCircle(top, 4.75, Paint()..color = Palette.mustard);
    }
  }

  @override
  bool shouldRepaint(ProfilePainter old) => old._dark != _dark || old.track != track;
}
