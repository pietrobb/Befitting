import 'dart:convert';

import 'package:befitting_core/befitting_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app_data.dart';
import 'design.dart';
import 'look.dart';
import 'settings_ui.dart';
import 'tracking.dart';

/// Jazyk, v ktorom je appka práve teraz.
final appLocale = ValueNotifier(const Locale('sk'));

/// Prvý jazyk telefónu, ktorý appka pozná, inak angličtina.
String phoneLanguage(List<Locale> phone) => phone
    .map((l) => l.languageCode == 'no' || l.languageCode == 'nn' ? 'nb' : l.languageCode)
    .firstWhere(languages.containsKey, orElse: () => 'en');

Future<Map<String, Object?>> _read(String asset) async =>
    jsonDecode(await rootBundle.loadString(asset)) as Map<String, Object?>;

/// Texty appky aj s hláškami komentátorov. Anglické hlášky sú priamo pri slovenských v `assets/voices`.
Future<Map<String, Object?>> _texts(String language) async => switch (language) {
  'sk' => const {},
  'en' => await _read('assets/i18n/en.json'),
  _ => {...await _read('assets/i18n/$language.json'), ...await _read('assets/voice_lines/$language.json')},
};

/// Prepne celú appku. [choice] `null` alebo neznámy = podľa telefónu.
Future<void> useLanguage(String? choice) async {
  final language = languages.containsKey(choice)
      ? choice!
      : phoneLanguage(WidgetsBinding.instance.platformDispatcher.locales);
  if (language != I18n.language) {
    I18n.use(language, await _texts(language), english: await _texts('en'));
    appLocale.value = Locale(language);
    redrawAll();
  }
  await Tracking.setLanguage(language);
}

class LanguagePage extends StatelessWidget {
  const LanguagePage(this.app, {super.key});

  final AppData app;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([app, appLocale]),
    builder: (context, _) => SettingsScaffold(tr('Jazyk'), [
      const SizedBox(height: 8),
      _option(null, tr('Podľa telefónu')),
      for (final MapEntry(:key, :value) in languages.entries) _option(key, value.own),
      SettingsNote(tr('Jedlá, ktoré už máte zapísané, zostanú v pôvodnom jazyku.')),
    ]),
  );

  Widget _option(String? code, String name) => ListTile(
    contentPadding: EdgeInsets.zero,
    selected: app.language == code,
    title: Text(name, style: body(17, weight: app.language == code ? 700 : 500)),
    trailing: app.language == code ? Icon(Icons.check_rounded, color: Palette.ink) : null,
    onTap: () => app.setLanguage(code),
  );
}
