import 'dart:convert';
import 'dart:io';

import 'package:befitting_core/befitting_core.dart';
import 'package:befitting_core/database.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'favorites.dart';
import 'language.dart';
import 'look.dart';
import 'movement.dart';
import 'tracking.dart';
import 'voice.dart';

/// Kľúče AI v zabezpečenom úložisku telefónu. Do nastavení, exportu ani logu sa nedostanú.
class KeyStore {
  const KeyStore();

  /// Práca bez obrazovky beží na iPhone aj zamknutom, predvolene by sa vtedy kľúče nedali prečítať. Do zálohy telefónu
  /// sa v použiteľnej podobe nedostanú.
  static const _storage = FlutterSecureStorage(
    iOptions: IOSOptions(accessibility: KeychainAccessibility.first_unlock_this_device),
  );

  Future<String?> read(LlmProvider p) => _storage.read(key: 'llm_${p.name}');
  Future<void> write(LlmProvider p, String? key) => _storage.write(key: 'llm_${p.name}', value: key);

  /// Heslo týždennej zálohy.
  Future<String?> readBackupPassword() => _storage.read(key: 'backup_password');
  Future<void> writeBackupPassword(String? password) => _storage.write(key: 'backup_password', value: password);

  /// Účet na Open Food Facts.
  Future<String?> readFacts() => _storage.read(key: 'open_food_facts');
  Future<void> writeFacts(String? account) => _storage.write(key: 'open_food_facts', value: account);

  Future<void> clear() => _storage.deleteAll();
}

/// Kam a kedy sa ukladá týždenná záloha.
typedef WeeklyBackup = ({String uri, String folder, DateTime? last, bool failed});

/// Spoločné dáta obrazoviek: databáza, hlas, nastavenia a AI.
class AppData extends ChangeNotifier {
  AppData(
    this.dir,
    this.db,
    this.voice, {
    this.keys = const KeyStore(),
    LlmClient? llm,
    FoodFacts? facts,
    ChatGptAuth? chatGpt,
  }) : llm = llm ?? LlmClient(),
       chatGpt = chatGpt ?? ChatGptAuth(),
       facts = facts ?? FoodFacts() {
    _readSettings();
  }

  /// Keď sa databáza nedá otvoriť, vyhodí jej chybu a súbor zostane, ako bol.
  static Future<AppData> open(TrackingStatus s, {KeyStore keys = const KeyStore(), LlmClient? llm}) async {
    final dir = Directory(s.tracksDir).parent;
    // iOS necháva kľúče v telefóne aj po odinštalovaní appky. Odložená poškodená databáza nie je nová inštalácia.
    if (defaultTargetPlatform == TargetPlatform.iOS &&
        !dir.listSync().any((f) => f.uri.pathSegments.last.startsWith('befitting'))) {
      await keys.clear();
    }
    final db = BefittingDb.file(File('${dir.path}/$databaseFile'));
    Future<String> pack(Persona p) => rootBundle.loadString('assets/voices/${p.name}.json');
    final voice = Voice(await pack(Persona.komornik), {
      for (final p in [Persona.hrdina, Persona.krcmar, Persona.kazatel]) p: await pack(p),
    });
    final app = AppData(dir, db, voice, keys: keys, llm: llm);
    try {
      await useLook(app.darkLook);
      await useLanguage(app.language); // Aj hlásenie o chybe má byť v jazyku používateľa.
      final now = DateTime.now();
      for (final photo in await db.purge(now)) {
        final f = File('${dir.path}/$photo');
        if (f.existsSync()) f.deleteSync();
      }
      Tracking.purge(s.tracksDir, now);
      await db.saveSteps({...s.stepDays}..remove(s.today)); // Dnešok sa ešte mení.
      await app.reload();
      return app;
    } on Object {
      await db.close();
      rethrow;
    }
  }

  static const databaseFile = 'befitting.db';

  void _readSettings() {
    _settings = {};
    if (!_settingsFile.existsSync()) return;
    try {
      _settings = jsonDecode(_settingsFile.readAsStringSync()) as Map<String, dynamic>;
    } on FormatException {
      return; // Pád pri zápise: platia predvolené hodnoty.
    }
  }

  /// Prečíta nastavenia, pamäť hlások a kľúč zo súborov, aj po ich výmene pri obnove zálohy.
  Future<void> reload() async {
    _readSettings();
    final memory = File('${dir.path}/voice.json');
    voice.restore(memory.existsSync() ? memory.readAsStringSync() : '{"said":{}}');
    await checkBody();
    failures.clear();
    await useLook(darkLook);
    await useLanguage(language);
    await loadKey();
    await _loadFacts();
    notifyListeners();
  }

