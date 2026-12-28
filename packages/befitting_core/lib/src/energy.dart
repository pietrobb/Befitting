import 'dart:math';

/// Úsek trasy: dĺžka po svahu, sklon (prevýšenie delené vodorovnou dĺžkou) a aká jeho časť sa bežala, 0 až 1.
typedef Segment = ({double meters, double slope, double running});

/// Energia chôdze navyše oproti pokoju v J na kilogram a meter, Minetti a kol. 2002.
double walkingCost(double slope) {
  final i = slope.clamp(-0.45, 0.45);
  return 280.5 * pow(i, 5) - 58.7 * pow(i, 4) - 76.8 * pow(i, 3) + 51.9 * i * i + 19.6 * i + 2.5;
}

/// To isté pre beh. Na rýchlosti behu nezáleží.
double runningCost(double slope) {
  final i = slope.clamp(-0.45, 0.45);
  return 155.4 * pow(i, 5) - 30.4 * pow(i, 4) - 43.3 * pow(i, 3) + 46.3 * i * i + 19.5 * i + 3.6;
}

/// Energia úseku v J na kilogram.
double segmentCost(Segment s) => s.meters * (s.running * runningCost(s.slope) + (1 - s.running) * walkingCost(s.slope));

/// Energia všetkých úsekov v J na kilogram.
double jouleCost(Iterable<Segment> segments) => segments.fold(0.0, (sum, s) => sum + segmentCost(s));

double onFootKcal(double weightKg, Iterable<Segment> segments) => weightKg / 4184 * jouleCost(segments);
