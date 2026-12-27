import 'dart:math';

import 'package:befitting_core/befitting_core.dart';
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
  return depth > top ? 'najviac ${depth.round()} m pod štartom' : 'najviac ${top.round()} m nad štartom';
}

/// Tvar trasy bez mapového podkladu. Vrstevnice okolo nej sú len ozdoba, nie terén.
class RoutePainter extends CustomPainter {
  RoutePainter(this.track);

  final Track track;

  @override
  void paint(Canvas canvas, Size size) {
    final points = track.path;
    if (points.length < 2) return;
    final shrink = cos(points.first.lat * pi / 180);
    final flat = [for (final p in points) Offset(p.lon * shrink, -p.lat)];
    final left = flat.map((p) => p.dx).reduce(min), right = flat.map((p) => p.dx).reduce(max);
    final top = flat.map((p) => p.dy).reduce(min), bottom = flat.map((p) => p.dy).reduce(max);
    // Najmenej asi 50 m na šírku, aby sa z chvenia na mieste nestala veľká trasa.
    final scale = min(size.width / max(right - left, 0.00045), size.height / max(bottom - top, 0.00045));
    final middle = Offset((left + right) / 2, (top + bottom) / 2);
    final line = [for (final p in flat) (p - middle) * scale + size.center(Offset.zero)];

    final path = Path()..addPolygon(line, false);
    void stroke(double width, Color color, [Path? part]) => canvas.drawPath(
      part ?? path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = width
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = color,
    );
    stroke(150, const Color(0xFF7BE0B6));
    stroke(96, const Color(0xFFA5EDCE));
    stroke(46, const Color(0xFFD6F8E9));
    stroke(11, Colors.white);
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
    canvas.drawCircle(line.first, 4, Paint()..color = Colors.white);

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
  bool shouldRepaint(RoutePainter old) => old.track != track;
}

/// Výškový profil podľa času. Výška je nad začiatkom, nadmorskú barometer sám nepozná.
class ProfilePainter extends CustomPainter {
  ProfilePainter(this.track);

  final Track track;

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
  bool shouldRepaint(ProfilePainter old) => old.track != track;
}
