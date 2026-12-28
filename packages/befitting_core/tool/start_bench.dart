import 'dart:io';
import 'dart:math';

import 'package:befitting_core/befitting_core.dart';
import 'package:befitting_core/database.dart';

/// Hodinová prechádzka tak husto, ako ju zapisuje TrackingService.kt: GPS každých 5 s, tlak a kroky každú sekundu.
String walk(int start, Random r) {
  final out = StringBuffer('V;1\nS;$start;0;60\n');
  var north = 0.0, east = 0.0;
  for (var s = 0; s < 3600; s++) {
    final ms = start + s * 1000;
    out.writeln('B;$ms;${990 - 3 * sin(s / 600) + r.nextDouble() * 0.1}');
    out.writeln('K;$ms;2');
    if (s % 5 != 0) continue;
    north += 7 * cos(s / 900);
    east += 7 * sin(s / 900);
    out.writeln('P;$ms;${48 + north / 111194.93};${17 + east / 74400};${4 + r.nextDouble() * 4};180.0;1.4');
  }
  out.writeln('E;${start + 3600000};WALK;still');
  return '$out';
}

/// Koľko trvá príprava trás pri druhom a ďalšom spustení appky. Počet trás je prvý argument, inak 365.
Future<void> main(List<String> args) async {
  final count = args.isEmpty ? 365 : int.parse(args.first);
  final dir = Directory.systemTemp.createTempSync('befitting_bench');
  final tracks = Directory('${dir.path}/tracks')..createSync();
  final random = Random(1);
  final today = DateTime.utc(2026, 12, 28, 8);
  for (var i = 0; i < count; i++) {
    final id = newId();
    File(
      '${tracks.path}/$id.track',
    ).writeAsStringSync(walk(today.subtract(Duration(days: i)).millisecondsSinceEpoch, random));
  }
  final db = BefittingDb.file(File('${dir.path}/befitting.db'));
  await db.setWeight(90, DateTime.utc(2025));

  Future<void> measure(String name, Future<List<Track>> Function() load) async {
    final w = Stopwatch()..start();
    final found = await load();
    final ready = w.elapsedMilliseconds;
    final sum = totalsOf(found, Period.year, found.first.day);
    print('$name: $ready ms, súčty ${w.elapsedMilliseconds - ready} ms, ${(sum.footM / 1000).round()} km');
  }

  Future<List<Track>> parseAll() async {
    final out = <Track>[];
    for (final f in tracks.listSync().whereType<File>()) {
      out.add(Track.parse(f.uri.pathSegments.last.replaceAll('.track', ''), await f.readAsString()));
    }
    for (final t in out) {
      await db.saveTrack(t);
    }
    return out;
  }

  await measure('prvé uloženie, celé súbory', parseAll);
  await measure('ďalšie spustenie, celé súbory', parseAll);
  final store = File('${dir.path}/tracks.json');
  Future<List<Track>> stored() async {
    final out = await TrackFiles(tracks.path, store).load();
    await db.saveTracks(out);
    return out;
  }

  await measure('prvé spustenie s uloženými výsledkami', stored);
  await measure('ďalšie spustenie s uloženými výsledkami', stored);
  print('súbor s výsledkami: ${store.lengthSync() ~/ 1024} kB');
  await db.close();
  dir.deleteSync(recursive: true);
}
