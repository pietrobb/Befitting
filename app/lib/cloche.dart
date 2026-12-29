import 'package:befitting_core/befitting_core.dart';
import 'dart:math';

import 'package:flutter/material.dart';

import 'design.dart';
import 'track_view.dart';

/// Strieborný poklop: príjem dňa po jedlách oproti cieľu.
class Cloche extends StatelessWidget {
  const Cloche({required this.meals, required this.goal, required this.onGoal, super.key});

  /// Kalórie jedál v poradí, v akom sa jedli.
  final List<double> meals;

  /// `null` = cieľ ešte nie je zadaný.
  final double? goal;
  final VoidCallback onGoal;

  @override
  Widget build(BuildContext context) {
    final sum = meals.fold(0.0, (a, b) => a + b).round();
    return GestureDetector(
      onTap: onGoal,
      child: AspectRatio(
        aspectRatio: 350 / 186,
        child: CustomPaint(
          painter: _ClochePainter(meals, goal),
          child: FractionallySizedBox(
            widthFactor: 0.52,
            heightFactor: 0.5,
            alignment: const Alignment(0, 0.52),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Expanded(
                  child: FittedBox(child: Text(grouped(sum), style: display(60, weight: 800).copyWith(height: 1))),
                ),
                FittedBox(
                  child: Text(
                    goal == null ? tr('kcal · zadať cieľ') : tr('z {0} kcal', [grouped(goal!.round())]),
                    style: body(15, weight: 600),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ClochePainter extends CustomPainter {
  _ClochePainter(this.meals, this.goal);

  final List<double> meals;
  final double? goal;
  final bool _dark = Palette.dark;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 350);
    final ink = Paint()..color = Palette.ink;
    canvas.drawCircle(const Offset(175, 18), 9, ink);
    canvas.drawArc(
      Rect.fromCircle(center: const Offset(175, 164), radius: 134),
      pi,
      pi,
      true,
      Paint()..color = Palette.surface,
    );
    final ring = Rect.fromCircle(center: const Offset(175, 164), radius: 121);
    Paint band(Color c) => Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 26
      ..color = c;
    canvas.drawArc(ring, pi, pi, false, band(Palette.clocheRing));
    // Prekročenie cieľa sa neupozorňuje farbou, poklop je len plný.
    if (goal case final g?) {
      final full = max(g, meals.fold(0.0, (a, b) => a + b));
      var from = pi;
      for (final (i, kcal) in meals.indexed) {
        final sweep = pi * kcal / full;
        canvas.drawArc(ring, from, sweep, false, band(const [Palette.tomato, Palette.mustard, Palette.sky][i % 3]));
        from += sweep;
      }
    }
    canvas.drawRRect(RRect.fromLTRBR(14, 164, 336, 176, const Radius.circular(6)), ink);
  }

  @override
  bool shouldRepaint(_ClochePainter old) => old._dark != _dark || old.goal != goal || '${old.meals}' != '$meals';
}
