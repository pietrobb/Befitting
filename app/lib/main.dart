import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:befitting_core/befitting_core.dart';

import 'background.dart';
import 'design.dart';
import 'home_page.dart';
import 'language.dart';

void main() => runApp(const BefittingApp());

/// Spúšťa ju telefón bez obrazovky, viď Background.kt.
@pragma('vm:entry-point')
void background() {
  WidgetsFlutterBinding.ensureInitialized();
  serveHidden();
}

class BefittingApp extends StatelessWidget {
  const BefittingApp({super.key});

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: appLocale,
    builder: (context, locale, _) => MaterialApp(
      title: 'Befitting',
      theme: befittingTheme(),
      locale: locale,
      supportedLocales: [for (final l in languages.keys) Locale(l)],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: const HomePage(),
    ),
  );
}
