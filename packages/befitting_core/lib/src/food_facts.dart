import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import 'db/tables.dart';
import 'i18n.dart';
import 'nutrition.dart';
import 'product_label.dart';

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
  const Product(
    this.code, {
    this.name,
    this.brand,
    this.quantity,
    this.drink = false,
    this.pack,
    this.per100,
    this.hasFront = false,
    this.hasTable = false,
    this.group,
  });

  final String code;
  final String? name;
  final String? brand;

  /// Obsah balenia ako text.
  final String? quantity;

  /// Hodnoty a balenie sú v mililitroch.
  final bool drink;

  /// Obsah celého balenia v g alebo ml.
  final double? pack;

  /// `null`, ak chýbajú kalórie alebo niektorá z hlavných živín.
  final Nutrients? per100;

  /// V databáze je fotka prednej strany a tabuľky hodnôt.
  final bool hasFront;
  final bool hasTable;

  /// Skupina podľa kategórií v databáze, `null` = nevie sa.
  final FoodGroup? group;

  /// Názov so značkou, aby sa dva tvarohy dali rozlíšiť.
  String? get title =>
      name == null || brand == null || name!.toLowerCase().contains(brand!.toLowerCase().split(' ').first)
      ? name ?? brand
      : '$name, $brand';
}

enum LookupFailure { offline, busy, unauthorized, rejected }

class LookupException implements Exception {
  const LookupException(this.failure, [this.detail = '']);

  final LookupFailure failure;
  final String detail;
}

/// Účet na Open Food Facts. Bez neho databáza zápis neprijme.
typedef FactsAccount = ({String user, String password});

enum LabelPhoto { front, nutrition }

/// Open Food Facts (licencia ODbL). Pri čítaní sa odosiela len čiarový kód, zapisuje sa len to, čo v databáze chýba.
class FoodFacts {
  FoodFacts({http.Client? client}) : _http = client ?? http.Client();

