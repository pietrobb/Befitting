import 'dart:io';

import 'package:befitting_core/befitting_core.dart';
import 'package:befitting_core/database.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import 'ai_consent.dart';
import 'app_data.dart';
import 'ask_number.dart';
import 'design.dart';
import 'facts_account.dart';
import 'outbox.dart';
import 'photos.dart';
import 'settings_ui.dart';
import 'tracking.dart';

/// Výrobok, ktorý databáza nepozná alebo o ňom nevie všetko. Vyplní ho AI z fotiek obalu alebo používateľ ručne.
/// Vráti uloženú potravinu.
class ProductPage extends StatefulWidget {
  const ProductPage(this.app, this.code, {required this.message, this.known, this.food, super.key});

  final AppData app;
  final String code;
  final String message;

  /// Čo o výrobku vie databáza.
  final Product? known;

  /// Potravina, ktorá už v telefóne je a má ísť aj do verejnej databázy.
  final Food? food;

  @override
  State<ProductPage> createState() => _ProductPageState();
}

class _ProductPageState extends State<ProductPage> {
  static const _labels = {
    LabelValue.kcal: 'Kalórie',
    LabelValue.fat: 'Tuky',
    LabelValue.saturated: 'z toho nasýtené',
    LabelValue.carbs: 'Sacharidy',
    LabelValue.sugars: 'z toho cukry',
    LabelValue.fiber: 'Vláknina',
    LabelValue.protein: 'Bielkoviny',
    LabelValue.salt: 'Soľ',
    LabelValue.alcohol: 'Alkohol',
  };

  AppData get _app => widget.app;

  late final _name = TextEditingController(text: widget.known?.name ?? _foodName);
  late final _brand = TextEditingController(text: widget.known?.brand ?? widget.food?.brand);
  late final _quantity = TextEditingController(text: widget.known?.quantity);
  late final _values = {for (final v in LabelValue.values) v: TextEditingController(text: _foodValue(v))};
  late bool _drink = widget.food == null ? widget.known?.drink ?? false : widget.food!.unit == FoodUnit.ml;
  String? _language;

  final _photos = <LabelPhoto, Uint8List>{};
  bool _reading = false;

  /// Prečo AI nepomohla alebo čo po nej treba doplniť.
  String? _note;
  late bool _share = widget.food != null || _app.shareProducts;

  /// V telefóne je značka súčasťou názvu, databáza ju má zvlášť.
  String? get _foodName => switch (widget.food) {
    Food(:final name, :final brand?) when name.endsWith(', $brand') => name.substring(
      0,
      name.length - brand.length - 2,
    ),
    final f => f?.name,
  };

  /// Nula v telefóne môže znamenať aj nevyplnené pole, preto sa do verejnej databázy neponúkne.
  String _foodValue(LabelValue v) {
    final f = widget.food;
    final value = switch (v) {
      LabelValue.kcal => f?.kcal,
      LabelValue.fat => f?.fat,
      LabelValue.carbs => f?.carbs,
      LabelValue.fiber => f?.fiber,
      LabelValue.protein => f?.protein,
      // Percentá sa v telefóne držia ako gramy, prepočet späť nevyjde presne.
      LabelValue.alcohol => f == null ? null : (f.alcohol / alcoholGrams(ml: 100, percent: 1) * 10).round() / 10,
      LabelValue.salt => f?.salt,
      LabelValue.saturated || LabelValue.sugars => null,
    };
    return value == null || value == 0 ? '' : _plain(value);
  }

  static String _plain(double v) => '$v'.replaceFirst(RegExp(r'\.0$'), '').replaceAll('.', I18n.decimal);

  @override
  void dispose() {
    for (final c in [_name, _brand, _quantity, ..._values.values]) {
      c.dispose();
    }
    super.dispose();
  }

