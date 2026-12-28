import 'dart:convert';
import 'dart:io';

/// Spotreba batérie pre test T14. Ide o spotrebu celého telefónu.
typedef BatteryReport = ({double? activePercentPerHour, double? idlePercentPerDay});

/// Číta denník `diag.csv`, do ktorého služba len pripisuje. Opakované [load] číta iba nové riadky.
class BatteryLog {
  BatteryLog(this._file);

  final File _file;

  /// Koľko bajtov je už započítaných.
  int _read = 0;
  var _activeMs = 0, _activeDrop = 0, _idleMs = 0, _idleDrop = 0;
  bool _active = false;
  (int, int, bool)? _previous;

  Future<BatteryReport> load() async {
    final length = _file.existsSync() ? await _file.length() : 0;
    if (length < _read) {
      // Plný denník sa odkladá a začína sa nový, zmazať ho môže aj používateľ.
      _read = _activeMs = _activeDrop = _idleMs = _idleDrop = 0;
      _active = false;
      _previous = null;
    }
    if (length > _read) {
      final from = await _file.open();
      try {
        await from.setPosition(_read);
        final bytes = await from.read(length - _read);
        final end = bytes.lastIndexOf(0x0A) + 1; // Posledný riadok sa možno ešte len píše.
        utf8.decode(bytes.sublist(0, end), allowMalformed: true).split('\n').forEach(_add);
        _read += end;
      } finally {
        await from.close();
      }
    }
    const hour = 3600000;
    // Batéria sa hlási po celých percentách, z krátkeho času by vyšiel nezmysel.
    return (
      activePercentPerHour: _activeMs >= hour ? _activeDrop * hour / _activeMs : null,
      idlePercentPerDay: _idleMs >= 12 * hour ? _idleDrop * 24 * hour / _idleMs : null,
    );
  }

  void _add(String line) {
    final p = line.split(';');
    if (p.length != 6) return;
    final time = int.tryParse(p[0]);
    final percent = int.tryParse(p[3]);
    if (time == null || percent == null) return;
    final charging = p[5] == '1';
    if (_previous case (final t, final before, false) when !charging && time > t) {
      if (_active) {
        _activeMs += time - t;
        _activeDrop += before - percent;
      } else {
        _idleMs += time - t;
        _idleDrop += before - percent;
      }
    }
    if (p[1] == 'state') _active = !p[2].startsWith('IDLE');
    _previous = (time, percent, charging);
  }
}
