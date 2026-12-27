/// Spotreba batérie z denníka `diag.csv` pre test T14. Ide o spotrebu celého telefónu.
class BatteryReport {
  const BatteryReport({this.activePercentPerHour, this.idlePercentPerDay});

  factory BatteryReport.parse(String text) {
    var activeMs = 0, activeDrop = 0, idleMs = 0, idleDrop = 0;
    var active = false;
    (int, int, bool)? previous;
    for (final line in text.split('\n')) {
      final p = line.split(';');
      if (p.length != 6) continue;
      final time = int.tryParse(p[0]);
      final percent = int.tryParse(p[3]);
      if (time == null || percent == null) continue;
      final charging = p[5] == '1';
      if (previous case (final t, final before, false) when !charging && time > t) {
        if (active) {
          activeMs += time - t;
          activeDrop += before - percent;
        } else {
          idleMs += time - t;
          idleDrop += before - percent;
        }
      }
      if (p[1] == 'state') active = !p[2].startsWith('IDLE');
      previous = (time, percent, charging);
    }
    const hour = 3600000;
    // Batéria sa hlási po celých percentách, z krátkeho času by vyšiel nezmysel.
    return BatteryReport(
      activePercentPerHour: activeMs >= hour ? activeDrop * hour / activeMs : null,
      idlePercentPerDay: idleMs >= 12 * hour ? idleDrop * 24 * hour / idleMs : null,
    );
  }

  final double? activePercentPerHour;
  final double? idlePercentPerDay;
}
