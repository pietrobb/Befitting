import 'db/tables.dart';
import 'food_table.dart';
import 'i18n.dart';

/// Text bez diakritiky a veľkých písmen.
String plain(String s) {
  final out = StringBuffer();
  for (final c in s.toLowerCase().split('')) {
    final i = _accented.indexOf(c);
    // Samostatné znamienka: niektoré klávesnice a „İ“ píšu písmeno a mäkčeň zvlášť.
    if (i >= 0 || !_marks.hasMatch(c)) out.write(i < 0 ? c : _bare[i]);
  }
  return out.toString();
}

final _marks = RegExp('[\u0300-\u036f]');

/// Písmená s diakritikou vo všetkých jazykoch appky a pod nimi tie isté bez nej.
const _accented = 'áäàâãåąăčçćďđéěèêëęğíìîïıĺľłňñńóôöòõőøŕřšśşșťţțúůüùûűýžźżάέήίϊΐόύϋΰώёґї';
const _bare = 'aaaaaaaacccddeeeeeegiiiiilllnnnooooooorrsssstttuuuuuuyzzzαεηιιιουυυωегі';

const _titles = {
  FoodGroup.sweets: 'Sladké',
  FoodGroup.nuts: 'Orechy a semienka',
  FoodGroup.cheese: 'Syr',
  FoodGroup.bread: 'Pečivo',
  FoodGroup.fats: 'Olej, maslo a iné tuky',
  FoodGroup.meat: 'Mäso a údeniny',
  FoodGroup.fish: 'Ryby a morské plody',
};

/// Prvý vzor, ktorý sedí, vyhráva. Prídavné mená na -ový v názve už nie sú, pozri [_byName].
final _patterns = [
  (
    FoodGroup.fish,
    r'\b(ryb|losos|tresk|tresci|tuniak|tunak|pstruh|sardin|makrel|sled|kapor|kapr|zubac|hejk|pangas|sprot|ancov|'
        r'zavinac|krevet|kalamar|slavk|musl[ei]|krab)',
  ),
  (FoodGroup.fats, r'\b(olej|masl(o|a|e|om|u)\b|mast(i|ou)?\b|sadl|margar|majon|dresing|tatark|tatarska omack)'),
  (
    FoodGroup.sweets,
    r'(?<!\bslan[yae] )\b(kolac|tort(a|y|u|e|ou|ick\w*)\b|cokolad|keks|susien|zakus|zmrzlin|cukor|cukr|sisk|bucht|'
        r'strudl|zavin|medovn|dzem|nutella|babovk|lineck|pernik|puding|croissant|vafl|oblatk|marcipan|horalk|tycink|'
        r'bonbon|dezert|med\b)',
  ),
  (FoodGroup.nuts, r'\b(orech|oriesk|mandl|arasid|kesu|pistaci|semiack|semienk|semen|chia|sezam|lan\b)'),
  (
    FoodGroup.cheese,
    r'\b(syr|bryndz|parmez|mozzar|eidam|gouda|cheddar|niva|feta|encian|hermelin|ostiep|parenic|korbacik|mascarpone)',
  ),
  (FoodGroup.bread, r'\b(chlieb|chleb|rozk|rozok|zeml|peciv|bage|toast|loks|pagac|knackebrot|tortill)'),
  (
    FoodGroup.meat,
    r'\b(kura|kurc|kurat|bravc|hovad|telac|maso|sunk|salam|klobas|park|parok|slanin|rezen|morc|kacac|kacic|kack|husac|'
        r'jahnac|divin|jaternic|pecen\b|pecienk|bocik|panenk|pliec|krkovic|rebr|rebier|stehn|kolen)',
  ),
].map((p) => (p.$1, RegExp(p.$2))).toList();

/// Príloha alebo príprava za predložkou: tuniak v oleji je tuniak, pizza so syrom nie je syr.
final _tail = RegExp(r'^(\S.*?)\s+(v|vo|na|s|so|z|zo|bez|od|do|pod)\s.*$');

/// Príchuť alebo pôvod: orechový chlieb je chlieb, ľanový olej je olej.
final _adjective = RegExp(r'\b\w+ov(y|a|e|i|eho|ej|ych|ou|ym|ymi)\b\s*');

/// Mäso sa často volá len prídavným menom, napríklad bravčové karé.
final _animal = RegExp(r'\b(bravc|telac)');

/// Arašidové maslo je z orechov, hoci olej z nich je olej.
final _nutButter = RegExp(r'\b(orech|oriesk|mandl|arasid|kesu|pistaci)\w* (maslo|krem|past)');

FoodGroup? _byName(String name) {
  final whole = plain(name.trim()).replaceFirstMapped(_tail, (m) => m[1]!);
  if (_nutButter.hasMatch(whole)) return FoodGroup.nuts;
  final noun = whole.replaceAll(_adjective, '').trim();
  final n = noun.isEmpty ? whole : noun;
  return _patterns.where((p) => p.$2.hasMatch(n)).firstOrNull?.$1 ?? (_animal.hasMatch(whole) ? FoodGroup.meat : null);
}

/// Skupina podľa názvu, `null` = z názvu sa nedá zistiť.
///
/// Vzory sú slovenské. V inom jazyku sa podľa názvu poznajú len potraviny z tabuľky, ostatným určí skupinu AI
/// alebo databáza výrobkov.
FoodGroup? groupOf(String name) {
  final listed = foodTable.where((f) => f.name == name || tr(f.name) == name).firstOrNull;
  if (listed != null) return _byName(listed.name) ?? FoodGroup.other;
  return I18n.language == 'sk' ? _byName(name) : null;
}

/// Názov, pod ktorým sa potravina ráta medzi zdroje kalórií. Čo do žiadnej skupiny nepatrí, je samo za seba.
String foodGroup(String name, {FoodGroup? group, bool alcohol = false}) {
  if (alcohol) return tr('Alkohol');
  final title = _titles[group ?? groupOf(name)];
  return title == null ? name : tr(title);
}
