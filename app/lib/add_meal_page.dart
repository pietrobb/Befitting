import 'package:befitting_core/befitting_core.dart';
import 'dart:io';

import 'package:befitting_core/database.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import 'ai_consent.dart';
import 'ai_page.dart';
import 'alcohol.dart';
import 'app_data.dart';
import 'barcode.dart';
import 'design.dart';
import 'draft.dart';
import 'eaten.dart';
import 'favorites.dart';
import 'food_picker.dart';
import 'inbox.dart';
import 'meal_page.dart';
import 'photos.dart';
import 'track_view.dart';
import 'tracking.dart';

/// Vstup jedla: písaný alebo nadiktovaný text, fotky, zopakovanie alebo ručný zápis.
class AddMealPage extends StatefulWidget {
  const AddMealPage(this.app, {this.shared, super.key});

  final AppData app;

  /// Obsah z inej appky. Po odchode z obrazovky sa zahodí, uložené jedlo má vlastnú kópiu.
  final Shared? shared;

  @override
  State<AddMealPage> createState() => _AddMealPageState();
}

class _AddMealPageState extends State<AddMealPage> {
  AppData get _app => widget.app;

  /// Jedlo patrí do dňa, ktorý bol pri otvorení na obrazovke.
  late DateTime _day = _app.day;
  bool get _today => _day == _app.today;

  DateTime get _time => _app.timeOn(_day);

  late final _text = TextEditingController(text: widget.shared?.text);
  late final _photos = [...?widget.shared?.photos.take(_app.provider.maxImages)];
  List<FavoriteEntry> _favorites = const [];
  final _query = TextEditingController();

  /// Jedlá a potraviny z minula s textom na hľadanie, naposledy zjedené prvé.
  List<(MealEntry, String)> _recent = const [];
  List<(MealItem, String)> _foods = const [];

  /// Potraviny z minula vybrané do tohto jedla.
  final List<MealItem> _picked = [];

  bool _working = false;

  /// Zdieľaný obsah sa s rozpísaným jedlom nemieša.
  late final _draft = widget.shared == null ? MealDraft(_app.dir) : null;

  /// Na obrazovke je jedlo rozpísané pri minulej návšteve.
  bool _restored = false;

  @override
  void initState() {
    super.initState();
    if (_draft?.read() case final d?) {
      _restored = true;
      _day = d.day;
      _text.text = d.text;
      _photos.addAll(d.photos);
    }
    _text.addListener(_keep);
    _recoverPhotos();
    _loadMeals();
  }

  /// Obľúbené a naposledy zapísané jedlá a potraviny. Čo je medzi obľúbenými, sa na zopakovanie druhýkrát neponúka.
  Future<void> _loadMeals() async {
    final favorites = await _app.db.favoriteMeals();
    final eaten = await _app.db.eatenBefore();
    if (!mounted) return;
    setState(() {
      _favorites = favorites;
      _recent = [
        // Samostatná potravina je v zozname potravín, medzi jedlami by vytlačila celé raňajky.
        for (final e in eaten.meals)
          if (e.items.length > 1 && !favorites.any((f) => f.matches(e)))
            (e, plain(e.items.map((i) => i.name).join(' '))),
      ];
      _foods = [for (final i in eaten.foods) (i, plain(i.name))];
    });
  }

  @override
  void dispose() {
    _text.dispose();
    _query.dispose();
    widget.shared?.delete();
    super.dispose();
  }

  void _keep() => _draft?.write(_day, _text.text, _photos);

  void _startOver() {
    setState(() {
      _photos.clear();
      _text.clear();
      _day = _app.day;
      _restored = false;
    });
    _draft?.clear();
  }

  void _tell(String text) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  Future<void> _dictate() async {
    try {
      final said = await Tracking.dictate();
      if (said == null) return;
      final before = _text.text.trim();
      _text.text = before.isEmpty ? said : '$before, $said';
      _text.selection = TextSelection.collapsed(offset: _text.text.length);
    } on PlatformException {
      if (mounted) _tell(tr('Telefón nemá diktovanie. Skúste mikrofón na klávesnici.'));
    }
  }

  Future<void> _photo(ImageSource source) async {
    final left = _app.provider.maxImages - _photos.length;
    if (left <= 0) return _tell(tr('Viac fotiek {0} naraz neprijme.', [tr(_app.provider.label)]));
    final picker = ImagePicker();
    final got = source == ImageSource.camera || left == 1
        ? [?await picker.pickImage(source: source, maxWidth: 1600, maxHeight: 1600)]
        : await picker.pickMultiImage(maxWidth: 1600, maxHeight: 1600, limit: left);
    await _take([for (final x in got.take(left)) x.path], toGallery: source == ImageSource.camera);
  }