  final Directory dir;
  final BefittingDb db;
  final Voice voice;
  final KeyStore keys;
  final LlmClient llm;
  final FoodFacts facts;
  final ChatGptAuth chatGpt;

  late final movement = Movement(db);

  DateTime? _picked;
  DateTime get today => dayFromKey(dayKeyOf(DateTime.now()));

  /// Prezeraný deň, spoločný pre Pohyb aj Jedlo.
  DateTime get day => _picked ?? today;

  /// `null` = dnešok, aj keď medzitým prejde polnoc.
  void showDay(DateTime? day) {
    _picked = day == null || !day.isBefore(today) ? null : day;
    notifyListeners();
  }

  Map<String, dynamic> _settings = {};
  File get _settingsFile => File('${dir.path}/settings.json');

  void _set(String key, Object? value) {
    _settings[key] = value;
    _writeWhole(_settingsFile, jsonEncode(_settings));
    notifyListeners();
  }

  void saveVoice() => _writeWhole(File('${dir.path}/voice.json'), voice.memory);

  /// Cez dočasný súbor: po páde uprostred zápisu platí celý starý obsah, nie polovica nového.
  static void _writeWhole(File to, String text) {
    File('${to.path}.tmp')
      ..writeAsStringSync(text, flush: true)
      ..renameSync(to.path);
  }

  /// Vtipy o postave sa smú ozvať, len keď výška a posledná váha znamenajú nadváhu.
  Future<void> checkBody() async {
    final height = (await db.profile()).heightCm;
    final weight = await db.weightAt(DateTime.now().millisecondsSinceEpoch);
    voice.heavy = height != null && weight != null && weight >= overweightKg(height);
  }

  /// Hláška k udalosti, pamäť sa uloží len pri zmene.
  String? say(String event, List<Cue> cues) {
    final before = voice.memory;
    final line = voice.say(event, cues, DateTime.now());
    if (voice.memory != before) saveVoice();
    return line;
  }

  /// Čas jedla zapisovaného teraz do dňa [day]. Pred 4:00 by čas patril ešte predošlému dňu.
  DateTime timeOn(DateTime day) {
    final now = DateTime.now();
    return day == today ? now : DateTime(day.year, day.month, day.day, now.hour < 4 ? 12 : now.hour, now.minute);
  }

  static String dayKeyOf(DateTime local) => dayKey(dayOf(local.toUtc(), local.timeZoneOffset));

  // Váha

  /// Vypne ho, kto sleduje len výdaj.
  bool get askWeight => _settings['askWeight'] != false;
  set askWeight(bool on) => _set('askWeight', on);

  void skipWeight(DateTime now) => _set('weightSkipped', dayKeyOf(now));

  /// Raz denne, kým dnešná váha chýba a používateľ ju dnes neodmietol.
  Future<bool> weightDue(DateTime now) async {
    final today = dayKeyOf(now);
    if (!askWeight || _settings['weightSkipped'] == today) return false;
    return (await db.measures(MeasureKind.weight, limit: 1)).firstOrNull?.day != today;
  }

  // Health Connect

  /// Zapne ho až používateľ.
  bool get healthOn => _settings['health'] == true;
  set healthOn(bool on) => _set('health', on);

  // Pripomienky

  /// Minúty od polnoci, `null` = vypnutá.
  int? get weighReminder => _settings['weighReminder'] as int?;
  set weighReminder(int? minutes) => _set('weighReminder', minutes);
  int? get closeReminder => _settings['closeReminder'] as int?;
  set closeReminder(int? minutes) => _set('closeReminder', minutes);

  /// Nepotvrdené jedlá sa do súčtu nerátajú, preto je táto pripomienka na začiatku zapnutá.
  int? get confirmReminder => switch (_settings['confirmReminder']) {
    false => null,
    final int minutes => minutes,
    _ => usualConfirmReminder,
  };
  set confirmReminder(int? minutes) => _set('confirmReminder', minutes ?? false);
  static const usualConfirmReminder = 20 * 60;

  /// Deň sa uzatvára večer od 18:00, alebo skôr, ak je na skôr nastavená pripomienka. Starší deň kedykoľvek.
  bool canClose(DateTime day, DateTime now) {
    const dayStart = 4 * 60, evening = 18 * 60;
    final from = switch (closeReminder) {
      final int r when r >= dayStart && r < evening => r,
      _ => evening,
    };
    return !now.isBefore(DateTime(day.year, day.month, day.day, 0, from));
  }

