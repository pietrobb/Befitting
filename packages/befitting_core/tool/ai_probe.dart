import 'dart:io';

import 'package:befitting_core/befitting_core.dart';
import 'package:befitting_core/database.dart';

/// Skúška AI naživo s tým istým kódom, aký beží v appke. Vypíše položky, tokeny a cenu.
///
///     dart run tool/ai_probe.dart <súbor s kľúčom> [gemini|anthropic|openai|groq] [prestávka v sekundách]
///
/// Kľúč sa nikdy nevypisuje. Po prekročení [limit] tokenov sa skúška zastaví.
const limit = 60000;

const messages = [
  'Na raňajky 50 g ovsených vločiek, 200 ml mlieka a banán',
  'Praženica z troch vajec a dva krajce chleba',
  'Včera na obed 150 g kuracích pŕs, 200 g varenej ryže a uhorkový šalát',
  'Tri deci červeného vína 13 % a hrsť vlašských orechov',
  'Tvaroh 250 g, na obale 98 kcal, bielkoviny 12 g, sacharidy 4 g, tuk 3,5 g na 100 g',
];

/// Doláre za milión tokenov: vstup, vstup z cache, výstup. Platí pre predvolené modely, december 2026.
const prices = {
  LlmProvider.gemini: (1.5, 0.075, 7.5),
  LlmProvider.anthropic: (0.1, 0.01, 0.5),
  LlmProvider.openai: (0.1, 0.01, 0.5),
};

Future<void> main(List<String> args) async {
  final key = File(args[0]).readAsStringSync().replaceFirst('\uFEFF', '').trim();
  final provider = args.length > 1 ? LlmProvider.values.byName(args[1]) : LlmProvider.gemini;
  final pause = Duration(seconds: args.length > 2 ? int.parse(args[2]) : 2);
  final llm = LlmClient();
  var (input, cached, output) = (0, 0, 0);
  stdout.writeln('${provider.label}, stále pokyny: ${mealRules.length} znakov');
  try {
    stdout.writeln('kľúč platí, modelov: ${(await llm.models(provider, key)).length}');
    for (final (i, text) in messages.indexed) {
      if (i > 0) await Future<void>.delayed(pause);
      final clock = Stopwatch()..start();
      final r = await llm.ask(provider, key, mealPrompt(text, now: DateTime.now(), photos: false), system: mealRules);
      input += r.inputTokens;
      cached += r.cachedTokens;
      output += r.outputTokens;
      stdout.writeln(
        '\n$text\n  ${r.model}, ${clock.elapsedMilliseconds} ms, '
        'vstup ${r.inputTokens}, z cache ${r.cachedTokens}, výstup ${r.outputTokens}',
      );
      try {
        final meal = parseMeal(r.text);
        for (final f in meal.items) {
          stdout.writeln(
            '  - ${f.name}: ${f.amount.round()} ${f.unit.name}, ${f.total.kcal.round()} kcal, ${f.source.name}',
          );
        }
        final lost = lostAmounts(text, meal.items.map((f) => f.amount));
        if (lost.isNotEmpty) stdout.writeln('  ZMENENÉ MNOŽSTVO: $lost');
        if (meal.eatenAt != null) stdout.writeln('  čas: ${meal.eatenAt}');
        if (meal.question != null) stdout.writeln('  otázka: ${meal.question}');
      } on FormatException catch (e) {
        stdout.writeln('  NEPLATNÁ ODPOVEĎ: ${e.message}');
      }
      if (input + output > limit) {
        stdout.writeln('\nLimit $limit tokenov prekročený, končím.');
        break;
      }
    }
  } on LlmException catch (e) {
    stdout.writeln('CHYBA ${e.failure.name}: ${e.detail}');
    exitCode = 1;
  }
  stdout.writeln('\nSpolu: vstup $input, z toho z cache $cached, výstup $output tokenov');
  if (prices[provider] case (final fresh, final hit, final out)?) {
    final usd = ((input - cached) * fresh + cached * hit + output * out) / 1e6;
    stdout.writeln('Pri platenom kľúči asi ${usd.toStringAsFixed(4)} \$ (bez príplatku za zápis do cache)');
  }
  exit(exitCode);
}
