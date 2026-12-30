/// Jazyky appky: vlastný názov do ponuky a anglický do zadania pre AI.
const languages = {
  'sk': (own: 'Slovenčina', english: 'Slovak'),
  'cs': (own: 'Čeština', english: 'Czech'),
  'en': (own: 'English', english: 'English'),
  'de': (own: 'Deutsch', english: 'German'),
  'fr': (own: 'Français', english: 'French'),
  'es': (own: 'Español', english: 'Spanish'),
  'it': (own: 'Italiano', english: 'Italian'),
  'pt': (own: 'Português', english: 'Portuguese'),
  'nl': (own: 'Nederlands', english: 'Dutch'),
  'pl': (own: 'Polski', english: 'Polish'),
  'hu': (own: 'Magyar', english: 'Hungarian'),
  'uk': (own: 'Українська', english: 'Ukrainian'),
  'ru': (own: 'Русский', english: 'Russian'),
  'ro': (own: 'Română', english: 'Romanian'),
  'bg': (own: 'Български', english: 'Bulgarian'),
  'hr': (own: 'Hrvatski', english: 'Croatian'),
  'sl': (own: 'Slovenščina', english: 'Slovenian'),
  'el': (own: 'Ελληνικά', english: 'Greek'),
  'sv': (own: 'Svenska', english: 'Swedish'),
  'da': (own: 'Dansk', english: 'Danish'),
  'nb': (own: 'Norsk', english: 'Norwegian'),
  'fi': (own: 'Suomi', english: 'Finnish'),
  'tr': (own: 'Türkçe', english: 'Turkish'),
  'zh': (own: '中文', english: 'Simplified Chinese'),
  'ja': (own: '日本語', english: 'Japanese'),
  'ko': (own: '한국어', english: 'Korean'),
};

/// Preklady. Zdrojom je slovenský text v kóde, jazyk k nemu má v súbore svoj preklad.
///
/// Chýbajúci preklad ukáže angličtinu, a ak nie je ani tá, slovenčinu.
abstract final class I18n {
  static String _language = 'sk';
  static Map<String, Object?> _texts = const {}, _english = const {};

  static String get language => _language;

  /// [texts]: slovenský text -> preklad, pri počtoch zoznam tvarov v poradí podľa [pluralForm].
  static void use(String language, Map<String, Object?> texts, {Map<String, Object?> english = const {}}) {
    _language = language;
    _texts = texts;
    _english = english;
  }

  static Object? _find(String key) => _language == 'sk' ? null : _texts[key] ?? _english[key];

  /// Či má zvolený jazyk vlastné znenie textu, nie náhradné anglické.
  static bool knows(String text) => _language == 'sk' || _texts.containsKey(text);

  /// Desatinná čiarka alebo bodka.
  static String get decimal => const {'en', 'ja', 'zh', 'ko', 'hi', 'th'}.contains(_language) ? '.' : ',';
}

/// Preklad textu, `{0}`, `{1}`… nahradia [values].
String tr(String text, [List<Object?> values = const []]) => _fill(I18n._find(text) as String? ?? text, values);

/// Tvar podľa počtu [n], ktorý je v texte ako `{0}`: jedna zastávka, dve zastávky, päť zastávok.
String trCount(int n, String one, String few, String many, [List<Object?> more = const []]) {
  final key = '$one|$few|$many';
  final own = I18n._texts[key], english = I18n._english[key];
  final (forms, language) = switch (I18n._language) {
    'sk' => ([one, few, many], 'sk'),
    final l when own is List => (own, l),
    _ when english is List => (english, 'en'),
    _ => ([one, few, many], 'sk'),
  };
  final form = pluralForm(language, n);
  return _fill(forms[form < forms.length ? form : forms.length - 1] as String, [n, ...more]);
}

/// Deň a mesiac v poradí, na aké je jazyk zvyknutý.
String dayMonth(DateTime d) => tr('{0}. {1}.', [d.day, d.month]);
String fullDate(DateTime d) => tr('{0}. {1}. {2}', [d.day, d.month, d.year]);

/// Dátum, pri ktorom sa rok [now] nepíše.
String shortDate(DateTime d, DateTime now) => d.year == now.year ? dayMonth(d) : fullDate(d);

String _fill(String text, List<Object?> values) => values.isEmpty
    ? text
    : text.replaceAllMapped(RegExp(r'\{(\d)\}'), (m) {
        final i = int.parse(m[1]!);
        return i < values.length ? '${values[i]}' : m[0]!;
      });

/// Poradie tvaru pre celé číslo podľa pravidiel Unicode CLDR.
int pluralForm(String language, int n) {
  final ones = n % 10, tens = n % 100;
  return switch (language) {
    'sk' || 'cs' => n == 1 ? 0 : (n >= 2 && n <= 4 ? 1 : 2),
    'pl' => n == 1 ? 0 : (ones >= 2 && ones <= 4 && (tens < 12 || tens > 14) ? 1 : 2),
    'ru' ||
    'uk' ||
    'hr' ||
    'sr' => ones == 1 && tens != 11 ? 0 : (ones >= 2 && ones <= 4 && (tens < 12 || tens > 14) ? 1 : 2),
    'sl' => tens == 1 ? 0 : (tens == 2 ? 1 : (tens == 3 || tens == 4 ? 2 : 3)),
    'ro' => n == 1 ? 0 : (n == 0 || (tens >= 1 && tens <= 19) ? 1 : 2),
    'fr' || 'pt' => n < 2 ? 0 : 1,
    'ja' || 'zh' || 'ko' || 'id' || 'vi' || 'th' || 'hu' || 'tr' => 0,
    _ => n == 1 ? 0 : 1,
  };
}