  /// Povie telefónu, čo má ukázať widget, či ešte treba pripomínať a čo má dať spraviť bez otvorenej appky.
  Future<void> tellPhone() async {
    final day = dayKey(today);
    final eaten = (await db.intakeByDay(today, today))[today];
    final weighed = (await db.measures(MeasureKind.weight, limit: 1)).firstOrNull?.day == day;
    final profile = await db.profile();
    final goal = profile.goalKcal == null
        ? null
        : DayGoal(
            profile.goalKcal!,
            usual: await db.usualOn(today, today: today),
            sex: profile.sex,
            // Hneď po štarte ešte trasy nie sú načítané, uložené v databáze sú.
            movement: movement.status == null ? await db.walkedKcal(today, today) : movement.energyOn(today),
          );
    await Tracking.today(
      day: day,
      kcal: (eaten?.kcal ?? 0).round(),
      goal: goal?.kcal,
      weighed: weighed || _settings['weightSkipped'] == day,
      closed: eaten?.closed ?? false,
      unconfirmed: (await db.unconfirmed()).count,
      favorites: [
        for (final f in (await db.favoriteMeals()).take(widgetFavorites)) (id: f.favorite.id, name: f.favorite.name),
      ],
      waiting: await mealsForAi(),
      backupAt: backupDue,
    );
    await Tracking.reminders(weigh: weighReminder, close: closeReminder, confirm: confirmReminder);
  }

  // Týždenná záloha

  static const weeklyPause = Duration(days: 7);
  static const weeklyRetry = Duration(hours: 6);

  /// Posledný pokus v tomto spustení. Neúspešný sa neopakuje pri každom otvorení appky.
  DateTime? weeklyTried;

  /// Kedy má prísť ďalšia záloha, `null` = je vypnutá.
  DateTime? get backupDue {
    final w = weekly;
    if (w == null) return null;
    if (weeklyTried case final t? when w.failed) return t.add(weeklyRetry);
    return w.last?.add(weeklyPause) ?? DateTime.fromMillisecondsSinceEpoch(0);
  }

  /// `null` = vypnutá.
  WeeklyBackup? get weekly => switch (_settings['weekly']) {
    {'uri': final String uri, 'folder': final String folder} && final Map m => (
      uri: uri,
      folder: folder,
      last: m['last'] is int ? DateTime.fromMillisecondsSinceEpoch(m['last'] as int) : null,
      failed: m['failed'] == true,
    ),
    _ => null,
  };

  set weekly(WeeklyBackup? w) => _set(
    'weekly',
    w == null ? null : {'uri': w.uri, 'folder': w.folder, 'last': w.last?.millisecondsSinceEpoch, 'failed': w.failed},
  );

  // Jazyk

  /// Zvolený jazyk, `null` = podľa telefónu.
  String? get language => _settings['language'] as String?;

  Future<void> setLanguage(String? code) async {
    _set('language', code);
    await useLanguage(code);
    notifyListeners();
  }

  // Vzhľad

  /// `null` = podľa telefónu.
  bool? get darkLook => _settings['dark'] as bool?;

  Future<void> setLook(bool? dark) async {
    _set('dark', dark);
    await useLook(dark);
  }

  // Open Food Facts

  /// `null` = neprihlásený, výrobky zostávajú len v telefóne.
  FactsAccount? factsAccount;

  /// Práve bežiace odosielanie výrobkov.
  Future<LookupException?>? sending;

  /// Či sa mal posledný nový výrobok poslať aj do verejnej databázy.
  bool get shareProducts => _settings['shareProducts'] == true;
  set shareProducts(bool on) => _set('shareProducts', on);

  /// Náhodné označenie inštalácie, ktoré databáza chce pri zápise proti zneužitiu.
  String get installId {
    if (_settings['installId'] == null) _set('installId', newId());
    return _settings['installId'] as String;
  }

  Future<void> _loadFacts() async {
    factsAccount = switch (await keys.readFacts()) {
      final String saved => switch (jsonDecode(saved)) {
        {'user': final String user, 'password': final String password} => (user: user, password: password),
        _ => null,
      },
      _ => null,
    };
  }

  /// Overí účet a až potom ho uloží.
  Future<void> signInFacts(FactsAccount a) async {
    await facts.signIn(a);
    await keys.writeFacts(jsonEncode({'user': a.user, 'password': a.password}));
    factsAccount = a;
    notifyListeners();
  }

