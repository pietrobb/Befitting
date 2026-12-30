import 'package:befitting_core/befitting_core.dart';
import 'package:befitting_core/database.dart';
import 'package:flutter/material.dart';

import 'ai_consent.dart';
import 'app_data.dart';
import 'commentator.dart';
import 'design.dart';
import 'favorites.dart';
import 'food_picker.dart';
import 'food_values.dart';
import 'macros.dart';
import 'recipes_page.dart';
import 'track_view.dart';
import 'ask_number.dart';

String partName(DayPart p) => switch (p) {
  DayPart.breakfast => tr('Raňajky'),
  DayPart.lunch => tr('Obed'),
  DayPart.dinner => tr('Večera'),
  DayPart.snack => tr('Medzi jedlami'),
};

(String, Color) sourceTag(ValueSource s) => switch (s) {
  ValueSource.packaging => (tr('z obalu'), Palette.labelTint),
  ValueSource.own => (tr('vlastné'), Palette.labelTint),
  ValueSource.database => (tr('z databázy'), Palette.tableTint),
  ValueSource.table => (tr('z tabuľky'), Palette.tableTint),
  ValueSource.aiEstimate => (tr('odhad AI'), Palette.mustardTint),
  ValueSource.manual => (tr('zadané ručne'), Palette.mintTint),
};

/// Potvrdenie jedla. Každá zmena sa hneď uloží, do súčtu dňa sa jedlo ráta až po potvrdení.
class MealPage extends StatefulWidget {
  const MealPage(this.app, this.id, {super.key});

  final AppData app;
  final String id;

  @override
  State<MealPage> createState() => _MealPageState();
}

class _MealPageState extends State<MealPage> {
  AppData get _app => widget.app;
  BefittingDb get _db => _app.db;

  MealEntry? _entry;

  /// To isté jedlo medzi obľúbenými.
  FavoriteEntry? _favorite;
  bool _working = false;

