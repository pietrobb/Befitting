import 'dart:io';

import 'package:befitting_core/befitting_core.dart';
import 'package:flutter/material.dart';

import 'app_data.dart';
import 'design.dart';
import 'settings_ui.dart';
import 'tracking.dart';

bool? _chosen;

/// Prepne celú appku. [dark] `null` = podľa telefónu.
Future<void> useLook(bool? dark) async {
  _chosen = dark;
  followPhone();
  // Aby bola v zvolenom vzhľade už obrazovka, ktorú telefón ukáže pred štartom appky.
  if (!Platform.isIOS) await Tracking.setLook(dark: dark);
}

/// Telefón prešiel na tmavý alebo svetlý vzhľad. Bez vlastnej voľby ide appka s ním.
void followPhone() {
  final dark = _chosen ?? WidgetsBinding.instance.platformDispatcher.platformBrightness == Brightness.dark;
  if (dark == Palette.dark) return;
  Palette.look.value = dark;
  redrawAll();
}

/// Texty ani farby sa neberú z kontextu, preto sa musia prekresliť aj obrazovky pod touto.
void redrawAll() {
  void redraw(Element e) {
    e.markNeedsBuild();
    e.visitChildren(redraw);
  }

  WidgetsBinding.instance.rootElement?.visitChildren(redraw);
}

class LookPage extends StatelessWidget {
  const LookPage(this.app, {super.key});

  final AppData app;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([app, Palette.look]),
    builder: (context, _) => SettingsScaffold(tr('Vzhľad'), [
      const SizedBox(height: 8),
      _option(null, tr('Podľa telefónu')),
      _option(false, tr('Svetlý')),
      _option(true, tr('Tmavý')),
    ]),
  );

  Widget _option(bool? dark, String name) => ListTile(
    contentPadding: EdgeInsets.zero,
    selected: app.darkLook == dark,
    title: Text(name, style: body(17, weight: app.darkLook == dark ? 700 : 500)),
    trailing: app.darkLook == dark ? Icon(Icons.check_rounded, color: Palette.ink) : null,
    onTap: () => app.setLook(dark),
  );
}