  void _tell(String text) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  Future<void> _take(LabelPhoto kind, ImageSource source) async {
    final got = await ImagePicker().pickImage(source: source, maxWidth: 1600, maxHeight: 1600);
    if (got == null) return;
    if (source == ImageSource.camera) {
      try {
        await Tracking.saveToGallery(got.path);
      } on PlatformException {
        if (mounted) _tell(tr('Fotka sa do galérie neuložila.'));
      }
    }
    try {
      final clean = await compute(cleanPhoto, await File(got.path).readAsBytes());
      if (!mounted) return;
      setState(() => _photos[kind] = clean);
    } on FormatException {
      if (mounted) _tell(tr('Fotka sa nedá prečítať, vyberte inú.'));
      return;
    }
    if (_app.hasAi && _photos.length == LabelPhoto.values.length) await _read();
  }

  Future<void> _read() async {
    if (!await askAiConsent(context, _app) || !mounted) return;
    setState(() {
      _reading = true;
      _note = null;
    });
    try {
      final l = await _app.readLabel([for (final k in LabelPhoto.values) ?_photos[k]]);
      if (!mounted) return;
      // Názov od používateľa alebo z databázy má prednosť, čísla platia z poslednej fotky.
      if (_name.text.trim().isEmpty && l.name != null) {
        _name.text = l.name!;
        _language = l.language;
      }
      if (_brand.text.trim().isEmpty) _brand.text = l.brand ?? '';
      if (_quantity.text.trim().isEmpty) _quantity.text = l.quantity ?? '';
      if (l.values.isNotEmpty) _drink = l.drink;
      for (final MapEntry(:key, :value) in l.values.entries) {
        _values[key]!.text = _plain(value);
      }
      if (!l.complete) _note = tr('Čo sa z fotiek prečítať nedalo, zostalo prázdne. Doplňte to z obalu.');
    } on LlmException catch (e) {
      _note = switch (e.failure) {
        LlmFailure.offline => tr('Bez internetu sa fotky prečítať nedajú. Hodnoty môžete opísať.'),
        LlmFailure.unauthorized => tr('Poskytovateľ odmietol kľúč AI. Skontrolujte ho v nastaveniach.'),
        _ => tr('AI obal neprečítala. Skúste ostrejšiu fotku alebo hodnoty opíšte.'),
      };
    } finally {
      if (mounted) setState(() => _reading = false);
    }
  }

  /// `null` = niektoré číslo je napísané zle.
  ProductLabel? get _label {
    String? text(TextEditingController c) => c.text.trim().isEmpty ? null : c.text.trim();
    final values = <LabelValue, double>{};
    for (final MapEntry(:key, value: c) in _values.entries) {
      if (c.text.trim().isEmpty || key == LabelValue.alcohol && !_drink) continue;
      final v = parseNumber(c.text, min: 0, max: key.max);
      if (v == null) return null;
      values[key] = v;
    }
    return ProductLabel(
      name: text(_name),
      brand: text(_brand),
      quantity: text(_quantity),
      drink: _drink,
      language: _language ?? I18n.language,
      values: values,
    );
  }

  Future<void> _save(ProductLabel label) async {
    if (_share && _app.factsAccount == null && !await askFactsAccount(context, _app)) return;
    final food = await _app.db.saveFood(
      name: Product(widget.code, name: label.name, brand: label.brand).title!,
      per100: label.per100!,
      source: ValueSource.packaging,
      unit: label.drink ? FoodUnit.ml : FoodUnit.g,
      id: widget.food?.id,
      barcode: widget.code,
      brand: label.brand,
      pack: packSize(label.quantity),
      group: widget.known?.group,
    );
    if (_share) _app.outbox.add(widget.code, label, _photos);
    if (widget.food == null && _share != _app.shareProducts) _app.shareProducts = _share;
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    Navigator.pop(context, food);
    if (!_share) return;
    final problem = await _app.sendProducts();
    messenger.showSnackBar(SnackBar(content: Text(sentText(problem))));
  }

