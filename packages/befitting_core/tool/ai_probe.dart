import 'dart:io';

import 'package:befitting_core/befitting_core.dart';
import 'package:befitting_core/database.dart';

/// Skúška AI naživo s tým istým kódom, aký beží v appke. Vypíše položky, tokeny a cenu.
///
///     dart run tool/ai_probe.dart <súbor s kľúčom> [gemini|anthropic|openai|groq] [prestávka v sekundách]
///     dart run tool/ai_probe.dart <adresa servera> local [prestávka v sekundách] [model]
///
/// Kľúč sa nikdy nevypisuje. Po prekročení [limit] tokenov sa skúška zastaví.
const limit = 60000;

const messages = [
  'Na raňajky 50 g ovsených vločiek, 200 ml mlieka a banán',
  'Praženica z troch vajec a dva krajce chleba',
  '150 g varenej ryže a 2 vajcia',
  'Včera na obed 150 g kuracích pŕs, 200 g varenej ryže a uhorkový šalát',
  'Tri deci červeného vína 13 % a hrsť vlašských orechov',
  'Držková polievka 400 g a dva rožky so šunkou',
  // T1 zo špecifikácie: 735 kcal ± 10 %, bielkoviny 32 g ± 4 g, 9 položiek.
  'Na raňajky vločky 50 g, ľan 5 g, chia 5 g, slnečnica 20 g, 2 vajcia (110 g), 6 cherry paradajok (90 g), cesnak, '
      'olivový olej 10 g, polievka 282 g so 42 kcal na 100 g',
  'Tvaroh 250 g, na obale 98 kcal, bielkoviny 12 g, sacharidy 4 g, tuk 3,5 g na 100 g',
];

/// Doláre za milión tokenov: vstup, vstup z cache, výstup. Platí pre predvolené modely, december 2026.
const prices = {
  LlmProvider.gemini: (1.5, 0.075, 7.5),
  LlmProvider.anthropic: (0.1, 0.01, 0.5),
  LlmProvider.openai: (0.1, 0.01, 0.5),
};

Future<void> main(List<String> args) async {
  final provider = args.length > 1 ? LlmProvider.values.byName(args[1]) : LlmProvider.gemini;
  final local = provider == LlmProvider.local;
  final key = local ? '' : File(args[0]).readAsStringSync().replaceFirst('\uFEFF', '').trim();
  final pause = Duration(seconds: args.length > 2 ? int.parse(args[2]) : 2);
  final llm = LlmClient()..server = local ? serverUrl(args[0])! : '';
  var (input, cached, output) = (0, 0, 0);
  stdout.writeln('${provider.label}, stále pokyny: ${mealRules.length} znakov');
  try {
    final models = await llm.models(provider, key);
    stdout.writeln('kľúč platí, modelov: ${models.length}');
    final model = args.length > 3 ? args[3] : (local ? models.first : null);
    for (final (i, text) in messages.indexed) {
      if (i > 0) await Future<void>.delayed(pause);
      var prompt = mealPrompt(text, now: DateTime.now(), photos: false);
      stdout.writeln('\n$text');
      // Ako v appke: neplatná odpoveď sa vráti modelu raz.
      for (var attempt = 1; attempt <= 2; attempt++) {
        final clock = Stopwatch()..start();
        final r = await llm.ask(provider, key, prompt, system: mealRules, model: model);
        input += r.inputTokens;
        cached += r.cachedTokens;
        output += r.outputTokens;
        stdout.writeln(
          '  ${r.model}, ${clock.elapsedMilliseconds} ms, '
          'vstup ${r.inputTokens}, z cache ${r.cachedTokens}, výstup ${r.outputTokens}',
        );
        try {
          final meal = parseMeal(r.text, text: text);
          for (final f in meal.items) {
            stdout.writeln(
              '  - ${f.name}: ${f.amount.round()} ${f.unit.name}, ${f.total.kcal.round()} kcal, '
              'soľ ${f.total.salt?.toStringAsFixed(2) ?? '?'} g, ${f.source.name}',
            );
          }
          final total = meal.items.fold(const Nutrients(), (s, f) => s + f.total);
          stdout.writeln(
            '  = ${meal.items.length} položiek, ${total.kcal.round()} kcal, bielkoviny ${total.protein.toStringAsFixed(1)} g',
          );
          final lost = lostAmounts(text, meal.items.map((f) => f.amount));
          if (lost.isNotEmpty) stdout.writeln('  ZMENENÉ MNOŽSTVO: $lost');
          if (meal.eatenAt != null) stdout.writeln('  čas: ${meal.eatenAt}');
          if (meal.question != null) stdout.writeln('  otázka: ${meal.question}');
          break;
        } on FormatException catch (e) {
          stdout.writeln('  NEPLATNÁ ODPOVEĎ: ${e.message}');
          prompt = '$prompt\nYour previous answer was rejected: ${e.message}. Return the corrected JSON only.';
        }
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