  Future<void> forgetFacts() async {
    await keys.writeFacts(null);
    factsAccount = null;
    notifyListeners();
  }

  // AI

  LlmProvider get provider => LlmProvider.values.asNameMap()[_settings['provider']] ?? LlmProvider.gemini;
  String get model => (_settings['models'] as Map?)?[provider.name] as String? ?? provider.defaultModel;

  void setModel(String id) => _set('models', {...?_settings['models'] as Map?, provider.name: id});

  String? _key;

  /// Adresa vlastného servera s modelom, `null` = nie je zadaná.
  String? get server => _settings['server'] as String?;

  /// Vlastný server väčšinou kľúč nechce, stačí mu adresa.
  bool get hasAi => provider == LlmProvider.local ? server != null : _key != null;

  /// Komu by údaje išli. Pri vlastnom serveri rozhoduje aj adresa.
  String get _recipient => provider == LlmProvider.local ? 'local $server' : provider.name;

  /// Súhlas platí len pre príjemcu, pri ktorom bol daný. Bez neho sa AI nepošle nič, ani na pozadí.
  bool get aiConsent => _settings['aiConsent'] == _recipient;
  set aiConsent(bool on) => _set('aiConsent', on ? _recipient : null);

  bool get _maySend => hasAi && aiConsent;

  Future<void> loadKey() async {
    final saved = await keys.read(provider);
    if (provider == LlmProvider.chatgpt) {
      _readAccount(saved);
    } else {
      _key = saved;
    }
    llm.server = server ?? '';
  }

  // Predplatné ChatGPT. V úložisku je pod kľúčom poskytovateľa účet aj označenie telefónu.

  ChatGptAccount? _account;
  String? _host;
  Future<void>? _refreshing;

  /// Prihlásený účet, alebo účet, ktorý sa v telefóne už prihlasoval.
  ChatGptAccount? get chatGptAccount => _account;

  void _readAccount(String? saved) {
    _account = null;
    _host = null;
    if (saved != null) {
      try {
        final m = jsonDecode(saved) as Map<String, dynamic>;
        _host = m['host'] as String?;
        if (m['account'] case final Map<String, dynamic> a) _account = ChatGptAccount.fromJson(a);
      } on FormatException {
        // Poškodený zápis: treba sa prihlásiť znova.
      }
    }
    _key = _account?.access;
  }

  Future<void> _saveAccount(ChatGptAccount? a) async {
    await keys.write(LlmProvider.chatgpt, jsonEncode({'host': _host, 'account': a?.toJson()}));
    _account = a;
    if (provider == LlmProvider.chatgpt) _key = a?.access;
    notifyListeners();
  }

  /// Prihlási cez prehliadač a vráti modely, ktoré predplatné ponúka.
  Future<List<String>> signInChatGpt(Future<void> Function(Uri url) openBrowser, {required String donePage}) async {
    _host ??= chatGpt.newHostId();
    await _saveAccount(
      await chatGpt.signIn(hostId: _host!, known: _account, openBrowser: openBrowser, donePage: donePage),
    );
    try {
      final offered = await models();
      if (offered.isNotEmpty && !offered.contains(model)) {
        final small = RegExp('luna|mini');
        setModel(offered.where(small.hasMatch).firstOrNull ?? offered.first);
      }
      return offered;
    } on LlmException {
      return const []; // Prihlásenie platí, zoznam sa načíta nabudúce.
    }
  }

  /// Aby sa dalo prihlásiť iným účtom, zabudne sa aj registrácia toho doterajšieho.
  Future<void> forgetChatGptAccount() => _saveAccount(null);

  /// Kľúč na jedno volanie. Pri predplatnom sa token pred vypršaním obnoví, súbežné volania čakajú na jednu obnovu.
  Future<String> _freshKey() async {
    if (provider != LlmProvider.chatgpt) return _key ?? '';
    if (_account?.staleAt(DateTime.now()) ?? false) {
      await (_refreshing ??= _refreshAccount().whenComplete(() => _refreshing = null));
    }
    return _account?.access ?? (throw LlmException(LlmFailure.unauthorized, tr('neprihlásený')));
  }

  Future<void> _refreshAccount() async {
    final a = _account!;
    if (!a.signedIn) return;
    try {
      await _saveAccount(await chatGpt.refresh(a));
    } on LlmException catch (e) {
      if (e.failure == LlmFailure.unauthorized) await _saveAccount(a.signedOut);
      rethrow;
    }
  }