  Future<void> _take(List<String> paths, {required bool toGallery}) async {
    for (final p in paths) {
      if (toGallery) {
        try {
          await Tracking.saveToGallery(p);
        } on PlatformException {
          if (mounted) _tell(tr('Fotka sa do galérie neuložila.'));
        }
      }
      final kept = await _draft?.addPhoto(p, newId()) ?? p;
      if (!mounted) return;
      setState(() => _photos.add(kept));
      _keep();
    }
  }

  /// Keď systém appku počas fotenia zavrel, fotka na ňu čaká.
  Future<void> _recoverPhotos() async {
    if (!Platform.isAndroid) return;
    final lost = await ImagePicker().retrieveLostData();
    final left = _app.provider.maxImages - _photos.length;
    await _take([for (final x in (lost.files ?? const <XFile>[]).take(left)) x.path], toGallery: true);
  }

  void _removePhoto(String path) {
    setState(() => _photos.remove(path));
    _keep();
  }

  Future<List<(String, PhotoKind)>> _storePhotos() async => [
    // Obal od taniera rozlíši až model.
    for (final p in _photos) (await storePhoto(_app.dir, p, newId()), PhotoKind.plate),
  ];

  /// Uloží vstup ako jedlo, rozpísané tým prestane byť.
  Future<String> _save({MealStatus status = MealStatus.toConfirm, bool dayChosen = false}) async {
    final text = _text.text.trim();
    final meal = await _app.db.addMeal(
      _time,
      text: text.isEmpty ? null : text,
      status: status,
      dayChosen: dayChosen,
      photoPaths: await _storePhotos(),
    );
    await _app.db.copyItems(_picked, meal);
    _draft?.clear();
    return meal;
  }

  Future<void> _open(String meal) =>
      Navigator.pushReplacement(context, MaterialPageRoute<void>(builder: (_) => MealPage(_app, meal)));

