import 'dart:math';

import 'track.dart';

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

/// Úsek na kolesách: dĺžka po svahu, sklon a čas bez státia.
typedef Ride = ({double meters, double slope, double seconds});

/// Energia navyše oproti pokoju v J: časť na kilogram človeka a časť, ktorá od jeho hmotnosti nezávisí.
typedef RideCost = ({double perKg, double fixed});

/// 1 MET, pokojový výdaj 1 kcal na kilogram za hodinu, vo W na kilogram.
const _met = 4184 / 3600;
const _gravity = 9.81;

/// Energia činnosti s náročnosťou [met] navyše oproti pokoju v J na kilogram.
double metCost(double met, Duration time) => max(0, met - 1) * _met * time.inSeconds;

/// Energia tela na jednotku vykonanej práce, ACSM: 1,8 ml kyslíka na kgm pri 3,5 ml na MET.
const _perWork = 1.8 * 6.12 / 3.5 * _met;

/// Energia jazdy bez motora.
///
/// Bicykel počíta silu na pohyb podľa Martina a kol. 1998 (valenie, vzduch, svah) a energiu tela podľa rovnice ACSM.
/// Kolobežka je z merania Kijima a kol. 2007, korčule z Compendium of Physical Activities 2024, svah pri oboch pridá
/// prácu proti gravitácii. Iný pohyb sa ráta podľa času ako mierny, 4 MET.
RideCost rideCost(Sport sport, Iterable<Ride> rides) {
  var (perKg, fixed) = (0.0, 0.0);
  for (final r in rides) {
    if (r.meters <= 0 || r.seconds <= 0) continue;
    final slope = r.slope.clamp(-0.3, 0.3);
    final mps = r.meters / r.seconds;
    final rise = r.meters * slope / sqrt(1 + slope * slope);
    double onSlope(double flat) => max(0, flat + _perWork * _gravity * rise);
    switch (sport) {
      case Sport.bike:
        final c = _bike(r.meters, rise, mps);
        perKg += c.perKg;
        fixed += c.fixed;
      case Sport.scooter:
        // Merané do 8 km/h, nad 15 km/h sa odráža menej a viac sa vezie.
        final oxygen = 0.062 * min(mps * 60, 250) + 8.655 - 3.5;
        perKg += onSlope(oxygen / 3.5 * _met * r.seconds);
      case Sport.skates:
        perKg += onSlope(_skatesPerMeter(mps * 3.6) * r.meters);
      case Sport.other:
        perKg += 3 * _met * r.seconds;
      case Sport.walk:
        throw ArgumentError.value(sport);
    }
  }
  return (perKg: perKg, fixed: fixed);
}

/// Bežný bicykel s 18 kg a vzpriamený jazdec: plocha 0,51 m² so súčiniteľom odporu 1,1, valivý odpor 0,006.
RideCost _bike(double meters, double rise, double mps) {
  final (bikeKg, chain, rolling, drag) = (18, 0.976, 0.006, 0.5 * 1.2 * 0.51 * 1.1);
  final perKgForce = _gravity * (rolling + rise / meters);
  final air = drag * mps * mps;
  // Či sa z kopca ešte šliape, rozhodne jazdec s 80 kg, aby bola energia priamo úmerná hmotnosti.
  if ((80 + bikeKg) * perKgForce + air <= 0) return (perKg: 0, fixed: 0);
  final work = _perWork * meters / chain;
  // K práci treba aj točenie nôh bez odporu, 1 MET.
  return (perKg: work * perKgForce + _met * meters / mps, fixed: work * (bikeKg * perKgForce + air));
}

/// Energia korčuľovania po rovine v J na kilogram a meter, medzi meranými rýchlosťami úmerne.
double _skatesPerMeter(double kmh) {
  const measured = [(14.4, 7.5), (17.7, 9.8), (21.35, 12.3), (24.0, 15.5)];
  double cost((double, double) m) => (m.$2 - 1) * _met * 3.6 / m.$1;
  if (kmh <= measured.first.$1) return cost(measured.first);
  for (var i = 1; i < measured.length; i++) {
    final (a, b) = (measured[i - 1], measured[i]);
    if (kmh <= b.$1) return cost(a) + (cost(b) - cost(a)) * (kmh - a.$1) / (b.$1 - a.$1);
  }
  return cost(measured.last);
}
