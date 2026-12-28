import 'food_table.dart';
import 'i18n.dart';

/// Text bez diakritiky a veľkých písmen.
String plain(String s) {
  const from = 'áäčďéěíĺľňóôöŕřšťúůüýž';
  const to = 'aacdeeillnooorrstuuuyz';
  return s.toLowerCase().split('').map((c) {
    final i = from.indexOf(c);
    return i < 0 ? c : to[i];
  }).join();
}

/// Poradie rozhoduje: maslové sušienky sú sladké, nie tuk.
final _groups = [
  (
    'Sladké',
    r'\b(kolac|tort|cokolad|keks|susien|zakus|zmrzlin|cukr|cukor|sisk|bucht|strudl|zavin|medovn|dzem|nutella|babovk|'
        r'lineck|pernik|puding|croissant|vafl|oblatk|marcipan|horalk|tycink|bonbon|dezert|med\b)',
  ),
  ('Orechy a semienka', r'\b(orech|oriesk|mandl|arasid|kesu|pistaci|semiack|semienk|lanov|slnecnicove sem|chia)'),
  (
    'Syr',
    r'\b(syr|bryndz|parmez|mozzar|eidam|gouda|cheddar|niva|feta|encian|hermelin|ostiep|parenic|korbacik|mascarpone)',
  ),
  ('Pečivo', r'\b(chlieb|chleb|rozk|rozok|zeml|peciv|bage|toast|loks|pagac|knackebrot|tortill)'),
  ('Olej, maslo a iné tuky', r'\b(olej|masl|mast|sadl|margar|majon|dresing|tatarsk)'),
  (
    'Mäso a údeniny',
    r'\b(kura|kurac|bravc|hovad|telac|maso|sunk|salam|klobas|park|slanin|rezen|morc|kacac|kacic|jahnac|divin|jaternic|pecen)',
  ),
].map((g) => (g.$1, RegExp(g.$2))).toList();

/// Skupina, pod ktorou sa potravina ráta medzi zdroje kalórií. Neznáma je sama za seba.
String foodGroup(String name, {bool alcohol = false}) {
  if (alcohol) return tr('Alkohol');
  // Vzory sú slovenské. V inom jazyku sa zoskupia len potraviny z tabuľky, ostatné sú samy za seba.
  final source = I18n.language == 'sk' ? name : foodTable.where((f) => tr(f.name) == name).firstOrNull?.name;
  if (source == null) return name;
  final n = plain(source);
  final group = _groups.where((g) => g.$2.hasMatch(n)).firstOrNull?.$1;
  return group == null ? name : tr(group);
}
