import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:befitting_core/befitting_core.dart';

import 'app_data.dart';

/// Výrobky, ktoré čakajú na odoslanie do Open Food Facts. Odoslaná fotka sa hneď zmaže, preto sa po výpadku
/// pokračuje tam, kde sa skončilo.
class Outbox {
  Outbox(Directory files) : _dir = Directory('${files.path}/outbox');

  final Directory _dir;

  Iterable<Directory> get _all =>
      _dir.existsSync() ? _dir.listSync().whereType<Directory>().where((d) => !d.path.endsWith('.part')) : const [];

  int get length => _all.length;

  void add(String code, ProductLabel label, Map<LabelPhoto, Uint8List> photos) {
    final part = Directory('${_dir.path}/$code.part');
    if (part.existsSync()) part.deleteSync(recursive: true);
    part.createSync(recursive: true);
    for (final MapEntry(:key, :value) in photos.entries) {
      File('${part.path}/${key.name}.jpg').writeAsBytesSync(value);
    }
    File('${part.path}/label.json').writeAsStringSync(jsonEncode(label), flush: true);
    final done = Directory('${_dir.path}/$code');
    if (done.existsSync()) done.deleteSync(recursive: true);
    part.renameSync(done.path);
  }

  void clear() {
    if (_dir.existsSync()) _dir.deleteSync(recursive: true);
  }

  /// Pošle, čo čaká. Vráti prvú chybu, `null` = všetko je v databáze.
  Future<LookupException?> send(FoodFacts facts, FactsAccount account, String install) async {
    LookupException? problem;
    for (final d in _all.toList()) {
      final code = d.uri.pathSegments.lastWhere((s) => s.isNotEmpty);
      try {
        final label = ProductLabel.fromJson(
          jsonDecode(File('${d.path}/label.json').readAsStringSync()) as Map<String, dynamic>,
        );
        // Medzitým mohol výrobok doplniť niekto iný.
        final known = await facts.product(code);
        await facts.saveProduct(account, code, label, known: known, install: install);
        for (final kind in LabelPhoto.values) {
          final f = File('${d.path}/${kind.name}.jpg');
          if (!f.existsSync()) continue;
          final has = kind == LabelPhoto.front ? known?.hasFront : known?.hasTable;
          if (has != true) {
            await facts.savePhoto(account, code, kind, label.language ?? I18n.language, await f.readAsBytes());
          }
          f.deleteSync();
        }
        d.deleteSync(recursive: true);
      } on LookupException catch (e) {
        problem ??= e;
        // Odmietnutý výrobok by neprešiel ani nabudúce, v telefóne zostáva.
        if (e.failure != LookupFailure.rejected) return problem;
        d.deleteSync(recursive: true);
      }
    }
    return problem;
  }
}

extension ProductSharing on AppData {
  Outbox get outbox => Outbox(dir);

  /// `null` = nič nečaká alebo sa všetko odoslalo.
  Future<LookupException?> sendProducts() => sending ??= _send().whenComplete(() {
    sending = null;
    changed();
  });

  Future<LookupException?> _send() async {
    if (outbox.length == 0) return null;
    final account = factsAccount;
    if (account == null) return const LookupException(LookupFailure.unauthorized);
    return outbox.send(facts, account, installId);
  }
}
