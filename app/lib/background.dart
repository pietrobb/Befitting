import 'package:befitting_core/befitting_core.dart';

import 'app_data.dart';
import 'backup.dart';
import 'tracking.dart';

/// Spraví, čo si telefón vypýtal. Vráti, či to má skúsiť znova; ďalšiu zálohu si telefón naplánuje podľa času
/// z [AppData.tellPhone].
Future<bool> work(AppData app, String job) async {
  if (job == 'backup') {
    await app.backUpWeekly(DateTime.now());
    return false;
  }
  await app.processWaiting();
  return await app.mealsForAi() > 0;
}

/// Appka bez obrazovky: telefón ju spustí, keď sú čakajúce jedlá alebo záloha na rade a appka otvorená nie je.
void serveHidden({KeyStore keys = const KeyStore(), LlmClient? llm}) {
  Future<AppData?> open() async {
    try {
      return await AppData.open(await Tracking.status(), keys: keys, llm: llm);
    } on Object {
      return null; // Chybu databázy ukáže appka po otvorení.
    }
  }

  final opening = open();
  Future<void> last = Future.value();
  Future<bool> run(String job) async {
    final app = await opening;
    if (app == null) return false;
    try {
      return await work(app, job);
    } finally {
      await app.tellPhone();
    }
  }

  Tracking.onWork(
    (job) {
      final now = run(job);
      last = now.then((_) {}, onError: (_) {});
      return now;
    },
    stop: () async {
      final app = await opening;
      app?.stopWork();
      await last;
      await app?.db.close();
    },
  );
}