  static const site = 'https://world.openfoodfacts.org';
  static const perMinute = 15;
  static const _version = '0.1';
  static const _agent = {'user-agent': 'Befitting/$_version (https://github.com/pietrobb/Befitting)'};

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
      'brands,quantity,product_quantity,product_quantity_unit,nutriments,categories_tags,image_front_url,'
      'image_nutrition_url',
    );
    final http.Response r;
    try {
      r = await _http.get(url, headers: _agent).timeout(const Duration(seconds: 20));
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

  /// Overí meno a heslo. Nesprávne vyhodí [LookupFailure.unauthorized].
  Future<void> signIn(FactsAccount a) => _write(a, 'auth.pl', const {'body': '1'});

  /// Zapíše z obalu to, čo pri výrobku [known] chýba. `null` = výrobok v databáze ešte nie je.
  Future<void> saveProduct(
    FactsAccount a,
    String code,
    ProductLabel label, {
    required Product? known,
    required String install,
  }) async {
    final language = label.language ?? I18n.language;
    final fields = {
      if (known?.name == null) 'product_name_$language': ?label.name,
      // S predponou add_ sa údaje od iných neprepíšu.
      if (known?.brand == null) 'add_brands': ?label.brand,
      if (known?.quantity == null) 'quantity': ?label.quantity,
      if (known?.per100 == null && label.values.isNotEmpty) ...{
        'nutrition_data_per': label.drink ? '100ml' : '100g',
        for (final MapEntry(:key, :value) in label.values.entries) ...{
          'nutriment_${key.field}': value == value.roundToDouble() ? '${value.round()}' : '$value',
          'nutriment_${key.field}_unit': key.unit,
        },
      },
    };
    if (fields.isEmpty) return;
    final r = await _write(a, 'product_jqm2.pl', {
      'code': code,
      'lc': language,
      if (known == null) 'lang': language,
      ...fields,
      'app_name': 'Befitting',
      'app_version': _version,
      'app_uuid': install,
    });
    if (r['status'] == 1) return;
    final why = '${r['status_verbose']}';
    throw LookupException(why.contains('credentials') ? LookupFailure.unauthorized : LookupFailure.rejected, why);
  }

  Future<void> savePhoto(FactsAccount a, String code, LabelPhoto kind, String language, Uint8List jpeg) async {
    final field = '${kind.name}_$language';
    final r = await _write(a, 'product_image_upload.pl', {
      'code': code,
      'imagefield': field,
    }, photo: http.MultipartFile.fromBytes('imgupload_$field', jpeg, filename: '$field.jpg'));
    // -3 = túto fotku už databáza má, odpoveď na prvý pokus sa stratila.
    if (r['status'] == 'status ok' || r['imgid'] == -3) return;
    throw LookupException(LookupFailure.rejected, '${r['error'] ?? r['status']}');
  }

  Future<Map<String, dynamic>> _write(
    FactsAccount a,
    String script,
    Map<String, String> fields, {
    http.MultipartFile? photo,
  }) async {
    final request = http.MultipartRequest('POST', Uri.parse('$site/cgi/$script'))
      ..headers.addAll(_agent)
      ..fields.addAll({'user_id': a.user, 'password': a.password, ...fields});
    if (photo != null) request.files.add(photo);
    final http.Response r;
    try {
      r = await http.Response.fromStream(await _http.send(request)).timeout(const Duration(seconds: 90));
    } on TimeoutException {
      throw const LookupException(LookupFailure.busy);
    } on IOException {
      throw const LookupException(LookupFailure.offline);
    } on http.ClientException {
      throw const LookupException(LookupFailure.offline);
    }
    switch (r.statusCode) {
      case 200:
        break;
      case 401 || 403:
        throw const LookupException(LookupFailure.unauthorized);
      case 408 || 429 || >= 500:
        throw const LookupException(LookupFailure.busy);
      default:
        throw LookupException(LookupFailure.rejected, 'HTTP ${r.statusCode}');
    }
    try {
      return jsonDecode(utf8.decode(r.bodyBytes)) as Map<String, dynamic>;
    } on FormatException {
      throw const LookupException(LookupFailure.busy);
    }
  }
}

/// Kategórie Open Food Facts sú v každom jazyku rovnaké a výrobok má aj všetky nadradené. Prvá zhoda vyhráva:
/// orechový olej je medzi orechmi aj tukmi.
const _categories = [
  (FoodGroup.other, ['beverages', 'meals', 'sandwiches']),
  (FoodGroup.fish, ['seafood', 'fishes-and-their-products']),
  (FoodGroup.fats, ['fats', 'margarines', 'mayonnaises']),
  (FoodGroup.cheese, ['cheeses']),
  (FoodGroup.bread, ['breads']),
  (FoodGroup.nuts, ['nut-butters', 'legume-butters', 'nuts', 'seeds']),
  (FoodGroup.sweets, ['sweet-snacks', 'sweeteners', 'sweet-spreads', 'ice-creams-and-sorbets']),
  (FoodGroup.meat, ['meats-and-their-products']),
];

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
  final tags = p['categories_tags'] is List ? p['categories_tags'] as List : const [];
  final pack = quantity is num ? quantity.toDouble() : double.tryParse('$quantity');
  return Product(
    code,
    name:
        text('product_name_${I18n.language}') ??
        (const {'sk', 'cs'}.contains(I18n.language) ? text('product_name_sk') ?? text('product_name_cs') : null) ??
        text('product_name'),
    brand: text('brands')?.split(',').first.trim(),
    quantity: text('quantity'),
    hasFront: text('image_front_url') != null,
    hasTable: text('image_nutrition_url') != null,
    group: _categories.where((c) => c.$2.any((t) => tags.contains('en:$t'))).firstOrNull?.$1,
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
            salt: value('salt', 100),
          )
        : null,
  );
}
