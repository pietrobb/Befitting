import 'dart:io';

import 'package:befitting_core/befitting_core.dart';
import 'package:befitting_core/database.dart';

import 'ai_probe.dart' show prices;

/// Fotky jedného jedla spolu so správou cez ten istý kód ako v appke.
///
///     dart run tool/photo_probe.dart <súbor s kľúčom> <priečinok s .jpg> "<správa>" [poskytovateľ] [koľkokrát]
///
/// Kľúč sa nikdy nevypisuje.
Future<void> main(List<String> args) async {
  final key = File(args[0]).readAsStringSync().replaceFirst('\uFEFF', '').trim();
  final text = args[2];
  final provider = args.length > 3 ? LlmProvider.values.byName(args[3]) : LlmProvider.gemini;
  final files = [
    for (final f in Directory(args[1]).listSync().whereType<File>())
      if (f.path.endsWith('.jpg')) f,
  ]..sort((a, b) => a.path.compareTo(b.path));
  final jpegs = [for (final f in files.take(provider.maxImages)) f.readAsBytesSync()];
  final llm = LlmClient();
  var (input, cached, output) = (0, 0, 0);
  try {
    for (var run = 0; run < (args.length > 4 ? int.parse(args[4]) : 1); run++) {
      if (run > 0) await Future<void>.delayed(const Duration(seconds: 2));
      final r = await llm.ask(
        provider,
        key,
        mealPrompt(text, now: DateTime.now(), photos: true),
        system: mealRules,
        jpegs: jpegs,
      );
      input += r.inputTokens;
      cached += r.cachedTokens;
      output += r.outputTokens;
      try {
        final meal = parseMeal(r.text, text: text, photos: true);
        stdout.writeln('\n${jpegs.length} fotiek, „$text“');
        for (final f in meal.items) {
          final range = f.min == null ? 'presne' : 'odhad ${f.min!.round()}–${f.max!.round()}';
          stdout.writeln(
            '  ${f.name}: ${f.amount.round()} ${f.unit.name} ($range), ${f.total.kcal.round()} kcal, ${f.source.name}',
          );
        }
        final total = meal.items.fold(const Nutrients(), (s, f) => s + f.total);
        stdout.writeln('  = ${total.kcal.round()} kcal${meal.question == null ? '' : ', otázka: ${meal.question}'}');
      } on FormatException catch (e) {
        stdout.writeln('  neplatná odpoveď: ${e.message}');
      }
    }
  } on LlmException catch (e) {
    stdout.writeln('CHYBA ${e.failure.name}: ${e.detail}');
    exitCode = 1;
  }
  stdout.writeln('\nVstup $input, výstup $output tokenov');
  if (prices[provider] case (final fresh, final hit, final out)?) {
    stdout.writeln('Asi ${(((input - cached) * fresh + cached * hit + output * out) / 1e6).toStringAsFixed(3)} \$');
  }
  exit(exitCode);
}
