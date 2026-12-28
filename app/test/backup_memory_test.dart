import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:befitting/app_data.dart';
import 'package:befitting/backup.dart';
import 'package:befitting/voice.dart';
import 'package:befitting_core/database.dart';
import 'package:drift/drift.dart' show TableOrViewStatements, driftRuntimeOptions;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'data_test.dart' show MemoryKeys;

/// Záloha a obnova rokov používania nesmú držať všetko v pamäti, telefón by appku zastavil.
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  TestWidgetsFlutterBinding.ensureInitialized();
  const mb = 1024 * 1024;
  const photos = 60, photoSize = 4 * mb, points = 100000;

  /// O koľko najviac bola pamäť procesu počas [job] nad [before].
  Future<int> growth(int before, Future<void> Function() job) async {
    var peak = ProcessInfo.currentRss;
    final timer = Timer.periodic(const Duration(milliseconds: 10), (_) => peak = max(peak, ProcessInfo.currentRss));
    await job();
    timer.cancel();
    return peak - before;
  }

  for (final password in [null, 'heslo']) {
    test('240 MB fotiek ${password == null ? 'bez hesla' : 's heslom'}', () async {
      final root = Directory.systemTemp.createTempSync('befitting');
      final pack = File('assets/voices/komornik.json').readAsStringSync();
      AppData open(String name) {
        final dir = Directory('${root.path}/$name');
        Directory('${dir.path}/tracks').createSync(recursive: true);
        Directory('${dir.path}/photos').createSync();
        return AppData(dir, BefittingDb.file(File('${dir.path}/x.db')), Voice(pack), keys: MemoryKeys());
      }

      final (app, fresh) = (open('stary'), open('novy'));
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('befitting/tracking'),
        (call) async => {'state': 'IDLE', 'tracksDir': '${fresh.dir.path}/tracks'},
      );
      final random = Random(1);
      final photo = Uint8List.fromList([for (var i = 0; i < photoSize; i++) random.nextInt(256)]);
      final meal = await app.db.addMeal(DateTime(2026, 5), text: 'obed');
      for (var i = 0; i < photos; i++) {
        File('${app.dir.path}/photos/p$i.jpg').writeAsBytesSync(photo);
        await app.db
            .into(app.db.photos)
            .insert(PhotosCompanion.insert(meal: meal, path: 'photos/p$i.jpg', kind: PhotoKind.plate));
      }
      await app.db
          .into(app.db.activities)
          .insert(
            ActivitiesCompanion.insert(
              id: const Value('a'),
              at: 0,
              endAt: points,
              utcOffsetMin: 0,
              day: '2026-05-01',
              kind: ActivityKind.walk,
            ),
          );
      await app.db.batch(
        (b) => b.insertAll(app.db.trackPoints, [
          for (var i = 0; i < points; i++)
            TrackPointsCompanion.insert(activity: 'a', at: i, lat: 10 + i / 1e6, lon: 20, accuracyM: 5),
        ]),
      );

      final file = File('${root.path}/zaloha.zip');
      final before = ProcessInfo.currentRss;
      final clock = Stopwatch()..start();
      final writing = await growth(before, () => app.writeBackup(file, password: password));
      final wrote = clock.elapsedMilliseconds;
      final reading = await growth(before, () async => fresh.restore(await readBackup(file.path, password: password)));
      printOnFailure(
        'záloha +${writing ~/ mb} MB za $wrote ms, obnova +${reading ~/ mb} MB za ${clock.elapsedMilliseconds - wrote} ms',
      );
      if (Platform.environment['BEFITTING_SHOTS'] != null) {
        // ignore: avoid_print
        print(
          'záloha +${writing ~/ mb} MB za $wrote ms, obnova +${reading ~/ mb} MB za ${clock.elapsedMilliseconds - wrote} ms',
        );
      }

      expect(file.lengthSync(), greaterThan(photos * photoSize));
      expect(await fresh.db.trackPoints.count().getSingle(), points);
      expect(File('${fresh.dir.path}/photos/p${photos - 1}.jpg').readAsBytesSync(), photo);
      expect(writing, lessThan(photos * photoSize ~/ 2));
      expect(reading, lessThan(photos * photoSize ~/ 2));
      await app.db.close();
      await fresh.db.close();
      root.deleteSync(recursive: true);
    }, timeout: const Timeout(Duration(minutes: 5)));
  }
}
