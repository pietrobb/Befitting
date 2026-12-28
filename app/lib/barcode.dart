import 'dart:io';

import 'package:befitting_core/befitting_core.dart';
import 'package:befitting_core/database.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app_data.dart';
import 'food_picker.dart';
import 'product_page.dart';
import 'scan_page.dart';
import 'tracking.dart';

/// ML Kit číta kódy lepšie, ale je to uzavretý kód. Zostava foss má preto čítačku ZXing.
/// Na iPhone číta kódy mobile_scanner systémovým Apple Vision.
final _inApp = appFlavor == 'play' || Platform.isIOS;

/// Naskenuje obal a vráti zjedenú potravinu, `null` = používateľ si to rozmyslel.
Future<FoodDraft?> scanFood(BuildContext context, AppData app) async {
  final raw = await _scan(context);
  if (raw == null || !context.mounted) return null;
  return foodByCode(context, app, raw);
}

Future<String?> _scan(BuildContext context) async {
  try {
    return _inApp
        ? await Navigator.push<String>(
            context,
            MaterialPageRoute(builder: (_) => const ScanPage()),
          )
        : await Tracking.scan();
  } on PlatformException {
    if (context.mounted)
      _tell(
        context,
        tr('Čítačka sa nedá otvoriť. Číslo kódu sa dá napísať do hľadania.'),
      );
    return null;
  }
}

void _tell(BuildContext context, String text) =>
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

/// `null` = kód sa vyhľadať nedá a používateľ už vie prečo.
String? _usable(BuildContext context, String raw) {
  final code = productCode(raw);
  if (code != null && !isStoreCode(code)) return code;
  _tell(
    context,
    code == null
        ? tr('Toto nie je čiarový kód potraviny.')
        : tr(
            'Toto je vlastný kód predajne na vážený tovar. Potravinu nájdete podľa názvu.',
          ),
  );
  return null;
}

/// Čo o výrobku vie Open Food Facts a čo k tomu povedať, ak to nestačí.
Future<(Product?, String)> _lookUp(
  BuildContext context,
  AppData app,
  String code,
) async {
  Product? product;
  var message = tr(
    'Tento výrobok v databáze nie je. Opíšte hodnoty z obalu, nabudúce ich appka spozná.',
  );
  showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => const PopScope(
      canPop: false,
      child: Center(child: CircularProgressIndicator()),
    ),
  );
  try {
    product = await app.facts.product(code);
    if (product?.title != null)
      message = tr(
        'V databáze sú k výrobku len neúplné hodnoty. Doplňte ich z obalu.',
      );
  } on LookupException catch (e) {
    message = tr('{0} Skúste to neskôr alebo opíšte hodnoty z obalu.', [
      e.failure == LookupFailure.offline
          ? tr('Bez internetu sa výrobok nedá vyhľadať.')
          : tr('Databáza výrobkov teraz neodpovedá.'),
    ]);
  }
  if (context.mounted) Navigator.pop(context);
  return (product, message);
}

/// Úplný výrobok z databázy uloží do telefónu, pri neúplnom vráti `null`.
Future<Food?> _keep(AppData app, Product? product) async => switch (product) {
  Product(:final title?, :final per100?) => await app.db.saveFood(
    name: title,
    per100: per100,
    source: ValueSource.database,
    unit: product.drink ? FoodUnit.ml : FoodUnit.g,
    barcode: product.code,
    brand: product.brand,
    pack: product.pack,
  ),
  _ => null,
};

/// Najprv výrobky uložené v telefóne, potom Open Food Facts, nakoniec obal odfotený alebo opísaný.
Future<FoodDraft?> foodByCode(
  BuildContext context,
  AppData app,
  String raw,
) async {
  final code = _usable(context, raw);
  if (code == null) return null;
  var food = await app.db.foodByBarcode(code);
  if (!context.mounted) return null;

  if (food == null) {
    final (product, message) = await _lookUp(context, app, code);
    food = await _keep(app, product);
    if (!context.mounted) return null;
    food ??= await Navigator.push(
      context,
      MaterialPageRoute<Food>(
        builder: (_) =>
            ProductPage(app, code, message: message, known: product),
      ),
    );
    if (food == null) return null;
  }
  if (!context.mounted) return null;
  return askAmount(context, choiceOf(food));
}

/// Pridá výrobok bez zapisovania jedla. [food] je potravina z telefónu, ktorá má ísť do verejnej databázy.
Future<void> addProduct(BuildContext context, AppData app, {Food? food}) async {
  var code = food?.barcode;
  if (code == null) {
    final raw = await _scan(context);
    if (raw == null || !context.mounted) return;
    code = _usable(context, raw);
    if (code == null) return;
  }
  final mine = await app.db.foodByBarcode(code) ?? food;
  if (!context.mounted) return;
  final (product, message) = await _lookUp(context, app, code);
  if (product?.title != null && product?.per100 != null ||
      mine?.source == ValueSource.database) {
    if (mine == null) await _keep(app, product);
    if (!context.mounted) return;
    _tell(
      context,
      mine == null
          ? tr(
              'Výrobok už vo verejnej databáze je. Pribudol medzi vaše potraviny.',
            )
          : tr('Výrobok už vo verejnej databáze je.'),
    );
    return;
  }
  if (!context.mounted) return;
  await Navigator.push(
    context,
    MaterialPageRoute<Food>(
      builder: (_) => ProductPage(
        app,
        code!,
        message: mine == null
            ? message
            : tr(
                'Hodnoty sú z vášho telefónu. Porovnajte názov aj čísla s obalom a prázdne polia doplňte.',
              ),
        known: product,
        food: mine,
      ),
    ),
  );
}
