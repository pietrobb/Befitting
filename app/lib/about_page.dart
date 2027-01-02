import 'package:befitting_core/befitting_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import 'design.dart';
import 'settings_ui.dart';

/// Rovnaká ako v pubspec.yaml, stráži to test.
const appVersion = '0.2.14';

const _source = 'https://github.com/pietrobb/Befitting';
const _fonts = {
  'Bricolage Grotesque': 'BricolageGrotesque',
  'Figtree': 'Figtree',
  'Playfair Display': 'PlayfairDisplay',
};

bool _fontsAdded = false;

/// Licencie písiem Flutter sám nepozná, balíky áno.
void _addFonts() {
  if (_fontsAdded) return;
  _fontsAdded = true;
  LicenseRegistry.addLicense(() async* {
    for (final MapEntry(key: name, value: file) in _fonts.entries) {
      yield LicenseEntryWithLineBreaks([name], await rootBundle.loadString('assets/fonts/OFL-$file.txt'));
    }
  });
}

/// Verzia, autor a jeho hudba, zdrojový kód, licencie a zdroje dát.
class AboutPage extends StatelessWidget {
  const AboutPage({super.key});

  static void _go(String url) => launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);

  @override
  Widget build(BuildContext context) => SettingsScaffold(tr('O appke'), [
    const SizedBox(height: 12),
    Text('Befitting', style: display(32, weight: 800)),
    Text(tr('Verzia {0}', [appVersion]), style: body(15)),
    const SizedBox(height: 8),
    Text('© 2026 Peter Bezemek', style: body(15)),
    SettingsTitle(tr('Hudba na prechádzku')),
    SettingsAction(
      Icons.music_note_rounded,
      'roguebard.net',
      tr('Autor appky píše aj piesne, ako Rogue Bard. Vypočujte si ich.'),
      () => _go('https://roguebard.net'),
    ),
    SettingsTitle(tr('Súkromie a licencie')),
    SettingsAction(
      Icons.lock_outline_rounded,
      tr('Zásady súkromia'),
      tr('Denník zostáva vo vašom telefóne.'),
      () => _go('$_source/blob/main/docs/privacy.md'),
    ),
    SettingsAction(
      Icons.code_rounded,
      tr('Zdrojový kód'),
      tr('Slobodný softvér pod licenciou {0}.', ['GNU GPL 3.0']),
      () => _go(_source),
    ),
    SettingsAction(Icons.description_outlined, tr('Licencie použitých knižníc'), null, () {
      _addFonts();
      showLicensePage(context: context, applicationName: 'Befitting', applicationVersion: appVersion);
    }),
    SettingsTitle(tr('Zdroje dát')),
    SettingsAction(
      Icons.qr_code_scanner_rounded,
      'Open Food Facts',
      'Open Database License',
      () => _go('https://world.openfoodfacts.org'),
    ),
    SettingsAction(
      Icons.map_outlined,
      'OpenStreetMap',
      '© OpenStreetMap contributors, OpenMapTiles, OpenFreeMap',
      () => _go('https://www.openstreetmap.org/copyright'),
    ),
    SettingsNote('USDA FoodData Central · Mapzen Terrain Tiles'),
  ]);
}
