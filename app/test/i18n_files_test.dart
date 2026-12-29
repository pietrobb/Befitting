import 'dart:convert';
import 'dart:io';

import 'package:befitting/about_page.dart';
import 'package:befitting_core/befitting_core.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, Object?> _texts(String language) =>
    jsonDecode(File('assets/i18n/$language.json').readAsStringSync()) as Map<String, Object?>;

List<String> _slots(String text) => [for (final m in RegExp(r'\{\w+\}').allMatches(text)) m[0]!]..sort();

void main() {
  final english = _texts('en');
  final files = [
    for (final f in Directory('assets/i18n').listSync()) f.uri.pathSegments.last.replaceFirst('.json', ''),
  ];

  test('každý text z kódu je v prekladoch', () {
    final call = RegExp(r"\btr\(\s*'((?:[^'\\]|\\.)*)'");
    final missing = <String>{};
    for (final dir in ['lib', '../packages/befitting_core/lib']) {
      for (final f in Directory(dir).listSync(recursive: true).whereType<File>()) {
        if (!f.path.endsWith('.dart')) continue;
        for (final m in call.allMatches(f.readAsStringSync())) {
          final key = m[1]!.replaceAll(r'\n', '\n').replaceAll(r"\'", "'");
          if (!key.contains(r'$') && !english.containsKey(key)) missing.add(key);
        }
      }
    }
    expect(missing, isEmpty);
  });

  test('verzia na obrazovke O appke je verzia zostavy', () {
    expect(File('pubspec.yaml').readAsStringSync(), contains('\nversion: $appVersion+'));
  });

  test('každý jazyk z ponuky má svoj súbor', () {
    expect({...files, 'sk'}, languages.keys.toSet());
  });

  test('jednotky a spojky medzi číslami idú cez preklad', () {
    final fixed = RegExp(r"(?:\}|\$\w+) (kcal|kg|g|km|m|cm|min|h|ml|dl|z|na|za|od|do)\b[^(]*'");
    final found = [
      for (final f in Directory('lib').listSync(recursive: true).whereType<File>())
        for (final line in f.readAsLinesSync())
          if (line.contains(r'$') && fixed.hasMatch(line.replaceAll(RegExp(r"\btr\(\s*'(?:[^'\\]|\\.)*'"), '')))
            '${f.path}: ${line.trim()}',
    ];
    expect(found, isEmpty);
  });

  for (final language in files) {
    test('$language: rovnaké texty, premenné a počet tvarov', () {
      expect(languages, contains(language));
      final texts = _texts(language);
      expect(texts.keys.toSet().difference(english.keys.toSet()), isEmpty);
      expect(english.keys.toSet().difference(texts.keys.toSet()), isEmpty);
      final forms = {for (var n = 0; n < 200; n++) pluralForm(language, n)}.length;
      for (final MapEntry(:key, :value) in texts.entries) {
        if (value is List) {
          expect(value, hasLength(forms), reason: key);
          for (final form in value) {
            expect(_slots(form as String), _slots(key.split('|').last), reason: key);
          }
        } else {
          expect((value as String).trim(), isNotEmpty, reason: key);
          expect(_slots(value), _slots(key), reason: key);
        }
      }
    });
  }
}
