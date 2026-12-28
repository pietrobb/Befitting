import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import 'i18n.dart';
import 'nutrition.dart';

/// Kód bez medzier a doplnený nulami na 8 alebo 13 číslic, ako ho vedie Open Food Facts.
/// `null` = nie je to čiarový kód výrobku alebo nesedí kontrolná číslica.
String? productCode(String raw) {
  final digits = raw.replaceAll(RegExp(r'[\s-]'), '');
  if (!RegExp(r'^(\d{8}|\d{12,13})$').hasMatch(digits)) return null;
  final padded = digits.padLeft(13, '0');
  var sum = 0;
  for (var i = 0; i < 13; i++) {
    sum += int.parse(padded[i]) * (i.isEven ? 1 : 3);
  }
  if (sum % 10 != 0) return null;
  return digits.length == 8 ? digits : padded;
}

/// Kód, ktorý si tlačí predajňa na vážený tovar. V každej znamená niečo iné, preto sa nehľadá.
bool isStoreCode(String code) => code.length == 13 && RegExp('^(2|02|04)').hasMatch(code);

/// Výrobok z databázy. Údaje dopĺňajú dobrovoľníci, preto môžu chýbať.
class Product {
  const Product(this.code, {this.name, this.brand, this.drink = false, this.pack, this.per100});

  final String code;
  final String? name;
  final String? brand;

  /// Hodnoty a balenie sú v mililitroch.
  final bool drink;

  /// Obsah celého balenia v g alebo ml.
  final double? pack;

  /// `null`, ak chýbajú kalórie alebo niektorá z hlavných živín.
  final Nutrients? per100;

  /// Názov so značkou, aby sa dva tvarohy dali rozlíšiť.
  String? get title =>
      name == null || brand == null || name!.toLowerCase().contains(brand!.toLowerCase().split(' ').first)
      ? name ?? brand
      : '$name, $brand';
}

enum LookupFailure { offline, busy }

class LookupException implements Exception {
  const LookupException(this.failure);

  final LookupFailure failure;
}

/// Čítanie z Open Food Facts (licencia ODbL). Odosiela sa len čiarový kód.
class FoodFacts {
  FoodFacts({http.Client? client}) : _http = client ?? http.Client();

  static const site = 'https://world.openfoodfacts.org';
  static const perMinute = 15;

  final http.Client _http;
  final _asked = <DateTime>[];

  /// `null` = výrobok v databáze nie je.
  Future<Product?> product(String code) async {
    final now = DateTime.now();
    _asked.removeWhere((t) => now.difference(t) > const Duration(minutes: 1));
    if (_asked.length >= perMinute) throw const LookupException(LookupFailure.busy);
    _asked.add(now);
    // Od verzie 3.5 je tvar živín iný a podľa dokumentácie sa ešte mení.
    final url = Uri.parse(
      '$site/api/v3.4/product/$code?fields=product_name,product_name_${I18n.language},product_name_sk,product_name_cs,'
      'brands,quantity,product_quantity,product_quantity_unit,nutriments',
    );
    final http.Response r;
    try {
      r = await _http
          .get(url, headers: {'user-agent': 'Befitting/0.1 (https://github.com/pietrobb/Befitting)'})
          .timeout(const Duration(seconds: 20));
    } on TimeoutException {
      throw const LookupException(LookupFailure.busy);
    } on IOException {
      throw const LookupException(LookupFailure.offline);
    } on http.ClientException {
      throw const LookupException(LookupFailure.offline);
    }
    if (r.statusCode == 404) return null;
    if (r.statusCode != 200) throw const LookupException(LookupFailure.busy);
    try {
      final data = jsonDecode(utf8.decode(r.bodyBytes)) as Map;
      return data['product'] is Map ? parseProduct(code, data['product'] as Map) : null;
    } on FormatException {
      throw const LookupException(LookupFailure.busy);
    }
  }
}

Product parseProduct(String code, Map p) {
  String? text(String key) => switch (p[key]) {
    final String s when s.trim().isNotEmpty => s.trim(),
    _ => null,
  };
  final n = p['nutriments'] is Map ? p['nutriments'] as Map : const {};
  double? value(String key, double max) => switch (n['${key}_100g']) {
    final num v when v.isFinite && v >= 0 && v <= max => v.toDouble(),
    _ => null,
  };

  final kj = value('energy-kj', 3790) ?? value('energy', 3790);
  final kcal = value('energy-kcal', 905) ?? (kj == null ? null : kj / 4.184);
  final (protein, carbs, fat) = (value('proteins', 100), value('carbohydrates', 100), value('fat', 100));
  // Alkohol je v databáze v objemových percentách, aj keď sa pole volá „na 100 g“.
  final alcohol = alcoholGrams(ml: 100, percent: value('alcohol', 100) ?? 0);
  final known = kcal != null && protein != null && carbs != null && fat != null && protein + carbs + fat <= 105;
  final quantity = p['product_quantity'];
  final pack = quantity is num ? quantity.toDouble() : double.tryParse('$quantity');
  return Product(
    code,
    name:
        text('product_name_${I18n.language}') ??
        (const {'sk', 'cs'}.contains(I18n.language) ? text('product_name_sk') ?? text('product_name_cs') : null) ??
        text('product_name'),
    brand: text('brands')?.split(',').first.trim(),
    drink:
        p['product_quantity_unit'] == 'ml' ||
        RegExp(r'\d\s*(ml|cl|dl|l)\b', caseSensitive: false).hasMatch(text('quantity') ?? ''),
    pack: pack != null && pack > 0 && pack <= 5000 ? pack : null,
    per100: known
        ? Nutrients(
            kcal: kcal,
            protein: protein,
            carbs: carbs,
            fat: fat,
            fiber: value('fiber', 100) ?? 0,
            alcohol: alcohol,
          )
        : null,
  );
}