  Future<void> setProvider(LlmProvider p) async {
    _settings['provider'] = p.name;
    await loadKey();
    _set('provider', p.name);
  }

  /// Overí kľúč u poskytovateľa a až potom ho uloží. Vráti dostupné modely.
  Future<List<String>> saveKey(String key) async {
    final models = await llm.models(provider, key);
    await keys.write(provider, key);
    _key = key;
    notifyListeners();
    return models;
  }

  /// Overí, že server na adrese zo [serverUrl] odpovedá a má model, až potom ju uloží. Vráti dostupné modely.
  Future<List<String>> saveServer(String url, String key) async {
    llm.server = url;
    try {
      final models = await llm.models(LlmProvider.local, key);
      if (models.isEmpty) throw LlmException(LlmFailure.modelGone, tr('server nemá žiadny model'));
      await keys.write(LlmProvider.local, key.isEmpty ? null : key);
      _key = key.isEmpty ? null : key;
      if (!models.contains(model)) setModel(models.first);
      _set('server', url);
      return models;
    } finally {
      llm.server = server ?? '';
    }
  }

  Future<List<String>> models() async => llm.models(provider, await _freshKey());

  /// Zabudne kľúč zvoleného poskytovateľa, pri vlastnom serveri aj adresu. Z ChatGPT sa odhlási.
  Future<void> forgetKey() async {
    if (provider == LlmProvider.chatgpt) {
      final a = _account;
      if (a == null) return;
      await _saveAccount(a.signedOut);
      await chatGpt.signOut(a);
      return;
    }
    await keys.write(provider, null);
    _key = null;
    if (provider == LlmProvider.local) _set('server', null);
    notifyListeners();
  }

  static String _month(DateTime t) => dayKeyOf(t).substring(0, 7);

  /// Volania AI tento mesiac a ich tokeny.
  ({int calls, int input, int cached, int output}) get usage {
    final u = _settings['usage'] as Map?;
    if (u == null || u['month'] != _month(DateTime.now())) return (calls: 0, input: 0, cached: 0, output: 0);
    return (
      calls: u['calls'] as int,
      input: u['input'] as int,
      cached: u['cached'] as int? ?? 0,
      output: u['output'] as int,
    );
  }

  Future<String> _ask(String system, String prompt, List<Uint8List> jpegs) async {
    if (!aiConsent) throw StateError('AI bez súhlasu');
    final r = await llm.ask(provider, await _freshKey(), prompt, system: system, model: model, jpegs: jpegs);
    final u = usage;
    _settings['usage'] = {
      'month': _month(DateTime.now()),
      'calls': u.calls + 1,
      'input': u.input + r.inputTokens,
      'cached': u.cached + r.cachedTokens,
      'output': u.output + r.outputTokens,
    };
    // Vyradený model sa nahradil iným, nabudúce sa ide rovno naň.
    setModel(r.model);
    return r.text;
  }

  /// Prečíta fotky obalu. Poskytovateľ, ktorý berie naraz menej fotiek, ich dostane postupne.
  Future<ProductLabel> readLabel(List<Uint8List> jpegs) async {
    var all = const ProductLabel();
    for (var i = 0; i < jpegs.length; i += provider.maxImages) {
      final some = jpegs.skip(i).take(provider.maxImages).toList();
      try {
        all = all.or(parseLabel(await _ask(labelRules, labelPrompt, some)));
      } on FormatException catch (e) {
        final again = '$labelPrompt\nYour previous answer was rejected: ${e.message}. Return the corrected JSON only.';
        try {
          all = all.or(parseLabel(await _ask(labelRules, again, some)));
        } on FormatException catch (e) {
          throw LlmException(LlmFailure.badAnswer, e.message);
        }
      }
    }
    return all;
  }

  /// Odhadne náročnosť a trvanie opísaného pohybu, `null` = v opise žiadny pohyb nie je.
  Future<ActivityEstimate?> estimateActivity(String text) async {
    final prompt = activityPrompt(text);
    try {
      return parseActivity(await _ask(activityRules, prompt, const []));
    } on FormatException catch (e) {
      final again = '$prompt\nYour previous answer was rejected: ${e.message}. Return the corrected JSON only.';
      try {
        return parseActivity(await _ask(activityRules, again, const []));
      } on FormatException catch (e) {
        throw LlmException(LlmFailure.badAnswer, e.message);
      }
    }
  }

