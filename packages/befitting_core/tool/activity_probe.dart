import 'dart:io';

import 'package:befitting_core/befitting_core.dart';

/// Skúška odhadu pohybu naživo. Kalórie sú pre 80 kg.
///
///     dart run tool/activity_probe.dart <súbor s kľúčom> [gemini|anthropic|openai|groq]
Future<void> main(List<String> args) async {
  final provider = args.length > 1 ? LlmProvider.values.byName(args[1]) : LlmProvider.gemini;
  final key = File(args[0]).readAsStringSync().replaceFirst('\uFEFF', '').trim();
  final llm = LlmClient();
  for (final text in const [
    'Pol hodiny som odhadzoval sneh v dobrom tempe',
    'Spravil som 50 klikov',
    '10 klikov',
    'hodinu som rúbal drevo, ale pomaly s prestávkami',
    '20 minút jogy a potom 3 krát 15 drepov',
    'Bol som v kine',
  ]) {
    try {
      final r = await llm.ask(provider, key, activityPrompt(text), system: activityRules);
      final e = parseActivity(r.text);
      stdout.writeln(
        e == null
            ? '$text -> žiadny pohyb'
            : '$text -> ${e.name}, ${e.minutes} min, MET ${e.met.toStringAsFixed(1)}, '
                  '${(80 * (e.met - 1) * e.minutes / 60).round()} kcal',
      );
    } on FormatException catch (e) {
      stdout.writeln('$text -> NEPLATNÁ ODPOVEĎ: ${e.message}');
    } on LlmException catch (e) {
      stdout.writeln('$text -> CHYBA ${e.failure.name}');
    }
    await Future<void>.delayed(const Duration(seconds: 2));
  }
  exit(0);
}