  Future<void> _recognize() async {
    if (!await askAiConsent(context, _app) || !mounted) return;
    setState(() => _working = true);
    try {
      final meal = await _save(status: MealStatus.waiting, dayChosen: !_today);
      final failure = await _app.analyze(meal);
      if (!mounted) return;
      if (failure == null) return await _open(meal);
      _tell(failureText(failure, _app.provider));
      Navigator.pop(context);
    } on FormatException {
      if (mounted) _tell(tr('Fotka sa nedá prečítať, vyberte inú.'));
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  /// Bez AI: text zostane pri jedle ako poznámka, položky sa vyberú z tabuľky.
  /// Bez textu a fotky jedlo vznikne až s prvou položkou, inak by v dni ostalo prázdne.
  Future<void> _manual() async {
    if (_text.text.trim().isEmpty && _photos.isEmpty) {
      final d = await pickFood(context, _app);
      if (d != null) await _withItem(d);
      return;
    }
    final meal = await _save();
    if (mounted) await _open(meal);
  }

  /// Výrobok z čiarového kódu je hotová položka, AI netreba. Ďalšie sa pridajú v jedle.
  Future<void> _scan() async {
    final d = await scanFood(context, _app);
    if (d != null) await _withItem(d);
  }

  Future<void> _withItem(FoodDraft d) async {
    final meal = await _save();
    await _app.db.addItem(meal, d);
    _app.changed();
    if (mounted) await _open(meal);
  }

  /// K rozpísanému jedlu sa nápoj pripíše do textu, aby sa rozpoznal spolu s ním. Inak je hotovou položkou.
  Future<void> _drink() async {
    final d = await askDrink(context);
    if (d == null || !mounted) return;
    final before = _text.text.trim();
    if (!_app.hasAi || before.isEmpty && _photos.isEmpty) return _withItem(d);
    final drink = '${amountText(d.amount)} ${tr('ml')} ${d.name}';
    setState(() => _text.text = before.isEmpty ? drink : '$before, $drink');
  }

  Future<void> _repeat(MealEntry e) async {
    final meal = await _app.db.copyMeal(e, _time);
    await _app.db.copyItems(_picked, meal);
    if (mounted) await _open(meal);
  }

  bool _eating = false;

  /// Druhé ťuknutie, kým sa jedlo zapisuje, by ho zapísalo dvakrát.
  Future<void> _eat(FavoriteEntry e, {bool review = false}) async {
    if (_eating) return;
    _eating = true;
    final more = _picked.isNotEmpty;
    final meal = await eatFavorite(ScaffoldMessenger.of(context), _app, e, _time, review: review || more);
    if (meal != null) await _app.db.copyItems(_picked, meal);
    if (!mounted) return;
    meal == null ? Navigator.pop(context) : await _open(meal);
  }

  /// Po výbere sa hľadaný text označí, ďalšie slovo ho hneď prepíše.
  void _pick(MealItem i) {
    setState(() => _picked.contains(i) ? _picked.remove(i) : _picked.add(i));
    _query.selection = TextSelection(baseOffset: 0, extentOffset: _query.text.length);
  }

  Future<void> _addPicked() async {
    setState(() => _working = true);
    final meal = await _save();
    _app.changed();
    if (mounted) await _open(meal);
  }

  Future<void> _star(MealEntry e) async {
    await addFavorite(context, _app, e);
    await _loadMeals();
  }

  Future<void> _setUpAi() async {
    await Navigator.push(context, MaterialPageRoute<void>(builder: (_) => AiPage(_app)));
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_working,
    child: Scaffold(
      backgroundColor: Palette.tomatoPage,
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 12,
                children: [
                  RoundButton(Icons.arrow_back_rounded, tr('Späť'), _working ? null : () => Navigator.pop(context)),
                  Text(
                    _today
                        ? tr('Čo ste jedli?')
                        : _app.today.difference(_day).inDays == 1
                        ? tr('Čo ste jedli včera?')
                        : tr('Čo ste jedli {0}?', [dayMonth(_day)]),
                    style: display(32, weight: 800),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Container(
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  color: Palette.surface,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
                ),
                child: AbsorbPointer(absorbing: _working, child: _form()),
              ),
            ),
            if (_query.text.trim().isEmpty || _picked.isNotEmpty) _bottom(),
          ],
        ),
      ),
    ),
  );

  Widget _form() {
    final query = _query.text.trim();
    return Column(
      children: [
        if (_foods.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
            child: EatenSearch(_query, onChange: () => setState(() {})),
          ),
        Expanded(
          child: ListView(
            key: ValueKey(query.isEmpty),
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
            children: [
              // Pri hľadaní je nad klávesnicou miesta málo, výber vidno na tlačidle dole.
              if (_picked.isNotEmpty && query.isEmpty)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: PickedFoods(_picked, onRemove: (i) => setState(() => _picked.remove(i))),
                ),
              ...query.isEmpty ? _entry() : _matches(query),
            ],
          ),
        ),
      ],
    );
  }

  List<Widget> _matches(String query) {
    final favorites = matching(
      query,
      _favorites,
      (f) => plain('${f.favorite.name} ${f.items.map((i) => i.name).join(' ')}'),
    );
    final foods = matching(query, _foods, (f) => f.$2);
    final meals = matching(query, _recent, (m) => m.$2);
    return [
      for (final (i, _) in foods.take(30)) _food(i),
      if (favorites.isNotEmpty) FavoriteList(_app, favorites, onEat: _eat, onChange: _loadMeals),
      if (meals.isNotEmpty) Text(tr('Zopakovať'), style: display(20)),
      for (final (e, _) in meals.take(30)) _meal(e),
      if (foods.isEmpty && favorites.isEmpty && meals.isEmpty)
        Text(tr('Také jedlo v denníku nie je.'), style: body(16)),
    ];
  }

  Widget _food(MealItem i) => EatenFood(i, picked: _picked.contains(i), onTap: () => _pick(i));

  Widget _meal(MealEntry e) => ListTile(
    contentPadding: EdgeInsets.zero,
    onTap: () => _repeat(e),
    title: Text(e.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: body(16, weight: 600)),
    trailing: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(grouped(e.total.kcal.round()), style: display(18)),
        IconButton(
          tooltip: tr('Pridať medzi obľúbené'),
          color: Palette.ink,
          onPressed: () => _star(e),
          icon: const Icon(Icons.star_outline_rounded),
        ),
      ],
    ),
  );

  List<Widget> _entry() => [
    if (_restored)
      Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Notice(tr('Rozpísané jedlo tu na vás počkalo.'), action: tr('Začať odznova'), onAction: _startOver),
      ),
    if (_photos.isNotEmpty)
      Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final p in _photos)
              Stack(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: Image.file(File(p), width: 96, height: 96, fit: BoxFit.cover, cacheWidth: 288),
                  ),
                  Positioned(
                    right: 0,
                    top: 0,
                    child: IconButton.filled(
                      tooltip: tr('Odobrať fotku'),
                      iconSize: 18,
                      onPressed: () => _removePhoto(p),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    TextField(
      controller: _text,
      minLines: 3,
      maxLines: 8,
      textCapitalization: TextCapitalization.sentences,
      style: body(17),
      onChanged: (_) => setState(() {}),
      decoration: InputDecoration(
        hintText: _photos.isEmpty
            ? tr('Napríklad: 50 g ovsených vločiek, dve vajcia, 10 g olivového oleja')
            : tr('Dopíšte, čo z fotky nevidno: ako je to pripravené, na akom tuku, čo je v omáčke'),
        hintMaxLines: 3,
        filled: true,
        fillColor: Palette.field,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(20), borderSide: BorderSide.none),
      ),
    ),
    const SizedBox(height: 10),
    Row(
      spacing: 8,
      children: [
        _tool(Icons.mic_none_rounded, tr('Diktovať'), () async {
          await _dictate();
          if (mounted) setState(() {});
        }),
        _tool(Icons.photo_camera_outlined, tr('Odfotiť'), () => _photo(ImageSource.camera)),
        _tool(Icons.photo_library_outlined, tr('Galéria'), () => _photo(ImageSource.gallery)),
        _tool(Icons.qr_code_scanner_rounded, tr('Kód'), _scan),
      ],
    ),
    const SizedBox(height: 8),
    Row(children: [_tool(Icons.wine_bar_outlined, tr('Alkohol'), _drink)]),
    if (!_app.hasAi)
      Padding(
        padding: const EdgeInsets.only(top: 16),
        child: Notice(
          tr(
            'Aby appka jedlo rozpoznala z textu alebo fotky, prihláste sa cez ChatGPT alebo zadajte kľúč AI. Bez toho sa dá jedlo zapísať ručne.',
          ),
          action: tr('Nastaviť AI'),
          onAction: _setUpAi,
        ),
      ),
    if (_favorites.isNotEmpty) ...[
      const SizedBox(height: 24),
      FavoriteList(_app, _favorites, onEat: _eat, onChange: _loadMeals),
    ],
    if (_recent.isNotEmpty) ...[
      const SizedBox(height: 24),
      Text(tr('Zopakovať'), style: display(20)),
      for (final (e, _) in _recent.take(8)) _meal(e),
    ],
    if (_foods.isNotEmpty) ...[
      const SizedBox(height: 24),
      Text(tr('Už ste jedli'), style: display(20)),
      for (final (i, _) in _foods.take(30)) _food(i),
    ],
  ];

  Widget _tool(IconData icon, String label, VoidCallback onTap) => Expanded(
    child: Material(
      color: Palette.tomatoTint,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
          child: Column(
            spacing: 4,
            children: [
              Icon(icon, color: Palette.ink),
              Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: body(13, weight: 600)),
            ],
          ),
        ),
      ),
    ),
  );

  Widget _bottom() {
    final typed = _text.text.trim().isNotEmpty || _photos.isNotEmpty;
    // Text a fotky spracuje AI aj s vybranými potravinami, bez nich je jedlo hotové.
    final adds = _picked.isNotEmpty && !(typed && _app.hasAi);
    final ready = typed || adds;
    final kcal = _picked.fold(0.0, (s, i) => s + i.kcal);
    return ColoredBox(
      color: Palette.surface,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 14),
          child: Row(
            spacing: 10,
            children: [
              OutlinedButton(
                style: outlined.copyWith(minimumSize: const WidgetStatePropertyAll(Size(100, 56))),
                onPressed: _working ? null : _manual,
                child: Text(tr('Ručne'), style: body(16, weight: 700)),
              ),
              Expanded(
                child: FilledButton(
                  style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(56)),
                  onPressed: !ready || _working
                      ? null
                      : adds
                      ? _addPicked
                      : _app.hasAi
                      ? _recognize
                      : _setUpAi,
                  child: _working
                      ? Row(
                          mainAxisSize: MainAxisSize.min,
                          spacing: 12,
                          children: [
                            const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 3)),
                            Flexible(
                              child: Text(
                                tr('Rozpoznávam…'),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: body(17, weight: 700),
                              ),
                            ),
                          ],
                        )
                      : Text(
                          adds ? '${tr('Pridať')} · ${grouped(kcal.round())} ${tr('kcal')}' : tr('Rozpoznať'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: body(17, weight: 700).copyWith(color: ready ? Palette.onInk : null),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
