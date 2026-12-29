import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:befitting_core/befitting_core.dart';

import 'background.dart';
import 'design.dart';
import 'home_page.dart';
import 'language.dart';
import 'look.dart';

void main() => runApp(const BefittingApp());

/// Spúšťa ju telefón bez obrazovky, viď Background.kt.
@pragma('vm:entry-point')
void background() {
  WidgetsFlutterBinding.ensureInitialized();
  serveHidden();
}

class BefittingApp extends StatefulWidget {
  const BefittingApp({super.key});

  @override
  State<BefittingApp> createState() => _BefittingAppState();
}

class _BefittingAppState extends State<BefittingApp> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    followPhone();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangePlatformBrightness() => followPhone();

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([appLocale, Palette.look]),
    builder: (context, _) => MaterialApp(
      title: 'Befitting',
      theme: befittingTheme(),
      locale: appLocale.value,
      supportedLocales: [for (final l in languages.keys) Locale(l)],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: const HomePage(),
    ),
  );
}
