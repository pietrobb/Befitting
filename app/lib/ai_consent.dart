import 'package:befitting_core/befitting_core.dart';
import 'package:flutter/material.dart';

import 'app_data.dart';
import 'design.dart';

/// Pred prvým odoslaním zvolenej AI si vypýta súhlas. `false` = používateľ nesúhlasil, nič sa poslať nesmie.
Future<bool> askAiConsent(BuildContext context, AppData app) async {
  if (app.aiConsent) return true;
  final yes = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(tr('Poslať údaje AI?')),
      content: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          spacing: 12,
          children: [
            Text(tr('Jedlo rozpozná {0}.', [tr(app.provider.label)]), style: body(16, weight: 700)),
            Text(
              tr(
                'Pošle sa text a fotky jedla, jeho čas, názvy vašich potravín a receptov a ich bežné porcie. Ak necháte prečítať obal, aj jeho fotky.',
              ),
              style: body(15),
            ),
            Text(tr('Ak necháte odhadnúť pohyb, pošle sa aj jeho opis.'), style: body(15)),
            Text(tr('Nepošle sa váha, trasy, spánok, nálada, poznámky ani poloha z fotiek.'), style: body(15)),
            Text(
              tr(
                'Bez súhlasu sa AI nepošle nič a jedlo zapíšete ručne alebo kódom. Súhlas odvoláte v menu, v časti AI a kľúč.',
              ),
              style: body(15),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: Text(tr('Teraz nie'))),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          child: Text(tr('Súhlasím'), style: body(15, weight: 700).copyWith(color: Palette.onInk)),
        ),
      ],
    ),
  );
  if (yes != true) return false;
  app.aiConsent = true;
  return true;
}