  /// Odpoveď na otázku o tuku, `null` = zatiaľ bez odpovede.
  double? _fat;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final e = await _db.mealById(widget.id);
    final favorites = await _db.favoriteMeals();
    if (!mounted) return;
    setState(() {
      _entry = e;
      _favorite = e == null ? null : favorites.where((f) => f.matches(e)).firstOrNull;
    });
  }

  Future<void> _do(Future<void> Function() change) async {
    await change();
    await _load();
    _app.changed();
  }

  bool get _asksFat =>
      _entry!.meal.status == MealStatus.toConfirm &&
      _fat == null &&
      !_fromPot &&
      _entry!.items.isNotEmpty &&
      fatMissing(_entry!.meal.originalText ?? '', _entry!.items.map((i) => i.name));

  static final _oil = foodTable.firstWhere((f) => f.name == 'Slnečnicový olej').per100;

  Future<void> _addFat(double grams) async {
    _fat = grams;
    if (grams == 0) return setState(() {});
    await _do(
      () => _db.addItem(
        widget.id,
        FoodDraft(
          name: tr('Olej na prípravu'),
          amount: grams,
          per100: _oil,
          source: ValueSource.table,
          group: FoodGroup.fats,
        ),
      ),
    );
  }

  Future<void> _add() async {
    final d = await pickFood(context, _app);
    if (d != null) await _do(() => _db.addItem(widget.id, d));
  }

  /// Položky sú suroviny celého hrnca, zjedla sa len časť (J3).
  Future<void> _pot() async {
    final a = await showDialog<PotAnswer>(
      context: context,
      builder: (_) => PotDialog(raw: _entry!.items.fold<double>(0, (s, i) => s + i.grams), askEaten: true),
    );
    if (a == null) return;
    await _do(() => _db.cookMeal(widget.id, name: a.name, cookedGrams: a.cooked, eatenGrams: a.eaten!));
  }

  /// Jedlo je porcia z receptu, suroviny zo správy už v ňom nie sú.
  bool get _fromPot => _entry!.items.any((i) => i.source == ValueSource.own && i.state == FoodState.cooked);

  Future<void> _edit(MealItem i) async {
    final usual = await _db.usualPortion(i.name, i.unit);
    if (!mounted) return;
    final answer = await showModalBottomSheet<({double? amount})>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: Palette.surface,
      builder: (_) => _AmountSheet(i, usual),
    );
    if (answer == null || !mounted) return;
    await switch (answer.amount) {
      null => _values(i),
      0 => _remove(i),
      final amount => _do(() => _db.setAmount(i, amount)),
    };
  }

  /// Oprava hodnôt, ktoré AI alebo databáza zapísala zle.
  Future<void> _values(MealItem i) async {
    final d = await showDialog<FoodDraft>(
      context: context,
      builder: (_) => FoodValuesDialog(
        title: tr('Upraviť hodnoty'),
        name: _nameOf(i),
        per100: i.nutrients.portion(100, of: i.grams),
        drink: i.unit == FoodUnit.ml,
        askAmount: false,
      ),
    );
    if (d != null) await _do(() => _db.setItemValues(i, d));
  }

  Future<void> _remove(MealItem i) async {
    final bar = ScaffoldMessenger.of(context);
    await _do(() => _db.removeItem(i.id, DateTime.now()));
    bar
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          persist: false,
          // Nad tlačidlami, aby ich nezakryl.
          behavior: SnackBarBehavior.floating,
          margin: const EdgeInsets.fromLTRB(20, 0, 20, 90),
          content: Text(tr('Z jedla je odobraté: {0}', [_nameOf(i)])),
          action: SnackBarAction(label: tr('Vrátiť'), onPressed: () => _do(() => _db.restore(_db.mealItems, i.id))),
        ),
      );
  }

  static String _nameOf(MealItem i) => i.name == unnamedFood ? tr(unnamedFood) : i.name;

  Future<void> _name(MealItem i) async {
    final name = await showDialog<String>(
      context: context,
      builder: (_) => _AnswerDialog(tr('Ako sa výrobok volá?'), button: tr('Uložiť')),
    );
    if (name != null && name.isNotEmpty) await _do(() => _db.renameItem(i.id, name));
  }

  Future<void> _star() async {
    if (_favorite case final f?) return removeFavorite(ScaffoldMessenger.of(context), _app, f.favorite, _load);
    await addFavorite(context, _app, _entry!);
    await _load();
  }

  Future<void> _changeTime() async {
    final t = _entry!.localTime;
    final now = DateTime.now();
    final day = await showDatePicker(
      context: context,
      initialDate: DateTime(t.year, t.month, t.day),
      firstDate: DateTime(now.year - 5),
      lastDate: now,
    );
    if (day == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: t.hour, minute: t.minute),
    );
    if (time == null) return;
    await _do(() => _db.setMealTime(widget.id, DateTime(day.year, day.month, day.day, time.hour, time.minute)));
  }

  Future<void> _answer(String question) async {
    if (!await askAiConsent(context, _app) || !mounted) return;
    final answer = await showDialog<String>(context: context, builder: (_) => _AnswerDialog(question));
    if (answer == null || answer.isEmpty) return;
    await _db.answerQuestion(_entry!.meal, answer);
    setState(() => _working = true);
    final failure = await _app.analyze(widget.id);
    if (!mounted) return;
    setState(() => _working = false);
    if (failure != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(failureText(failure, _app.provider))));
      return Navigator.pop(context);
    }
    await _load();
  }

  Future<void> _delete() async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(tr('Zmazať jedlo?')),
        content: Text(tr('Z denníka zmizne hneď, z telefónu natrvalo do 30 dní.')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(tr('Nechať'))),
          TextButton(onPressed: () => Navigator.pop(context, true), child: Text(tr('Zmazať'))),
        ],
      ),
    );
    if (!(yes ?? false)) return;
    await _db.trash(_db.meals, widget.id, DateTime.now());
    _app.changed();
    if (mounted) Navigator.pop(context);
  }

  Future<void> _confirm() async {
    await _db.confirmMeal(widget.id);
    _app.changed();
    if (mounted) Navigator.pop(context);
  }

  /// Nepotvrdené jedlo má byť v dni hneď vidno. Prázdne ručné bez textu a fotky sa v ňom povaľovať nemá.
  Future<void> _left() async {
    final e = _entry;
    if (e == null || e.meal.status != MealStatus.toConfirm) return;
    if (e.items.isEmpty && e.meal.originalText == null && !await _db.hasPhotos(widget.id)) {
      await _db.trash(_db.meals, widget.id, DateTime.now());
    }
    _app.changed();
  }

  @override
  Widget build(BuildContext context) {
    final e = _entry;
    if (e == null) return Scaffold(backgroundColor: Palette.tomatoPage);
    final t = e.localTime;
    final confirmed = e.meal.status == MealStatus.confirmed;
    final fat = _asksFat;
    final line = _app.say('meal ${widget.id} ${fat ? 'fat' : _fat ?? ''}', [
      if (fat) const ('fat_missing', {}),
      if (_fat == 10) ('fat_added', {'kcal': '${_oil.portion(10).kcal.round()}'}),
      if (!confirmed && e.items.any((i) => i.source == ValueSource.packaging)) const ('label_read', {}),
      if (!confirmed && e.items.any((i) => i.source == ValueSource.database && plain(i.name).contains('jogurt')))
        const ('barcode_found', {}),
    ]);
    return PopScope(
      canPop: !_working,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) _left();
      },
      child: Scaffold(
        backgroundColor: Palette.tomatoPage,
        body: SafeArea(
          bottom: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 18),
                child: Column(
                  spacing: 10,
                  children: [
                    Row(
                      children: [
                        RoundButton(Icons.arrow_back_rounded, tr('Späť'), () => Navigator.maybePop(context)),
                        Expanded(
                          child: Align(
                            alignment: Alignment.centerRight,
                            child: TextButton(
                              onPressed: _changeTime,
                              child: Text(
                                '${partName(e.meal.part)}, ${_date(t)}${t.hour}:${'${t.minute}'.padLeft(2, '0')}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: body(15, weight: 600),
                              ),
                            ),
                          ),
                        ),
                        // Potvrdené jedlo má množstvá, za ktorými si používateľ stojí.
                        if (confirmed && e.items.isNotEmpty)
                          IconButton(
                            tooltip: _favorite == null ? tr('Pridať medzi obľúbené') : tr('Odobrať z obľúbených'),
                            color: Palette.ink,
                            onPressed: _star,
                            icon: Icon(_favorite == null ? Icons.star_outline_rounded : Icons.star_rounded),
                          ),
                        IconButton(
                          tooltip: tr('Zmazať jedlo'),
                          color: Palette.ink,
                          onPressed: _delete,
                          icon: const Icon(Icons.delete_outline),
                        ),
                      ],
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      spacing: 12,
                      children: [
                        Flexible(
                          flex: 3,
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(
                              confirmed ? tr('Zapísané jedlo') : tr('Sedí to takto?'),
                              style: display(32, weight: 800),
                            ),
                          ),
                        ),
                        Flexible(
                          flex: 2,
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  grouped(e.total.kcal.round()),
                                  style: display(44, weight: 800).copyWith(height: 1),
                                ),
                                Text(
                                  tr('kcal, {0} g bielkovín', [e.total.protein.round()]),
                                  style: body(13, weight: 600),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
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
                  child: _working ? const Center(child: CircularProgressIndicator()) : _list(e, fat, line),
                ),
              ),
              _bottom(e, confirmed),
            ],
          ),
        ),
      ),
    );
  }

  static String _date(DateTime t) =>
      AppData.dayKeyOf(DateTime(t.year, t.month, t.day, t.hour)) == AppData.dayKeyOf(DateTime.now())
      ? ''
      : '${dayMonth(t)} ';

  Widget _list(MealEntry e, bool fat, String? line) {
    final text = e.meal.originalText;
    final confirmed = e.meal.status == MealStatus.confirmed;
    final lost = confirmed || text == null || e.items.isEmpty || _fromPot
        ? const <String>[]
        : lostAmounts(text, e.items.map((i) => i.grams));
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
      children: [
        if (text != null)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Text('„$text“', style: body(14)),
          ),
        for (final i in e.items) _item(i),
        if (e.items.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Text(tr('Zatiaľ žiadna položka. Nájdete ju tlačidlom Pridať.'), style: body(15)),
          ),
        const SizedBox(height: 14),
        if (e.items.isNotEmpty) Padding(padding: const EdgeInsets.only(bottom: 12), child: Macros(e.total)),
        if (lost.isNotEmpty && !confirmed)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Notice(tr('V správe je aj {0}, v položkách to nie je. Skontrolujte množstvá.', [lost.join(', ')])),
          ),
        if (e.items.where((i) => i.name == unnamedFood).firstOrNull case final i? when !confirmed)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Notice(
              tr('Na fotke nevidno, čo to je. S názvom si hodnoty zapamätám nabudúce.'),
              action: tr('Pomenovať'),
              onAction: () => _name(i),
            ),
          ),
        if (fat) _fatCard(),
        if (e.meal.question case final q? when !confirmed)
          Notice(
            q,
            action: tr('Odpovedať'),
            onAction: () => _answer(q),
            onClose: () => _do(() => _db.clearQuestion(widget.id)),
          ),
        if (!confirmed && e.items.length > 1)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: _pot,
              icon: const Icon(Icons.soup_kitchen_outlined),
              label: Text(tr('Uvarené v hrnci, zjedená len časť'), style: body(15, weight: 700)),
            ),
          ),
        if (line != null)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Commentator(line, _app.voice.who, bubble: Palette.field),
          ),
      ],
    );
  }

  Widget _fatCard() => Container(
    padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
    decoration: BoxDecoration(color: Palette.mustardTint, borderRadius: BorderRadius.circular(20)),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(tr('Bol pri príprave aj olej alebo iný tuk?'), style: body(16, weight: 700)),
        Wrap(
          spacing: 8,
          children: [
            for (final (label, grams) in [(tr('Lyžica, 10 g'), 10.0), (tr('Lyžička, 5 g'), 5.0), (tr('Bez tuku'), 0.0)])
              ActionChip(
                backgroundColor: Palette.surface,
                label: Text(label, style: body(14, weight: 600)),
                onPressed: () => _addFat(grams),
              ),
          ],
        ),
      ],
    ),
  );

  Widget _item(MealItem i) {
    final (tag, color) = sourceTag(i.source);
    final unit = tr(i.unit.name);
    final guessed = i.gramsMin != null;
    final off = i.source != ValueSource.table && i.kcal > 30 && i.nutrients.needsReview;
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: Palette.divider)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          spacing: 6,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 4,
                children: [
                  Text(_nameOf(i), style: body(16, weight: 600)),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      _tag(tag, color),
                      if (guessed) _tag(tr('množstvo je odhad'), Palette.askedTint),
                      if (off) _tag(tr('kalórie nesedia so živinami'), Palette.askedTint),
                    ],
                  ),
                ],
              ),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                minimumSize: const Size(72, 44),
                padding: const EdgeInsets.symmetric(horizontal: 12),
                backgroundColor: Palette.field,
                foregroundColor: Palette.ink,
              ),
              onPressed: () => _edit(i),
              child: Text('${guessed ? '≈ ' : ''}${amountText(i.grams)} $unit', style: body(15, weight: 600)),
            ),
            SizedBox(
              width: 48,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerRight,
                child: Text(grouped(i.kcal.round()), style: display(18)),
              ),
            ),
            IconButton(
              tooltip: tr('Odobrať {0}', [_nameOf(i)]),
              color: Palette.ink,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 36, minHeight: 44),
              style: IconButton.styleFrom(tapTargetSize: MaterialTapTargetSize.shrinkWrap),
              onPressed: () => _remove(i),
              icon: const Icon(Icons.delete_outline_rounded, size: 22),
            ),
          ],
        ),
      ),
    );
  }

  static Widget _tag(String text, Color color) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
    decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(9)),
    child: Text(text, style: body(12)),
  );

  Widget _bottom(MealEntry e, bool confirmed) => ColoredBox(
    color: Palette.surface,
    child: SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 14),
        child: Row(
          spacing: 10,
          children: [
            OutlinedButton(
              style: outlined.copyWith(minimumSize: const WidgetStatePropertyAll(Size(110, 56))),
              onPressed: _working ? null : _add,
              child: Text(tr('Pridať'), style: body(16, weight: 700)),
            ),
            Expanded(
              child: FilledButton(
                style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(56)),
                onPressed: _working || e.items.isEmpty
                    ? null
                    : confirmed
                    ? () => Navigator.pop(context)
                    : _confirm,
                child: Text(
                  confirmed ? tr('Hotovo') : tr('Potvrdiť jedlo'),
                  style: body(17, weight: 700).copyWith(color: e.items.isEmpty ? null : Palette.onInk),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// Množstvo položky: tri rýchle veľkosti pri odhade, presné číslo, odstránenie. Vráti 0 pri odstránení a `null`
/// namiesto množstva, keď chce používateľ opraviť živiny.
class _AmountSheet extends StatefulWidget {
  const _AmountSheet(this.item, this.usual);

  final MealItem item;

  /// Naučená bežná porcia tejto potraviny.
  final double? usual;

  @override
  State<_AmountSheet> createState() => _AmountSheetState();
}

class _AmountSheetState extends State<_AmountSheet> {
  late final _text = TextEditingController(text: amountText(widget.item.grams));

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final i = widget.item;
    final amount = parseNumber(_text.text, min: 0.1, max: 5000);
    final n = amount == null ? null : i.nutrients.portion(amount, of: i.grams);
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          // Nad klávesnicou nemusí byť miesto na všetko, tlačidlá pod tým vidno vždy.
          Flexible(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 12,
                children: [
                  Text(i.name == unnamedFood ? tr(unnamedFood) : i.name, style: display(24, weight: 800)),
                  if (i.gramsMin != null)
                    Row(
                      spacing: 8,
                      children: [
                        for (final (label, v) in [
                          (tr('Málo'), i.gramsMin!),
                          (tr('Bežne'), i.grams),
                          (tr('Veľa'), i.gramsMax!),
                        ])
                          Expanded(
                            child: FilledButton(
                              style: FilledButton.styleFrom(
                                minimumSize: const Size(0, 56),
                                padding: EdgeInsets.zero,
                                backgroundColor: Palette.mustardTint,
                                foregroundColor: Palette.ink,
                              ),
                              onPressed: () => Navigator.pop(context, (amount: v)),
                              child: Text(
                                '$label\n${amountText(v)} ${tr(i.unit.name)}',
                                textAlign: TextAlign.center,
                                style: body(14, weight: 600),
                              ),
                            ),
                          ),
                      ],
                    ),
                  if (widget.usual case final u? when u != i.grams)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: ActionChip(
                        label: Text(usualText(u, i.unit), style: body(14, weight: 600)),
                        onPressed: () => Navigator.pop(context, (amount: u)),
                      ),
                    ),
                  TextField(
                    controller: _text,
                    autofocus: true,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(
                      suffixText: tr(i.unit.name),
                      helperText: n == null
                          ? null
                          : '${n.kcal.round()} ${tr('kcal, {0} g bielkovín', [n.protein.round()])}',
                    ),
                    onChanged: (_) => setState(() {}),
                  ),
                  if (n != null) Macros(n),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      onPressed: () => Navigator.pop(context, (amount: null)),
                      icon: const Icon(Icons.tune_rounded),
                      label: Text(tr('Upraviť hodnoty')),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Row(
            children: [
              TextButton.icon(
                onPressed: () => Navigator.pop(context, (amount: 0.0)),
                icon: const Icon(Icons.delete_outline),
                label: Text(tr('Odstrániť')),
              ),
              const Spacer(),
              FilledButton(
                onPressed: amount == null ? null : () => Navigator.pop(context, (amount: amount)),
                child: Text(tr('Uložiť')),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AnswerDialog extends StatefulWidget {
  const _AnswerDialog(this.question, {this.button});

  final String question;
  final String? button;

  @override
  State<_AnswerDialog> createState() => _AnswerDialogState();
}

class _AnswerDialogState extends State<_AnswerDialog> {
  final _text = TextEditingController();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.question),
    content: TextField(controller: _text, autofocus: true, textCapitalization: TextCapitalization.sentences),
    actions: [
      TextButton(onPressed: () => Navigator.pop(context), child: Text(tr('Zrušiť'))),
      TextButton(
        onPressed: () => Navigator.pop(context, _text.text.trim()),
        child: Text(widget.button ?? tr('Odoslať')),
      ),
    ],
  );
}
