import 'dart:io';

import 'package:befitting_core/befitting_core.dart';
import 'package:befitting_core/database.dart';

import 'ai_probe.dart' show prices;

/// T8: prečíta AI z fotky obalu kcal aj bielkoviny na 100 g? Beží na nej ten istý kód ako v appke.
///
///     dart run tool/label_probe.dart <súbor s kľúčom> <priečinok> [gemini|anthropic|openai|groq] [najviac fotiek]
///
/// V priečinku sú fotky .jpg do 1600 bodov (tak ich zmenšuje appka) a `spravne.csv` s riadkami
/// `súbor;kcal;bielkoviny`, opísanými z obalu očami. Ak má obal viac stĺpcov na 100 g (suché a uvarené),
/// pridajú sa ďalšie dvojice. Kľúč sa nikdy nevypisuje. Po prekročení [limit] tokenov sa skúška zastaví.
const limit = 150000;

const message = 'Zjedol som z tohto 100 g';

Future<void> main(List<String> args) async {
  final key = File(args[0]).readAsStringSync().replaceFirst('\uFEFF', '').trim();
  final provider = args.length > 2 ? LlmProvider.values.byName(args[2]) : LlmProvider.gemini;
  final rows = [
    for (final line in File('${args[1]}/spravne.csv').readAsLinesSync())
      if (line.trim().isNotEmpty) line.split(';'),
  ].take(args.length > 3 ? int.parse(args[3]) : 1000);
  final llm = LlmClient();
  var (input, cached, output, right, tried) = (0, 0, 0, 0, 0);
  try {
    for (final row in rows) {
      if (input + output > limit) {
        stdout.writeln('Limit $limit tokenov prekročený, končím.');
        break;
      }
      final want = [for (var i = 1; i + 1 < row.length; i += 2) (double.parse(row[i]), double.parse(row[i + 1]))];
      final photo = File('${args[1]}/${row[0]}').readAsBytesSync();
      var prompt = mealPrompt(message, now: DateTime.now(), photos: true);
      var said = '';
      var ok = false;
      // Ako v appke: neplatná odpoveď sa vráti modelu raz.
      for (var attempt = 1; attempt <= 2; attempt++) {
        final r = await llm.ask(provider, key, prompt, system: mealRules, jpegs: [photo]);
        input += r.inputTokens;
        cached += r.cachedTokens;
        output += r.outputTokens;
        try {
          final items = parseMeal(r.text, text: message, photos: true).items;
          said = [
            for (final f in items)
              '${f.name} ${f.amount.round()} ${f.unit.name}: ${f.per100.kcal} kcal, ${f.per100.protein} g (${f.source.name})',
          ].join(' + ');
          ok =
              items.length == 1 &&
              items.single.source == ValueSource.packaging &&
              items.single.amount == 100 &&
              want.any(
                (w) =>
                    (w.$1 - items.single.per100.kcal).abs() <= 1 && (w.$2 - items.single.per100.protein).abs() <= 0.05,
              );
          break;
        } on FormatException catch (e) {
          said = 'neplatná odpoveď: ${e.message}';
          prompt = '$prompt\nYour previous answer was rejected: ${e.message}. Return the corrected JSON only.';
        }
      }
      tried++;
      if (ok) right++;
      stdout.writeln('${ok ? 'OK   ' : 'ZLE  '}${row[0]}  $said${ok ? '' : '  MALO BYŤ $want'}');
      await Future<void>.delayed(const Duration(seconds: 2));
    }
  } on LlmException catch (e) {
    stdout.writeln('CHYBA ${e.failure.name}: ${e.detail}');
    exitCode = 1;
  }
  stdout.writeln('\nSprávne $right z $tried. Vstup $input, z toho z cache $cached, výstup $output tokenov');
  if (prices[provider] case (final fresh, final hit, final out)?) {
    stdout.writeln('Asi ${(((input - cached) * fresh + cached * hit + output * out) / 1e6).toStringAsFixed(3)} \$');
  }
  exit(exitCode);
}
