import 'dart:convert';
import 'dart:io';

import 'package:befitting_core/befitting_core.dart';

/// Rozpísané jedlo v súboroch appky: počká, aj keď používateľ odíde z obrazovky alebo systém appku zavrie.
class MealDraft {
  MealDraft(Directory files) : _dir = Directory('${files.path}/draft');

  final Directory _dir;
  File get _file => File('${_dir.path}/meal.json');

  /// `null` = nič nie je rozpísané.
  ({DateTime day, String text, List<String> photos})? read() {
    if (!_file.existsSync()) return null;
    try {
      final m = jsonDecode(_file.readAsStringSync()) as Map<String, dynamic>;
      return (
        day: dayFromKey(m['day'] as String),
        text: m['text'] as String,
        photos: [
          for (final name in (m['photos'] as List).cast<String>())
            if (File('${_dir.path}/$name') case final f when f.existsSync()) f.path,
        ],
      );
    } on FormatException {
      return null; // Pád pri zápise.
    }
  }

  /// Fotka z dočasného priečinka, ktorý môže systém kedykoľvek vyprázdniť. Vráti cestu ku kópii.
  Future<String> addPhoto(String source, String id) async {
    await _dir.create();
    return (await File(source).copy('${_dir.path}/$id.jpg')).path;
  }

  void write(DateTime day, String text, List<String> photos) {
    if (text.trim().isEmpty && photos.isEmpty) return clear();
    _dir.createSync();
    _file.writeAsStringSync(
      jsonEncode({
        'day': dayKey(day),
        'text': text,
        'photos': [for (final p in photos) File(p).uri.pathSegments.last],
      }),
    );
  }

  void clear() {
    if (_dir.existsSync()) _dir.deleteSync(recursive: true);
  }
}
