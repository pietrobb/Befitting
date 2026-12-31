import 'package:befitting_core/befitting_core.dart';
import 'dart:math';

import 'package:flutter/material.dart';

import 'design.dart';

/// Body v čase a čiara trendu cez ne. Zvislá os je len taká vysoká, aby bolo vidno zmenu.
class TrendChart extends StatelessWidget {
  const TrendChart({
    required this.from,
    required this.to,
    required this.dots,
    required this.line,
    required this.label,
    this.format = _whole,
    this.mark,
    super.key,
  });

  final DateTime from;
  final DateTime to;
  final Map<DateTime, double> dots;
  final Map<DateTime, double> line;

  /// Deň vyznačený zvislou čiarou.
  final DateTime? mark;

  /// Opis pre čítačku obrazovky.
  final String label;
  final String Function(double) format;

  static String _whole(double v) => '${v.round()}';

  @override
  Widget build(BuildContext context) => Semantics(
    label: label,
    child: SizedBox(
      height: 124,
      child: CustomPaint(size: Size.infinite, painter: _TrendPainter(this)),
    ),
  );
}

class _TrendPainter extends CustomPainter {
  const _TrendPainter(this.c);

  final TrendChart c;

  @override
  void paint(Canvas canvas, Size size) {
    final values = [...c.dots.values, ...c.line.values];
    if (values.isEmpty) return;
    var (low, high) = (values.reduce(min), values.reduce(max));
    // Pod kilogram rozdielu by šum váhy vyzeral ako hory.
    if (high - low < 1) (low, high) = ((low + high) / 2 - 0.5, (low + high) / 2 + 0.5);
    const axis = 38.0;
    final days = max(1, c.to.difference(c.from).inDays);
    Offset at(DateTime d, double v) => Offset(
      axis + 4 + (size.width - axis - 8) * d.difference(c.from).inDays / days,
      8 + (size.height - 16) * (high - v) / (high - low),
    );

    final grid = Paint()
      ..color = Palette.divider
      ..strokeWidth = 1.5;
    for (final v in [low, high]) {
      final y = at(c.from, v).dy;
      canvas.drawLine(Offset(axis, y), Offset(size.width, y), grid);
      final t = TextPainter(
        text: TextSpan(text: c.format(v), style: body(12)),
        textDirection: TextDirection.ltr,
      )..layout();
      t.paint(canvas, Offset(0, (y - t.height / 2).clamp(0, size.height - t.height)));
      t.dispose();
    }
    if (c.mark case final day?) {
      final x = at(day, low).dx;
      canvas.drawLine(
        Offset(x, 0),
        Offset(x, size.height),
        Paint()
          ..color = Palette.tomato
          ..strokeWidth = 2,
      );
    }
    final dot = Paint()..color = Palette.sky;
    for (final MapEntry(:key, :value) in c.dots.entries) {
      canvas.drawCircle(at(key, value), days > 60 ? 2 : 3.5, dot);
    }
    final points = [for (final MapEntry(:key, :value) in c.line.entries) at(key, value)];
    if (points.length > 1) {
      canvas.drawPath(
        Path()..addPolygon(points, false),
        Paint()
          ..color = Palette.ink
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
    }
    if (c.dots[c.mark] case final v?) canvas.drawCircle(at(c.mark!, v), 6, Paint()..color = Palette.tomato);
  }

  @override
  bool shouldRepaint(_TrendPainter old) => old.c != c;
}

typedef Bar = ({String label, double? value});

/// Stĺpce po dňoch alebo týždňoch, `null` = bez údajov. [line] je priemer.
class BarChart extends StatelessWidget {
  const BarChart(this.bars, {required this.color, required this.unit, this.line, super.key});

  final List<Bar> bars;
  final Color color;
  final String unit;
  final double? line;

  static String _amount(double v) => v >= 10 ? '${v.round()}' : v.toStringAsFixed(1).replaceAll('.', I18n.decimal);

  @override
  Widget build(BuildContext context) {
    final most = max(line ?? 0, bars.fold(0.0, (s, b) => max(s, b.value ?? 0)));
    // Popis pod každým stĺpcom by sa pri mesiaci a roku prekrýval.
    final step = (bars.length / 7).ceil();
    final few = bars.length <= 7;
    return Semantics(
      label: [
        for (final b in bars)
          if (b.value != null) '${b.label} ${_amount(b.value!)} ${tr(unit)}',
      ].join(', '),
      excludeSemantics: true,
      child: Column(
        children: [
          SizedBox(
            height: few ? 122 : 96,
            child: Stack(
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    for (final b in bars)
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            if (few && (b.value ?? 0) > 0)
                              FittedBox(child: Text(_amount(b.value!), maxLines: 1, style: body(12, weight: 600))),
                            Container(
                              height: b.value == null || most == 0 ? 2 : 2 + 92 * b.value! / most,
                              margin: EdgeInsets.symmetric(horizontal: bars.length > 30 ? 0.5 : 2),
                              decoration: BoxDecoration(
                                color: b.value == null ? Palette.divider : color,
                                borderRadius: BorderRadius.circular(bars.length > 30 ? 1 : 4),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
                if (line != null && most > 0)
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 1 + 92 * line! / most,
                    child: Container(height: 2, color: Palette.ink),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              for (var i = 0; i < bars.length; i += step)
                Expanded(
                  flex: min(step, bars.length - i),
                  child: Text(
                    bars[i].label,
                    maxLines: 1,
                    softWrap: false,
                    overflow: TextOverflow.visible,
                    textAlign: step == 1 ? TextAlign.center : TextAlign.left,
                    style: body(11, weight: 600),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Podiel ako vodorovný pás s percentom.
class ShareBar extends StatelessWidget {
  const ShareBar(this.name, this.share, {required this.of, required this.color, this.back, super.key});

  final String name;

  /// Časť celku od 0 do 1. Pás je celý plný pri [of].
  final double share;
  final double of;
  final Color color;

  /// Podklad pásu, `null` = farba karty.
  final Color? back;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 5),
    child: Row(
      spacing: 10,
      children: [
        SizedBox(
          width: 104,
          child: Text(name, maxLines: 2, overflow: TextOverflow.ellipsis, style: body(14, weight: 600)),
        ),
        Expanded(
          child: ExcludeSemantics(
            child: LinearProgressIndicator(
              value: of == 0 ? 0 : (share / of).clamp(0, 1),
              minHeight: 18,
              borderRadius: BorderRadius.circular(9),
              color: color,
              backgroundColor: back ?? Palette.surface,
            ),
          ),
        ),
        SizedBox(
          width: 42,
          child: Text('${(share * 100).round()} %', textAlign: TextAlign.right, style: body(14, weight: 600)),
        ),
      ],
    ),
  );
}
