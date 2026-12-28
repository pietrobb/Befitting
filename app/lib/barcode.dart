import 'package:befitting_core/befitting_core.dart';
import 'package:befitting_core/database.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app_data.dart';
import 'food_picker.dart';
import 'food_values.dart';
import 'scan_page.dart';
import 'tracking.dart';

/// ML Kit číta kódy lepšie, ale je to uzavretý kód. Zostava foss má preto čítačku ZXing.
const _mlKit = appFlavor == 'play';

/// Naskenuje obal a vráti zjedenú potravinu, `null` = používateľ si to rozmyslel.
Future<FoodDraft?> scanFood(BuildContext context, AppData app) async {
  final String? code;
  try {
    code = _mlKit
        ? await Navigator.push<String>(context, MaterialPageRoute(builder: (_) => const ScanPage()))
        : await Tracking.scan();
  } on PlatformException {
    if (context.mounted) _tell(context, tr('Čítačka sa nedá otvoriť. Číslo kódu sa dá napísať do hľadania.'));
    return null;
  }
  if (code == null || !context.mounted) return null;
  return foodByCode(context, app, code);
}

void _tell(BuildContext context, String text) =>
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

/// Najprv výrobky uložené v telefóne, potom Open Food Facts, nakoniec hodnoty opísané z obalu.
Future<FoodDraft?> foodByCode(BuildContext context, AppData app, String raw) async {
  final code = productCode(raw);
  if (code == null) {
    _tell(context, tr('Toto nie je čiarový kód potraviny.'));
    return null;
  }
  if (isStoreCode(code)) {
    _tell(context, tr('Toto je vlastný kód predajne na vážený tovar. Potravinu nájdete podľa názvu.'));
    return null;
  }
  var food = await app.db.foodByBarcode(code);
  if (!context.mounted) return null;

  if (food == null) {
    Product? product;
    var message = tr('Tento výrobok v databáze nie je. Opíšte hodnoty z obalu, nabudúce ich appka spozná.');
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const PopScope(canPop: false, child: Center(child: CircularProgressIndicator())),
    );
    try {
      product = await app.facts.product(code);
      if (product?.title != null) message = tr('V databáze sú k výrobku len neúplné hodnoty. Doplňte ich z obalu.');
    } on LookupException catch (e) {
      message = tr('{0} Skúste to neskôr alebo opíšte hodnoty z obalu.', [
        e.failure == LookupFailure.offline
            ? tr('Bez internetu sa výrobok nedá vyhľadať.')
            : tr('Databáza výrobkov teraz neodpovedá.'),
      ]);
    }
    if (!context.mounted) return null;
    Navigator.pop(context);
    if (product case Product(:final title?, :final per100?)) {
      food = await app.db.saveFood(
        name: title,
        per100: per100,
        source: ValueSource.database,
        unit: product.drink ? FoodUnit.ml : FoodUnit.g,
        barcode: code,
        brand: product.brand,
        pack: product.pack,
      );
    } else {
      final own = await showDialog<FoodDraft>(
        context: context,
        builder: (_) => FoodValuesDialog(
          title: tr('Hodnoty z obalu'),
          message: message,
          name: product?.title ?? '',
          drink: product?.drink ?? false,
        ),
      );
      if (own == null) return null;
      await app.db.saveFood(
        name: own.name,
        per100: own.per100,
        source: ValueSource.manual,
        unit: own.unit,
        barcode: code,
        brand: product?.brand,
        pack: product?.pack,
      );
      return own;
    }
  }
  if (!context.mounted) return null;
  return askAmount(context, choiceOf(food));
}