  /// Jedlá, ktoré sa práve spracúvajú, a posledná chyba tých, čo čakajú.
  final busy = <String>{};
  final failures = <String, LlmException>{};

  Future<Uint8List> _photo(String path) async {
    try {
      return await File('${dir.path}/$path').readAsBytes();
    } on FileSystemException catch (e) {
      throw LlmException(LlmFailure.photoMissing, e.message);
    }
  }

  final _running = <String, Future<LlmException?>>{};

  /// Pošle čakajúce jedlo modelu, `null` = podarilo sa. Pri chybe jedlo zostane čakať. Kto sa pridá k práve
  /// spracúvanému jedlu, dostane ten istý výsledok.
  Future<LlmException?> analyze(String meal) => _running[meal] ??= _analyze(meal).whenComplete(() {
    _running.remove(meal);
  });

  /// Poskytovateľ s kľúčom a modelom, ktorý odmietol a sám od seba si to nerozmyslí.
  Object? _refused;
  Object get _ai => (provider, model, _key, server);

  Future<LlmException?> _analyze(String meal) async {
    busy.add(meal);
    failures.remove(meal);
    notifyListeners();
    try {
      await db.setMealFailure(meal, null);
      await db.analyzeMeal(meal, ask: _ask, readPhoto: _photo);
      _refused = null;
      return null;
    } on LlmException catch (e) {
      if (e.aboutMeal) await db.setMealFailure(meal, e.failure);
      if (!e.aboutMeal && !e.temporary) _refused = _ai;
      return failures[meal] = e;
    } finally {
      busy.remove(meal);
      notifyListeners();
    }
  }

  /// Front jedál uložených bez internetu (J10). Chyba siete, kľúča alebo modelu by čakala aj ostatné.
  Future<void> processWaiting() async {
    if (!_maySend) return;
    for (final id in await db.waitingMeals()) {
      if (!_maySend) return; // Súhlas sa dá odvolať aj počas odosielania.
      final e = await analyze(id);
      if (e != null && !e.aboutMeal) return;
    }
  }

  /// Koľko jedál má zmysel poslať AI bez zásahu používateľa.
  Future<int> mealsForAi() async => !_maySend || _refused == _ai ? 0 : (await db.waitingMeals()).length;

  /// Práca bez obrazovky sa má zahodiť. Jedlá zostanú čakať, nehotová záloha zmizne.
  bool stopped = false;
  void Function()? stopZip;

  void stopWork() {
    stopped = true;
    llm.close();
    stopZip?.call();
  }

  void changed() => notifyListeners();
}

String failureText(LlmException e, LlmProvider provider) => switch (e.failure) {
  LlmFailure.offline when provider == LlmProvider.local => tr(
    'Váš server s AI neodpovedá. Jedlo je uložené, spracuje sa, keď bude dostupný.',
  ),
  LlmFailure.offline => tr('Bez internetu. Jedlo je uložené, spracuje sa po pripojení.'),
  LlmFailure.timeout => tr('AI odpovedala príliš dlho. Jedlo je uložené, skúsi sa znova.'),
  LlmFailure.rateLimited when provider == LlmProvider.chatgpt => tr(
    'Limit vášho ChatGPT je vyčerpaný. Jedlo je uložené, skúsi sa neskôr.',
  ),
  LlmFailure.rateLimited => tr('Vyčerpaný limit poskytovateľa AI. Jedlo je uložené, skúsi sa neskôr.'),
  LlmFailure.server => tr('Poskytovateľ AI má výpadok. Jedlo je uložené, skúsi sa neskôr.'),
  LlmFailure.unauthorized when provider == LlmProvider.chatgpt => tr(
    'Prihlásenie do ChatGPT vypršalo. Jedlo je uložené, prihláste sa znova v nastaveniach AI.',
  ),
  LlmFailure.noPlan => tr('Váš účet ChatGPT nedovoľuje používať predplatné v iných appkách.'),
  LlmFailure.unauthorized => tr('Poskytovateľ odmietol kľúč AI. Skontrolujte ho v nastaveniach.'),
  LlmFailure.modelGone => tr('Zvolený model AI nie je dostupný. Vyberte iný v nastaveniach.'),
  LlmFailure.rejected => tr('Poskytovateľ AI požiadavku odmietol: {0}', [e.detail]),
  LlmFailure.badAnswer => tr('AI jedlo nerozpoznala. Skúste to znova alebo ho zapíšte ručne.'),
  LlmFailure.photoMissing => tr('Fotka jedla sa nedá prečítať. Zapíšte ho ručne.'),
};