  @override
  Widget build(BuildContext context) {
    final label = _label;
    final usable = label != null && label.name != null && label.per100 != null && label.possible;
    final sendable = usable && label.complete;
    return PopScope(
      canPop: !_reading,
      child: SettingsScaffold(tr('Nový výrobok'), [
        Text(widget.message, style: body(15)),
        const SizedBox(height: 12),
        if (_app.hasAi) ...[
          Text(tr('Odfoťte obal a AI hodnoty vyplní. Potom ich porovnajte s obalom.'), style: body(15, weight: 600)),
          const SizedBox(height: 12),
        ],
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 12,
          children: [_photo(LabelPhoto.front, tr('Predná strana')), _photo(LabelPhoto.nutrition, tr('Tabuľka hodnôt'))],
        ),
        if (_app.hasAi && _photos.isNotEmpty)
          FilledButton(
            onPressed: _reading ? null : _read,
            child: Text(_reading ? tr('Čítam obal…') : tr('Vyplniť z fotiek')),
          ),
        if (_note case final n?) Padding(padding: const EdgeInsets.only(top: 12), child: Notice(n)),
        _text(_name, tr('Názov')),
        _text(_brand, tr('Značka')),
        _text(_quantity, tr('Obsah balenia, napríklad 250 g')),
        SettingsSwitch(tr('Nápoj'), _drink, (on) => setState(() => _drink = on)),
        Text(tr('Hodnoty na 100 {0}', [tr(_drink ? 'ml' : 'g')]), style: display(18)),
        for (final MapEntry(key: v, value: name) in _labels.entries)
          if (v != LabelValue.alcohol || _drink)
            TextField(
              controller: _values[v],
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(labelText: tr(name), suffixText: v == LabelValue.alcohol ? '%' : tr(v.unit)),
              onChanged: (_) => setState(() {}),
            ),
        if (label == null || !label.possible || !label.energyFits)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Notice(tr('Čísla spolu nesedia. Porovnajte ich s obalom.')),
          ),
        const SizedBox(height: 12),
        SettingsSwitch(
          tr('Pridať aj do verejnej databázy'),
          _share,
          (on) => setState(() => _share = on),
          note: tr(
            'Údaje a fotky obalu uvidí a môže použiť ktokoľvek. Nemajú na nich byť ľudia ani doklady. Čo ste jedli, sa neposiela.',
          ),
        ),
        if (_share && usable && !sendable)
          Text(tr('Do databázy treba kalórie, tuky, sacharidy aj bielkoviny.'), style: body(14, weight: 600)),
        const SizedBox(height: 12),
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(56)),
          onPressed: _reading || !(_share ? sendable : usable) ? null : () => _save(label),
          child: Text(_share ? tr('Uložiť a odoslať') : tr('Uložiť')),
        ),
      ]),
    );
  }

  Widget _text(TextEditingController c, String label) => TextField(
    controller: c,
    textCapitalization: TextCapitalization.sentences,
    decoration: InputDecoration(labelText: label),
    onChanged: (_) => setState(() {}),
  );

  Widget _photo(LabelPhoto kind, String label) => Expanded(
    child: Column(
      children: [
        Material(
          color: Palette.tomatoTint,
          borderRadius: BorderRadius.circular(16),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: _reading ? null : () => _take(kind, ImageSource.camera),
            child: SizedBox(
              height: 120,
              width: double.infinity,
              child: switch (_photos[kind]) {
                final jpeg? => Image.memory(jpeg, fit: BoxFit.cover, cacheWidth: 480, semanticLabel: label),
                null => Padding(
                  padding: const EdgeInsets.all(8),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    spacing: 4,
                    children: [
                      Icon(Icons.photo_camera_outlined, color: Palette.ink),
                      Text(label, textAlign: TextAlign.center, style: body(14, weight: 600)),
                    ],
                  ),
                ),
              },
            ),
          ),
        ),
        TextButton(onPressed: _reading ? null : () => _take(kind, ImageSource.gallery), child: Text(tr('Galéria'))),
      ],
    ),
  );
}
