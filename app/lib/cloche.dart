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
        aspectRatio: 350 / _ClochePainter.height,
        child: CustomPaint(
          painter: _ClochePainter(meals, goal),
          child: FractionallySizedBox(
            widthFactor: 0.52,
            heightFactor: 0.59,
            alignment: const Alignment(0, 0.32),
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

/// Riadok nad poklopom: koľko sa dá ešte zjesť, aby zostal nastavený deficit.
class RoomLeft extends StatelessWidget {
  const RoomLeft(this.kcal, {required this.open, this.line, super.key});

  /// Denný cieľ mínus zjedené, záporné nad cieľom.
  final int kcal;

  /// Deň ešte trvá.
  final bool open;

  /// Čo k malému zvyšku hovorí komentátor, `null` = obyčajný text.
  final String? line;

  /// Pod touto hodnotou sa na výdatnú večeru treba ešte hýbať.
  static const little = 300;
  static bool isLittle(int kcal) => kcal >= 0 && kcal < little;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Container(
      padding: const EdgeInsets.fromLTRB(18, 8, 18, 8),
      decoration: BoxDecoration(color: Palette.pinkSoft, borderRadius: BorderRadius.circular(20)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            spacing: 10,
            children: [
              Expanded(
                child: Text(
                  kcal < 0
                      ? tr('Nad denným cieľom')
                      : open
                      ? tr('Ešte môžete zjesť')
                      : tr('Do cieľa zostalo'),
                  style: body(16, weight: 600),
                ),
              ),
              Icon(Icons.arrow_forward_rounded, size: 22, color: Palette.ink),
              Text.rich(
                TextSpan(
                  text: grouped(kcal.abs()),
                  style: display(28, weight: 800),
                  children: [TextSpan(text: ' ${tr('kcal')}', style: body(15, weight: 600).copyWith(letterSpacing: 0))],
                ),
              ),
            ],
          ),
          if (open && isLittle(kcal))
            Text(line ?? tr('Chcete výdatnejšiu večeru? Choďte si zabehať.'), style: voice.copyWith(fontSize: 16)),
        ],
      ),
    ),
  );
}

class _ClochePainter extends CustomPainter {
  _ClochePainter(this.meals, this.goal);

  final List<double> meals;
  final double? goal;
  final bool _dark = Palette.dark;

  /// Výška kresby pri šírke 350.
  static const height = 158.0;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 350);
    canvas.translate(0, height - 186);
    final ink = Paint()..color = Palette.ink;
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
