import 'dart:io';

/// Text a fotky zdieľané z inej appky, uložila ich `ShareActivity`.
class Shared {
  const Shared(this.dir, {required this.text, required this.photos});

  final Directory dir;
  final String text;
  final List<String> photos;

  void delete() {
    if (dir.existsSync()) dir.deleteSync(recursive: true);
  }
}

/// Čo prišlo a ešte sa nespracovalo, od najstaršieho.
List<Shared> readInbox(Directory files) {
  final inbox = Directory('${files.path}/inbox');
  if (!inbox.existsSync()) return const [];
  final dirs = inbox.listSync().whereType<Directory>().where((d) => !d.path.endsWith('.part')).toList()
    ..sort((a, b) => a.path.compareTo(b.path));
  return [
    for (final d in dirs)
      Shared(
        d,
        text: switch (File('${d.path}/text.txt')) {
          final f when f.existsSync() => f.readAsStringSync(),
          _ => '',
        },
        photos: [
          for (final f in d.listSync().whereType<File>())
            if (f.path.endsWith('.img')) f.path,
        ]..sort(),
      ),
  ];
}
