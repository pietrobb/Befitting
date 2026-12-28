import 'dart:io';

import 'package:befitting_core/befitting_core.dart';

import 'ai_probe.dart' show prices;

/// Prečíta AI z obalu údaje na nový výrobok? Priečinok, `spravne.csv` a kľúč sú ako pri `label_probe.dart`.
///
///     dart run tool/product_probe.dart <súbor s kľúčom> <priečinok> [gemini|anthropic|openai|groq] [najviac fotiek]
Future<void> main(List<String> args) async {
  final key = File(args[0]).readAsStringSync().replaceFirst('\uFEFF', '').trim();
  final provider = args.length > 2 ? LlmProvider.values.byName(args[2]) : LlmProvider.gemini;
  final rows = [
    for (final line in File('${args[1]}/spravne.csv').readAsLinesSync())
      if (line.trim().isNotEmpty) line.split(';'),
  ].take(args.length > 3 ? int.parse(args[3]) : 1000);
  final llm = LlmClient();
  var (input, output, right, tried) = (0, 0, 0, 0);
  try {
    for (final row in rows) {
      final want = [for (var i = 1; i + 1 < row.length; i += 2) (double.parse(row[i]), double.parse(row[i + 1]))];
      final photo = File('${args[1]}/${row[0]}').readAsBytesSync();
      var prompt = labelPrompt;
      var said = '';
      var ok = false;
      for (var attempt = 1; attempt <= 2; attempt++) {
        final r = await llm.ask(provider, key, prompt, system: labelRules, jpegs: [photo]);
        input += r.inputTokens;
        output += r.outputTokens;
        try {
          final l = parseLabel(r.text);
          said = '${l.toJson()}${l.energyFits ? '' : '  KALÓRIE NESEDIA'}';
          ok = want.any(
            (w) =>
                (w.$1 - (l.values[LabelValue.kcal] ?? -9)).abs() <= 1 &&
                (w.$2 - (l.values[LabelValue.protein] ?? -9)).abs() <= 0.05,
          );
          break;
        } on FormatException catch (e) {
          said = 'neplatná odpoveď: ${e.message}';
          prompt = '$labelPrompt\nYour previous answer was rejected: ${e.message}. Return the corrected JSON only.';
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
  stdout.writeln('\nSprávne $right z $tried. Vstup $input, výstup $output tokenov');
  if (prices[provider] case (final fresh, _, final out)?) {
    stdout.writeln('Asi ${((input * fresh + output * out) / 1e6).toStringAsFixed(3)} \$');
  }
  exit(exitCode);
}
