import 'dart:math';

/// Úsek trasy a jeho sklon (prevýšenie delené dĺžkou).
typedef Segment = ({double meters, double slope});

/// Energia chôdze navyše oproti pokoju v J na kilogram a meter, Minetti a kol. 2002.
double walkingCost(double slope) {
  final i = slope.clamp(-0.45, 0.45);
  return 280.5 * pow(i, 5) - 58.7 * pow(i, 4) - 76.8 * pow(i, 3) + 51.9 * i * i + 19.6 * i + 2.5;
}

double walkingKcal(double weightKg, Iterable<Segment> segments) =>
    weightKg / 4184 * segments.fold(0.0, (sum, s) => sum + s.meters * walkingCost(s.slope));
