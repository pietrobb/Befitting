# Befitting: špecifikácia aplikácie na jedlo a pohyb

Dec 27, 2026 · @Peter Bezemek

Befitting je osobný denník jedla a pohybu, ktorý z príjmu a zmeny váhy vypočíta skutočnú dennú spotrebu. Beží na Androide a iPhone, dáta drží v telefóne a zdrojový kód je otvorený. Názov je pracovný.

## Cieľ a zásady

Appka má odpovedať na jednu otázku: prečo sa váha hýbe alebo stojí. Všetko ostatné tomu slúži.

- **Jedlo do 20 sekúnd.** Nadiktovaný text alebo fotka, jedno potvrdenie, hotovo.
- **Pohyb bez ťukania.** Chôdza sa rozpozná a zaznamená sama, aj so stúpaním.
- **Každé číslo má pôvod.** Pri každej hodnote je vidieť, či je z obalu, z databázy, z odhadu AI alebo zadaná ručne.
- **Meranie má prednosť pred odhadom.** Cieľ sa upravuje podľa skutočnej spotreby. Zaznamenaný pohyb ho zvýši len o to, čo je nad bežným pohybom, ktorý v ňom už je.
- **Dáta patria používateľovi.** Žiadny účet, reklamy ani analytika. Všetko sa dá exportovať.
- **Vecný tón.** Appka ukazuje čísla, nekarhá a nedáva odznaky.

Appka nie je zdravotnícka pomôcka a nestanovuje diagnózy. Pri cieli pod 1 500 kcal u mužov, 1 200 kcal u žien alebo pri tempe nad 1 % hmotnosti týždenne zobrazí upozornenie.

## Android a iPhone

Appka pôjde na oboch systémoch. Jedlo, váha a štatistiky budú rovnaké, automatické sledovanie chôdze bude na iPhone o niečo menej spoľahlivé. Preto ide Android prvý.

| Funkcia | Android | iPhone |
| --- | --- | --- |
| Zápis jedla, AI, štatistiky | plne | plne |
| Počet krokov | Health Connect od Androidu 14, inak senzor krokov | Core Motion a Apple Health |
| Automatický začiatok chôdze | systém ohlási zmenu aktivity a appka spustí záznam | systém appku zobudí až po väčšej zmene polohy, orientačne 500 m |
| Začiatok trasy | zachytený takmer celý | prvé stovky metrov môžu chýbať, doplnia sa z krokov |
| Po násilnom zatvorení appky | záznam obnoví ďalšia udalosť systému, ak výrobca telefónu appku neblokuje | automatické spustenie nie je zaručené |
| Prevýšenie | barometer, ak ho telefón má, a výškový model terénu | barometer a výškový model terénu |
| Distribúcia | APK, F-Droid, prípadne Google Play | App Store alebo TestFlight, treba platený vývojársky účet Apple a Mac na zostavenie |

Na iPhone preto bude vždy aj veľké tlačidlo „Idem von“, ktoré spustí presný záznam od prvého kroku.

Podklady: [spúšťanie služieb na pozadí v Androide](https://developer.android.com/develop/background-work/services/fgs/restrictions-bg-start), [kroky v Health Connect](https://developer.android.com/health-and-fitness/health-connect/features/steps), [poloha na pozadí v iOS](https://developer.apple.com/library/mac/documentation/UserExperience/Conceptual/LocationAwarenessPG/CoreLocation/CoreLocation.html).

## Rozsah verzií

Verzia 1.0 obsahuje všetko, čo treba na výpočet skutočnej spotreby. Zvyšok počká.

| Oblasť | Verzia 1.0 | Neskôr | Nebude |
| --- | --- | --- | --- |
| Jedlo | text, fotky, čiarový kód, vlastné recepty, obľúbené, alkohol | plánovanie jedál, nákupný zoznam | hodnotenie jedál ako „dobré“ a „zlé“ |
| Telo | váha, pás, poznámka k spánku a pocitu | tlak, pulz, fotky postavy | diagnózy a liečebné odporúčania |
| Štatistiky | týždenné priemery, trend, skutočná spotreba | porovnanie období, správa v PDF | predpovede bez rozsahu neistoty |
| Dáta | export, import z Google Fit a Chompassu, šifrovaná záloha | synchronizácia medzi zariadeniami cez WebDAV | vlastný cloud a účty |
| Jazyky | slovenčina, angličtina | čeština, nemčina |  |

## Jedlo

Používateľ povie alebo odfotí, čo zjedol, appka to rozloží na položky a on ich potvrdí.

1. Vstup: text, hlas, 1 až 6 fotiek, čiarový kód alebo zdieľanie z inej appky (VoiceJar, WhatsApp).
2. AI vráti položky s gramami. Jednotkové hodnoty sa hľadajú v poradí: obal na fotke, vlastné potraviny, Open Food Facts, vstavaná tabuľka základných potravín (USDA FoodData Central), odhad AI.
3. Obrazovka potvrdenia ukáže položky, súčet a pôvod každého čísla.
4. Po potvrdení sa záznam uloží aj s hodnotami platnými v tej chvíli.

### Požiadavky

- **J1 Voľný text.** Jedna správa môže obsahovať viac jedál, čas aj dátum. „Päť gramov ľanového, päť chia a dvadsať slnečnicových“ sú tri položky.
- **J2 Fotky.** Appka rozlíši obal s tabuľkou od taniera. Hodnoty z obalu majú prednosť. Gramy z fotky taniera sú vždy označené ako odhad.
- **J3 Varenie v hrnci.** Recept má suroviny a hmotnosť hotového jedla. Porcia sa ráta podľa odvážených gramov. Suroviny sa zapíšu ako bežné jedlo a voľba „Uvarené v hrnci“ z nich spraví recept; nové varenie s rovnakým názvom recept nahradí, zapísané jedlá sa nezmenia.
- **J4 Surové a varené.** Pri mäse, ryži, cestovine a strukovinách sa ukladá stav, v akom sa jedlo vážilo.
- **J5 Zabudnutý tuk.** Ak text hovorí o pečení, vyprážaní alebo šaláte a tuk chýba, appka sa spýta jednou otázkou.
- **J6 Chýbajúce gramy.** Ponúkne typickú porciu a tri rýchle veľkosti. Neurčitosť sa premietne do rozsahu.
- **J7 Alkohol.** Zadáva sa v decilitroch a percentách. Appka ráta kalórie aj gramy čistého alkoholu a ukazuje súčet od pondelka. Sacharidy nápoja sú predvyplnené podľa druhu a dajú sa zmeniť.
- **J8 Opakovanie.** Obľúbené jedlá, „to isté ako včera“ a kópia celého dňa. Skopírované jedlo, ktoré má podľa hodín ešte len prísť, čaká na potvrdenie.
- **J9 Oprava.** Každý záznam sa dá kedykoľvek zmeniť. Z jedla sa položka odoberie košom v jej riadku, aj po potvrdení, a dá sa hneď vrátiť. Pôvodná verzia zostane v histórii.
- **J10 Bez internetu.** Vstup sa uloží do frontu a spracuje neskôr. Deň je dovtedy označený ako neúplný.
- **J11 Uzavretý deň.** Používateľ večer potvrdí, že zapísal všetko. Dnešok sa dá uzavrieť od 18:00, alebo skôr, ak je na skôr nastavená pripomienka; starší deň kedykoľvek. Skončený deň, v ktorom je zapísané jedlo, sa uzavrie sám; deň sa mení o 4:00. Deň bez jedla sám uzavretý nie je a znova otvorený deň zostane otvorený. Uzavretie nič nezamyká, jedlo sa dá doplniť aj potom. Len uzavreté dni bez nepotvrdeného jedla vstupujú do výpočtu spotreby.
- **J15 Poznámka ku dňu.** Spánok, nálada a pár slov, všetko nepovinné. Nemenia energiu ani uzavretie dňa, AI ich nedostane a sú v zálohe aj v tabuľke dní.
- **J13 Čiarový kód.** Najprv sa hľadá medzi výrobkami uloženými v telefóne, potom v Open Food Facts. Pri známom balení stačí ťuknúť na celé alebo polovicu. Ak výrobok chýba alebo o ňom databáza nevie kalórie či hlavnú živinu, AI prečíta fotky obalu (alebo sa hodnoty opíšu), používateľ ich skontroluje a nabudúce sa použijú; chýbajúci údaj sa nikdy nenahradí nulou. Ak to používateľ pri výrobku zapne, údaje aj fotky obalu sa pod jeho účtom pošlú do Open Food Facts; údaje od iných sa neprepíšu a bez internetu to počká. V Potravinách a receptoch sa výrobok dá pridať aj bez zapísania jedla a poslať sa dá aj potravina zadaná skôr ručne; nuly z nej sa nepredvyplnia, lebo môžu znamenať nevyplnené pole. Kódy, ktoré si tlačí predajňa na vážený tovar (začínajú na 2, 02 alebo 04), sa nehľadajú.
- **J14 Zdieľanie.** Text a najviac 6 fotiek z inej appky predvyplnia obrazovku Pridať. Bez potvrdenia sa nič neuloží.
- **J12 Vláknina.** Sacharidy sa ukladajú bez vlákniny, ako na európskych obaloch. Zdroje, ktoré ju zahŕňajú, sa prepočítajú.

## Váha

- **V1 Denná otázka.** Pri prvom otvorení dňa sa appka opýta na váhu, kým dnešná chýba. Otázka sa dá na dnes odmietnuť alebo natrvalo vypnúť, napríklad keď používateľ sleduje len výdaj. V nastaveniach sa dá znova zapnúť.
- **V2 Zápis.** Váha sa upravuje po 0,1 kg alebo sa napíše. Druhý zápis v ten istý deň je oprava prvého. Vedľa nej je týždenný priemer.
- **V3 Pás.** Meria sa dobrovoľne, appka sa naň nepýta.
- **V4 Prehľad.** Z obrazovky váženia aj z profilu sa otvorí zoznam všetkých meraní po dňoch. Opraviť alebo zmazať sa dajú merania za posledných 7 dní, staršie sú len na pozretie.

## Pohyb

Telefón rozpozná chôdzu sám, zaznamená trasu aj stúpanie a po návrate záznam uzavrie.

![Diagram: GPS beží len počas chôdze, nie celý deň (stavy sledovania pohybu)](images/chart-841b474f776e6bb4.png)

+ Pokoj · GPS vypnuté
+ Možná chôdza · krátke overenie
+ Záznam (highlighted) · GPS a barometer
+ Pauza · GPS vypnuté
+ Uložená trasa · výpočet energie
+ Pokoj → Možná chôdza: systém hlási chôdzu
+ Možná chôdza → Záznam: 2 min alebo 100 m
+ Záznam → Pauza: 5 min bez pohybu
+ Možná chôdza → Pokoj: planý poplach
+ Pauza → Záznam: znova kráča
+ Pauza → Uložená trasa: 10 min bez pohybu
+ Uložená trasa → Pokoj: čaká na ďalší pohyb

Tlačidlo „Idem von“ sa opýta, ako sa ide, preskočí overenie a spustí záznam hneď.

### Požiadavky

- **P1 Rozpoznanie.** Chôdza a beh sa zaznamenávajú automaticky. Jazda autom, autobusom a na bicykli sa automaticky nezaznamenáva. Bicykel, kolobežku, korčule a iný pohyb na vlastný pohon možno zvoliť po ťuknutí na „Idem von“; pohyb sa vtedy pozná z GPS namiesto krokov a energia sa odhadne pre jazdu bez motora.
- **P2 Hustota bodov.** GPS každých 5 sekúnd alebo 10 metrov. Body s presnosťou horšou ako 30 m sa nepoužijú na vzdialenosť.
- **P3 Stúpanie.** Barometer počas celého záznamu, výškový model ako kontrola a náhrada.
- **P4 Známe trasy.** Po treťom podobnom prechode appka ponúkne pomenovanie trasy. Potom ukáže jej priemerné stúpanie, čas a energiu. Rovnaká je trasa s dĺžkou v rozmedzí 15 %, ak aspoň 85 % každej z nich leží asi do 40 m od druhej, bez ohľadu na smer. Porovnanie s predošlými prechodmi sa ukáže už od druhého.
- **P5 Prežitie.** Po reštarte telefónu sa sledovanie obnoví. Rozbehnutý záznam sa priebežne ukladá, takže pád appky stratí najviac 30 sekúnd.
- **P6 Viditeľný stav.** Obrazovka Dnes ukazuje, či sledovanie beží, čaká, alebo ho zastavil systém, a ponúkne opravu.
- **P7 Úspora batérie.** Sprievodca nastavením výnimky pre telefóny Sony, Samsung a Xiaomi.
- **P8 Spotreba.** Cieľ je najviac 5 % batérie za hodinu záznamu a 2 % za deň v pokoji. Hodnoty sa overia v prvej etape.
- **P9 Úpravy.** Trasa sa dá orezať, rozdeliť, zmazať alebo pridať ručne. Orezanie aj rozdelenie sa len pripíše k záznamu, pôvodné body zostanú a dá sa vrátiť. Ručný zápis má trvanie a nepovinnú dĺžku a stúpanie; body a energia sú z nich odhad, bez dĺžky sa ráta len čas.
- **P10 Kroky.** Denný počet krokov sa berie zo systému a nikdy sa nespočíta dvakrát. Kroky telefónu a Health Connect sa nesčítajú, platí vyššie číslo.
- **P16 Health Connect.** Vypnutý, kým ho používateľ nezapne v menu a v otázke systému nepovolí jednotlivé druhy údajov. Appka len číta, pri otvorení, najviac 29 dní dozadu: kroky, prvú váhu dňa, tep a spánok. Vlastná váha má v ten deň prednosť a zmazané prevzaté meranie sa nevráti. Noc patrí dňu, v ktorom sa človek zobudil. Kroky, tep ani spánok nemenia energiu dňa. Pri vypnutí sa prevzaté údaje dajú zmazať.
- **P11 Mapa.** Podklad z OpenStreetMap s uvedením zdroja. Bez internetu sa trasa zobrazí aj bez podkladu. Pod mapou sú štatistiky celého dňa alebo vybranej trasy; trasa sa vyberá ťuknutím na jej čiaru alebo na čas začiatku. Vybraná trasa je na mape sama. Obrazovka Pohyb kreslí vždy len jednu trasu dňa, na začiatku poslednú, medzi ostatnými sa prepína časom začiatku.
- **P12 Pohyb doma.** Ak sa používateľ počas záznamu nevzdiali aspoň 50 m od miesta, kde začal, trasa sa neuloží. Zapíše sa len čas a kroky ako „pohyb doma“, bez vzdialenosti, stúpania a energie. Vzdialenosť od začiatku sa posudzuje len z bodov s presnosťou do 30 m, aby skákanie GPS v budove nevyrobilo prechádzku. Záznam spustený tlačidlom „Idem von“ sa pred zahodením trasy opýta.
- **P13 Cieľ a súčty.** Obrazovka Pohyb ukazuje body za námahu od pondelka oproti cieľu 150 a kilometre pešo za jedno zvolené obdobie: týždeň, mesiac alebo rok. Naraz svieti len jedno obdobie. Pri trase je hlavný čas v pohybe, celkový čas je menším písmom. Každá sekunda záznamu patrí práve na jedno miesto: pomaly + chôdza + beh = čas v pohybe a s časom státia dá celkový čas. Časy sú na sekundy. Pred prvou polohou z GPS a po poslednej rozhodujú kroky; bez krokomera a na kolesách je to samostatný čas „bez GPS“.
- **P14 Dni.** Základom obrazovky Pohyb je deň: súčet, jeho trasy a kroky. Medzi dňami sa prechádza šípkami, potiahnutím, z kalendára alebo ťuknutím na deň v týždennom cieli. Prezeraný deň je spoločný s obrazovkou Jedlo a jedlo pridané pri staršom dni patrí jemu. Ťuknutie na otvorenú záložku vráti na dnešok. Zoznam všetkých trás je po mesiacoch.
- **P15 Podrobnosti trasy.** Stúpanie, klesanie, energia, kroky, body, najvyššia a priemerná rýchlosť, čas státia, počet zastávok, výškový profil a čas každého kilometra s rozdielom výšky.

## Výpočty

Všetky vzorce sú v jednom module bez závislosti na obrazovkách a každý má jednotkové testy.

### Energia chôdze a behu so stúpaním

Trasa sa rozdelí na úseky po 20 až 50 m. Každý úsek má dĺžku *d* v metroch po svahu, teda preponu z vodorovnej dĺžky a prevýšenia, a sklon *i* (prevýšenie delené vodorovnou dĺžkou), orezaný na rozsah −0,45 až 0,45. Hmotnosť *m* je v kilogramoch.

```latex
E_{kcal} = \frac{m}{4184} \sum_k d_k \, \big((1 - r_k)\,C_w(i_k) + r_k\,C_r(i_k)\big)
```

```latex
C_w(i) = 280.5\,i^5 - 58.7\,i^4 - 76.8\,i^3 + 51.9\,i^2 + 19.6\,i + 2.5
```

```latex
C_r(i) = 155.4\,i^5 - 30.4\,i^4 - 43.3\,i^3 + 46.3\,i^2 + 19.5\,i + 3.6
```

*C_w* platí pre chôdzu, *C_r* pre beh a *r* je časť úseku, ktorá sa bežala. Beh je od 7,5 km/h alebo od 140 krokov za minútu. Zobrazená vzdialenosť trasy je súčet dĺžok *d*.

Vzorce pochádzajú z [meraní Minettiho a kol. (2002)](https://iris.unibs.it/retrieve/ddc633e4-3c03-4e2e-e053-3705fe0a4c80/Minetti%20JAP%202002.pdf). Výsledok je energia navyše oproti pokoju, preto sa dá pripočítať k pokojovej spotrebe. Merali sa bežci na páse, na lesnej ceste bude skutočnosť zrejme vyššia.

Príklad chôdze pre 100 kg a 5 km:

| Trasa | Energia |
| --- | --- |
| Rovina | 299 kcal |
| 200 m hore a 200 m dole, sklon 8 % | 338 kcal |
| 200 m hore a 200 m dole, sklon 15 %, zvyšok rovina | 371 kcal |

Pri okruhu cesta dole časť stúpania vráti, preto je rozdiel oproti rovine menší, než sa zdá v nohách.

### Energia na kolesách

Platí pre jazdu bez motora, tiež navyše oproti pokoju. Státie nič nestojí a z kopca bez šliapania je to nula.

- **Bicykel:** práca na prekonanie valenia, vzduchu a svahu podľa [Martina a kol. (1998)](https://pubmed.ncbi.nlm.nih.gov/28121252/), energia tela podľa rovnice ACSM pre bicyklovanie. Vzpriamený jazdec s plochou 0,51 m² a súčiniteľom odporu 1,1, bicykel 18 kg, valivý odpor 0,006. Športový bicykel a zohnutý jazdec spália menej.
- **Kolobežka:** meranie [Kijima a kol. (2007)](https://pubmed.ncbi.nlm.nih.gov/17704628/), nad 15 km/h sa už nezvyšuje. Svah pridá prácu proti gravitácii.
- **Korčule:** [Compendium of Physical Activities 2024](https://pacompendium.com/sports/) podľa rýchlosti, svah ako pri kolobežke.
- **Iný pohyb:** hrubý odhad podľa času, 4 MET.

Príklad po rovine za pol hodiny, 80 kg: bicykel 20 km/h 185 kcal.

### Body za námahu

Body sa rátajú po minútach pohybu, státie sa vynechá. Intenzita je 1 MET plus energia chôdze a behu podľa vzorcov vyššie na kilogram za minútu, delená 69,7 J. Váhu preto netreba poznať.

| Pohyb | Body za minútu |
| --- | --- |
| pod 3 MET | 0 |
| 3 až 6 MET, napríklad svižná chôdza | 1 |
| od 6 MET, napríklad beh alebo strmý kopec aj pomaly | 2 |
| bicykel, kolobežka, korčule, iné | 1 |

Kým GPS nemá polohu a pri pohybe bez trasy rozhodujú kroky: od 100 za minútu 1 bod, od 130 za minútu 2 body. Týždenný cieľ 150 vychádza z odporúčania Svetovej zdravotníckej organizácie pre dospelých: aspoň 150 minút stredne náročného pohybu, náročný sa ráta dvakrát. Je to odhad, nie meranie tepu.

### Prevýšenie z barometra

```latex
h = 44330 \left(1 - \left(\frac{p}{p_0}\right)^{0.1903}\right)
```

- Tlak sa číta raz za sekundu a vyhladí mediánom z 30 sekúnd. Kratšie okno nestačí: vo vrecku a vo vetre tlak skáče a vyrába kopce.
- Stúpanie sa pripočíta až po zmene aspoň 2 m, aby šum nevyrábal kopce.
- Zmena počasia sa opraví podľa výškového modelu na začiatku a konci trasy.
- Bez barometra sa berie výška z modelu terénu. Samotná výška z GPS sa nepoužíva.

### Skutočná denná spotreba

```latex
TDEE = \overline{P} - 7700 \cdot b
```

*P* je priemerný príjem v kcal za deň a *b* je sklon regresnej priamky váhy v kg za deň. Príklad: príjem 2 350 kcal a pokles 0,05 kg denne dajú 2 735 kcal. Hodnota 7 700 kcal na kilogram je zaužívané priblíženie.

Presnosť závisí hlavne od počtu dní. Pri bežnom dennom kolísaní váhy 0,7 kg:

| Dní s vážením | Neistota spotreby |
| --- | --- |
| 14 | ± 357 kcal |
| 21 | ± 194 kcal |
| 28 | ± 126 kcal |
| 42 | ± 69 kcal |

Ide o jednu štandardnú odchýlku a denné výkyvy sa považujú za nezávislé. Chyby v zápise jedla sú navyše.

- Do 14 dní appka spotrebu nezobrazí. Od 14 dní ju označí ako hrubú, od 28 ako použiteľnú.
- Potrebuje aspoň 80 % uzavretých dní a 10 vážení.
- Prvých 7 dní po väčšej zmene stravy sa dá vynechať, lebo vtedy ubúda najmä voda.
- Výsledok sa vždy ukáže ako rozsah.

### Ostatné

- **Počiatočný odhad:** pokojová spotreba podľa Mifflina a St Jeora krát koeficient aktivity. Po 28 dňoch ho nahradí meranie.
- **Dátum cieľovej váhy:** z denného cieľa a spotreby, 7 700 kcal na kilogram. Spotreba klesá o 10 kcal krát koeficient aktivity s každým kilogramom, preto sa chudnutie spomaľuje a malý deficit sa môže zastaviť nad cieľom. Appka ponúka tempo 0,25 %, 0,5 % (odporúčané) a 0,75 % hmotnosti týždenne, nikdy pod hranicou 1 500 a 1 200 kcal ani k podváhe (BMI pod 18,5).
- **Energia dňa:** pokojová spotreba + bežné fungovanie + energia zaznamenaného pohybu = výdaj celého dňa; výdaj mínus zjedené je vychádzajúci deficit. Všetko vychádza z jednej bežnej dennej spotreby: zmeranej, dovtedy odhadnutej ako pokojová spotreba krát koeficient aktivity. Karta povie, ktorá to je. Bežné fungovanie je bežná spotreba mínus pokojová a mínus pohyb, ktorý v nej už je, aby sa chôdza nerátala dvakrát: v zmeranej je to priemer zaznamenaného pohybu za to obdobie, v odhadnutej časť koeficientu nad 1,2. Pri voľbách „som veľa na nohách“ a „fyzicky pracujem“ výdaj neklesne ani v deň bez zaznamenanej chôdze, zvýši ho len to, čo je navyše. Nastavený deficit je bežná denná spotreba mínus denný cieľ. Bez zapísaného jedla sa deficit dňa neukáže.
- **Cieľ dňa:** denný cieľ + zaznamenaný pohyb nad bežný, aby pri väčšom výdaji zostal nastavený deficit. Bežný pohyb je pri zmeranej spotrebe jeho priemer za to isté obdobie, pri odhade 0,175-násobok pokojovej spotreby pri voľbe „denne sa prejdem“, inak nula. Pod denný cieľ sa neklesá ani v deň bez pohybu. To isté číslo ukazuje obrazovka Jedlo aj widget.
- **Trend váhy:** kĺzavý 7-dňový priemer.
- **Alkohol:** gramy = mililitre × percentá ÷ 100 × 0,789. Energia = gramy × 7 kcal plus zvyškový cukor × 4 kcal. Tri decilitre 12,5 % vína majú 29,6 g alkoholu a 207 kcal len z neho.
- **Kontrola makier:** 4 × bielkoviny + 4 × sacharidy + 9 × tuky + 2 × vláknina + 7 × alkohol. Odchýlka nad 10 % od uvedených kalórií označí položku na kontrolu.

## Obrazovky a štatistiky

Appka má šesť obrazoviek a tlačidlo Pridať dostupné odvšadiaľ. Spodné menu má poradie Pohyb, Jedlo, Pridať jedlo, Štatistiky a appka sa otvára na Pohybe.

| Obrazovka | Čo ukazuje | Hlavná akcia |
| --- | --- | --- |
| Jedlo | deň: príjem oproti cieľu, bielkoviny, energia dňa s deficitom, zoznam jedál, varovanie, ak sledovanie pohybu nefunguje | pridať jedlo, uzavrieť deň |
| Pohyb | automatická chôdza a beh, trasa, prevýšenie, kroky, ručný zápis cvičenia | bicykel, hodinky, tepová frekvencia | sociálna sieť a rebríčky |
| Potvrdenie jedla | položky, gramy, pôvod hodnôt, súčet, otázka na chýbajúci tuk | potvrdiť alebo opraviť |
| Pohyb | deň: tvar trás, súčet, zoznam trás, týždenný cieľ po dňoch | Idem von |
| Mapa a podrobnosti | mapa dňa, prepínanie medzi trasami, výškový profil, čas po kilometroch, známe trasy | orezať, zmazať |
| Štatistiky | grafy za posledných 7, 28 alebo 364 dní, skutočná spotreba z najviac 6 týždňov | zmeniť obdobie |
| Menu s tromi bodkami | moje údaje a ciele, potraviny a recepty, AI a kľúč, sledovanie pohybu, dáta a zálohy | opraviť staré meranie, zálohovať, obnoviť, exportovať, zmazať všetko |

### Grafy

| Graf | Na čo odpovedá |
| --- | --- |
| Váha: denné body a 7-dňový priemer | Ide trend dole, alebo je to len voda? |
| Pás po týždňoch | Mizne tuk, aj keď váha stojí? |
| Príjem po dňoch s priemerom | Ktoré dni sa vymykajú? |
| Príjem podľa častí dňa | Láme sa to večer? |
| Alkohol v gramoch za týždeň a jeho kalórie | Koľko z príjmu je z neho? |
| Najväčšie zdroje kalórií za 30 dní | Kde sa skrýva olej, syr a sladké? |
| Skutočná spotreba s rozsahom | Koľko naozaj spálim? |
| Kilometre a stúpanie po týždňoch | Hýbem sa rovnako ako minulý mesiac? |

### Prečo sa váha hýbe alebo stojí

Vysvetlenie je v Štatistikách a vždy za posledné štyri týždne. Treba 14 dní a 10 vážení, posledné najviac týždeň staré.

- **Trend:** priamka cez všetky váženia. Váha klesá alebo rastie, len ak je zmena väčšia než dve štandardné odchýlky, inak stojí.
- **Príjem a výdaj:** priemer uzavretých dní, spotreba z váhy a prekročenie cieľa od 100 kcal. Treba 80 % uzavretých dní.
- **Vzorec:** ak čaká o viac než 10 % (a dve odchýlky) vyššiu spotrebu, než vyšla. Appka uvedie obe príčiny, chýbajúci zápis aj nižšiu spotrebu, a nerozhoduje medzi nimi.
- **Neúplné dni:** neuzavreté od 10 % a uzavreté s menej než polovicou bežného príjmu.
- **Soľ:** tri dni pred posledným vážením proti dňom pred nimi, od 2 g a 30 % viac. Ráta sa len deň, v ktorom je soľ známa aspoň pri 80 % kalórií. Neznáma soľ nie je nula.
- **Alkohol** od 50 kcal denne, **zaznamenaný pohyb** pri zmene od 50 kcal a 25 % medzi polovicami obdobia, **pás** pri zmenšení od 1 cm, keď váha neklesla.
- Na čo údaje nestačia, je vypísané zvlášť. Koľko z váhy je voda, appka neodhaduje.

### Týždenný prehľad a návrh cieľa

- Porovnáva skončený týždeň alebo štyri týždne (od pondelka) s rovnako dlhým obdobím pred nimi. Chýbajúci údaj je „bez údajov“, nie nula.
- Rozdiel priemernej váhy menší než dve štandardné odchýlky označí ako bežné kolísanie.
- Cieľ navrhuje len zo spotreby zmeranej aspoň z 28 dní a len pri chudnutí na zdravú váhu. Doterajší cieľ je v poriadku medzi 0,25 a 0,75 % hmotnosti týždenne, inak navrhne 0,5 %, a ak by to bolo pod bezpečnou hranicou, 0,25 %.
- Rozdiel menší než 100 kcal alebo než presnosť merania nie je dôvod na zmenu. Cieľ zmení až používateľ ťuknutím a dá sa vrátiť.

### Ovládanie

- Widget na ploche: Pridať jedlo, Idem von, dnešný súčet. Po zväčšení na výšku aj prvé tri obľúbené jedlá.
- Najviac dve pripomienky denne, všetky vypínateľné: ranné váženie a večer uzavretie dňa alebo nepotvrdené jedlá. Váženie a uzavretie sú na začiatku vypnuté, nepotvrdené jedlá zapnuté na 20:00. Pri zapnutom uzavretí dňa ich ohlási ono vo svojom čase. Splnená pripomienka sa neukáže.
- Tmavý režim, veľké písmo, čítačka obrazovky. Farba nikdy nie je jediný nosič informácie.
- Prekročenie cieľa sa zobrazí neutrálne, bez červenej.

### Hlasy appky

Appka hovorí vecne, alebo hlasom jednej z postáv: britského komorníka so suchým humorom, unaveného akčného hrdinu, krčmára z pohraničia alebo kazateľa z hôr. Tón si používateľ vyberie pri prvom spustení a kedykoľvek ho zmení. Vyberie si aj oslovenie: sir, madam alebo žiadne.

| Situácia | Angličtina | Slovenčina |
| --- | --- | --- |
| Ranné váženie | Shall we step on it, sir? | Ráčite sa postaviť na váhu? |
| Uložená prechádzka | A most befitting walk. 5.2 km, uphill. | Nanajvýš náležitá prechádzka. 5,2 km, do kopca. |
| Chýba tuk v zázname | One suspects the olive oil. | Dovolím si upozorniť na olivový olej. |
| Tretí koláč | A third slice. Noted with admiration. | Tretí kúsok. Zapisujem s obdivom. |
| Pohyb doma | Twelve minutes around the drawing room. | Dvanásť minút okolo salónu. |
| Uzavretý deň | The day is closed. The kitchen likewise. | Deň je uzavretý. Kuchyňa taktiež. |
| Splnený týždeň | Fit happens, sir. | Fit happens, pane. |
| Systém vypol sledovanie | The telephone has dismissed me. Might one be reinstated? | Telefón ma prepustil. Ráčite ma vziať späť? |
| Mesačný prehľad najväčších zdrojov kalórií | Shall I release the hounds? | Mám na to pustiť psy? |

Pravidlá:

- Terčom vtipu je jedlo, kopec, telefón alebo komorník sám. Nikdy nie telo, váha ani vzhľad používateľa.
- Číslo a hlavná akcia sú vždy viditeľné aj bez vtipu.
- Zdravotné upozornenia, príliš nízky príjem, alkohol, strata a mazanie dát sú vždy vo vecnom tóne.
- Najviac jedna hláška na obrazovke a tá istá sa nezopakuje skôr než po 14 dňoch.
- Hlášky sú pôvodné, bez citátov z filmov, a sú v textovom súbore. Za behu ich nevytvára AI. Verzia 1.0 má komorníka s aspoň 60 hláškami v každom jazyku, ďalšie postavy prídu postupne.
- Každý jazyk má vlastné hlášky. Slovné hry sa neprekladajú doslova.

#### Komorníkova minulosť

Komorník kedysi slúžil v menej váženom dome v londýnskom East Ende. Občas to z neho vykĺzne.

| Situácia | Angličtina | Slovenčina |
| --- | --- | --- |
| Doplnený olej | The oil talked. Eighty-eight calories. It took one spoon. | Olej prehovoril. Osemdesiatosem kalórií. Stačila jedna lyžica. |
| Chýbajú gramy syra | The cheese says it was never there. I have a witness. | Syr tvrdí, že tam nebol. Mám svedka. |
| „Trochu“ masla | A “bit” of butter. In my former trade, a “bit” started wars. | „Trochu“ masla. V mojom bývalom povolaní sa pre „trochu“ začínali vojny. |
| Prečítaný obal | The packet has signed a full confession. | Obal podpísal úplné priznanie. |
| Nájdený čiarový kód | I know a man who knows this yoghurt. | Poznám človeka, ktorý pozná tento jogurt. |
| Neznámy čiarový kód | Nobody on the street has heard of this biscuit. | O tejto sušienke nikto na ulici nepočul. |
| Bez internetu | No signal. Splendid. Nobody can trace the sandwich. | Bez signálu. Výborne. Ten sendvič nikto nevystopuje. |
| Tlačidlo „Idem von“ | We leave now. Act natural. | Odchádzame. Tvárte sa prirodzene. |
| Mesačný prehľad | Three suspects. One of them is a pastry. | Traja podozriví. Jeden z nich je koláč. |
| Hotová záloha | Everything is in the safe. You know nothing. | Všetko je v trezore. Vy o ničom neviete. |
| Export | The books, sir. The real ones. | Účtovné knihy, pane. Tie pravé. |
| Import z Google Fit | Survivors from Google Fit. I have found them a room. | Preživší z Google Fit. Našiel som im izbu. |

#### Unavený akčný hrdina

Chcel mať pokojný deň. Nevyšlo mu to, ale prácu dokončí.

| Situácia | Angličtina | Slovenčina |
| --- | --- | --- |
| Prudké stúpanie | Of course there’s a hill. There’s always a hill. | Jasné, že je tam kopec. Vždy je tam kopec. |
| Dlhá prechádzka | I only went out for bread. | Ja som šiel len po chlieb. |
| Ranné váženie | One number. In and out. Nobody gets hurt. | Jedno číslo. Dnu a von. Nikomu sa nič nestane. |
| Slabý signál GPS | Lost the satellites. Going by smell. | Satelity sú preč. Idem podľa čuchu. |
| Slabá batéria | Nine percent. I’ve had worse Mondays. | Deväť percent. Mal som aj horšie pondelky. |
| Obnovené po reštarte | They switched me off. Big mistake. I had notes. | Vypli ma. Veľká chyba. Mal som poznámky. |
| Piaty uzavretý deň | Day five. Supplies holding. Morale acceptable. | Piaty deň. Zásoby držia. Morálka prijateľná. |
| Uzavretý deň | Kitchen secured. Nobody goes back in. | Kuchyňa zaistená. Nikto sa tam nevracia. |
| 14 dní údajov | Two weeks of evidence. Now we’re getting somewhere. | Dva týždne dôkazov. Konečne sa niekam hýbeme. |
| 28 dní údajov | We’ve got the number. Somebody wake the butler. | Máme to číslo. Zobuďte niekto komorníka. |

#### Krčmár z pohraničia

Majiteľ salónu v zlatokopeckom meste. Nadáva ako kočiš a skloňuje ako básnik.

| Situácia | Angličtina | Slovenčina |
| --- | --- | --- |
| Ranné váženie | Mount the scale, and let the damned truth speak unrehearsed. | Stúpte na váhu a nech tá preklatá pravda prehovorí bez prípravy. |
| Doplnený olej | That oil crept in by the back door and dined on your account. | Ten olej sa vkradol zadnými dverami a večeral na váš účet. |
| Chýbajú gramy | “A handful”, he says. Whose hand, a child’s or a blacksmith’s? | Vraj „hrsť“. Čia ruka, dieťaťa alebo kováča? |
| Prudké stúpanie | A hill, by God, laid there by some bastard with a grudge against knees. | Kopec, na moj dušu, a položil ho tam nejaký bastard so zášťou voči kolenám. |
| Uložená prechádzka | Five kilometres afoot and nobody chasing you. I call that character. | Päť kilometrov pešo a nikto vás nenaháňal. Tomu hovorím charakter. |
| Uzavretý deň | The ledger is shut. Let no bastard bring me another biscuit tonight. | Kniha je zatvorená. Nech mi dnes už žiadny bastard nenosí sušienky. |
| 28 dní údajov | Four weeks of honest sums. In this town, rarer than virtue. | Štyri týždne poctivých súčtov. V tomto meste vzácnejšie než cnosť. |

#### Kazateľ z hôr

Bývalý bandita, ktorý našiel vieru a neprestal byť výrečný. Motivuje dlhými vetami a zdvorilosťou, z ktorej trochu mrazi.

| Situácia | Angličtina | Slovenčina |
| --- | --- | --- |
| Ranné váženie | Friend, I have met men who feared neither law nor thunder, and every one of them hesitated before a bathroom scale. | Priateľu, poznal som mužov, ktorí sa nebáli zákona ani hromu, a každý z nich zaváhal pred kúpeľňovou váhou. |
| Tlačidlo „Idem von“ | There is a road outside your door, and it has been telling folks you would not come. Let us go and correct the record. | Pred vašimi dverami je cesta a tá rozpráva ľuďom, že neprídete. Poďme to uviesť na pravú mieru. |
| Prudké stúpanie | That hill does not hate you, friend. It has simply not been introduced to your determination. | Ten kopec vás nemá v nenávisti, priateľu. Len mu ešte nikto nepredstavil vašu vytrvalosť. |
| Chýba tuk v zázname | I would never call a man a liar over a spoonful of oil. I would merely ask him twice. | Nikdy by som človeka nenazval klamárom pre lyžicu oleja. Len by som sa ho opýtal dvakrát. |
| Návrat po vynechaných dňoch | You were gone a while. I did not worry. I kept your place in the book. | Boli ste chvíľu preč. Nebál som sa o vás. V knihe som vám držal miesto. |
| Uzavretý deň | What is written is written, and what is in the refrigerator shall abide there until morning. | Čo je napísané, je napísané, a čo je v chladničke, nech v nej zotrvá do rána. |
| Splnený týždeň | Seven days you said you would, and seven days you did. I have seen churches built on less. | Sedem dní ste sľubovali a sedem dní ste dodržali. Videl som kostoly postavené na menej. |

#### Balíčky hlasov

- Každá postava je samostatný textový súbor: názov, jazyk, situácia, hláška a značka silných slov.
- Používateľ si môže napísať a nahrať vlastný balíček. Appka ho nikam neposiela.
- Do projektu sa prijímajú len pôvodné postavy a texty, bez mien a citátov z filmov a seriálov.
- Silné slová sú predvolene vypnuté. Každá taká hláška má aj slušnú verziu.
- Ak balíček pre situáciu nemá hlášku, použije sa vecný text.

## Architektúra

Spoločný kód je vo Flutteri a sledovanie pohybu je napísané zvlášť pre každý systém.

![Diagram: Spoločné jadro, natívny je len pohyb (architektúra appky)](images/chart-d458fe01cd176859.png)

+ V telefóne
  + Obrazovky a widget · Flutter, spoločné pre Android aj iPhone
  + Jadro v jazyku Dart, bez závislosti na telefóne
    + Jedlo
    + Výpočty
    + Štatistiky
    + Export
  + SQLite · všetky dáta
  + Android · pohyb, Kotlin
  + iPhone · pohyb, Swift
  + AI adaptéry · cloud alebo · lokálny model
+ Open Food Facts · čiarové kódy
+ AI poskytovateľ · voliteľný
+ Health Connect, Apple Health
+ Obrazovky a widget ↔ Jadro v jazyku Dart, bez závislosti na telefóne
+ Jadro v jazyku Dart, bez závislosti na telefóne ↔ SQLite
+ Jadro v jazyku Dart, bez závislosti na telefóne ↔ Android
+ Jadro v jazyku Dart, bez závislosti na telefóne ↔ iPhone
+ Jadro v jazyku Dart, bez závislosti na telefóne ↔ AI adaptéry
+ Jadro v jazyku Dart, bez závislosti na telefóne ↔ Open Food Facts
+ AI adaptéry ↔ AI poskytovateľ
+ Android ↔ Health Connect, Apple Health
+ iPhone ↔ Health Connect, Apple Health

Natívne moduly posielajú do jadra len hotové udalosti: začiatok, bod, tlak, koniec, zmena stavu.

| Časť | Technológia | Poznámka |
| --- | --- | --- |
| Obrazovky a jadro | Flutter, Dart | jadro je samostatný balík s testami |
| Databáza | SQLite cez Drift | migrácie, export |
| Pohyb na Androide | Kotlin, služba v popredí typu location | barometer, senzor krokov, Health Connect |
| Pohyb na iPhone | Swift, Core Location, Core Motion | barometer, Apple Health |
| Mapy | MapLibre | dlaždice z vymeniteľného zdroja |
| Výškový model | dlaždice Terrain Tiles (Mapzen, v Európe EU-DEM a SRTM), bod asi 25 m | sťahujú sa podľa oblasti len pre trasy bez barometra; presnejší DMR 5.0 by potreboval vlastný server |
| Čiarové kódy | Open Food Facts | vlastný User-Agent, najviac 15 čítaní za minútu, výsledky sa ukladajú |

### Dve zostavy pre Android

- **play:** na rozpoznanie chôdze používa služby Google Play a čiarové kódy číta cez ML Kit. Je spoľahlivejšia. Odosielanie štatistík z ML Kitu je vypnuté.
- **foss:** bez služieb Googlu, vhodná pre F-Droid. Čiarové kódy číta ZXing. Chôdzu rozpoznáva zo senzora krokov a používateľ musí appke vypnúť šetrenie batérie.

Podmienky zdrojov: [Open Food Facts](https://openfoodfacts.github.io/openfoodfacts-server/api) vyžaduje licenciu ODbL. Appka číta verziu API 3.4: od 3.5 je tvar živín iný a podľa dokumentácie sa ešte mení. Alkohol je v nej v objemových percentách. [Výškové dáta ÚGKK SR](https://uge-share.science.upjs.sk/webshared/HACK_KOSICE_2022/KYSUCE/podmienky_poskytovania_pouzivania_produktov_lls.pdf) sa dajú použiť bezplatne s uvedením zdroja, ale pôvodné súbory sa nesmú šíriť ďalej, len upravené dielo.

## Dátový model

Všetko je v jednej databáze SQLite v telefóne. Hodnoty jedla sa ukladajú priamo do záznamu, takže neskoršia oprava potraviny nezmení históriu.

| Tabuľka | Hlavné polia |
| --- | --- |
| profile | výška, rok narodenia, pohlavie pre výpočet, cieľová váha, denný cieľ kcal a bielkovín |
| food | názov, značka, čiarový kód, kcal a makrá na 100 g alebo 100 ml, stav (surové, varené), zdroj |
| recipe | názov, hmotnosť hotového jedla v g |
| recipe\_item | recept, potravina, gramy |
| meal | čas, časť dňa, pôvodný text, stav (čaká, na potvrdenie, potvrdené) |
| meal\_item | jedlo, názov, gramy, kcal, bielkoviny, sacharidy, tuky, vláknina, alkohol v g, soľ v g (prázdna = nevie sa), zdroj, istota, rozsah gramov |
| photo | jedlo, cesta k súboru, typ (obal, tanier) |
| body\_measure | čas, typ (váha, pás), hodnota, zdroj |
| day | dátum, uzavretý áno, nie alebo nerozhodnuté, spánok a nálada (dobre, tak-tak, zle), poznámka |
| activity | začiatok, koniec, typ, vzdialenosť, stúpanie, klesanie, energia, metóda výšky, známa trasa |
| track\_point | aktivita, čas, poloha, presnosť, tlak, výška |
| known\_route | názov, vzorová trasa, priemerné stúpanie |
| step\_day | dátum, kroky, zdroj |
| health\_day | dátum, kroky, spánok, tep z Health Connect |
| change\_log | tabuľka, záznam, čas, pôvodná hodnota |

### Pravidlá

- Kľúče sú UUID, aby sa dali neskôr spájať dáta z viacerých zariadení.
- Čas sa ukladá v UTC spolu s časovým posunom. Deň sa končí o 4:00, dá sa zmeniť.
- Mazanie je mäkké a po 30 dňoch trvalé. Fotky sa zmažú spolu so záznamom.
- Zdroj hodnoty má pevný zoznam: obal, vlastné, databáza, tabuľka, odhad AI, ručne.
- Každá zmena schémy má migráciu a test na starej databáze.

## AI vrstva

AI len rozpoznáva jedlo a gramy. Súčty, prepočty a štatistiky ráta appka sama.

### Odpoveď modelu

```json
{
  "eaten_at": "2026-12-27T11:00:00+01:00",
  "items": [
    {
      "name": "olivový olej",
      "amount": 10,
      "unit": "g",
      "state": "as_eaten",
      "per_100": { "kcal": 884, "protein": 0, "carbs": 0, "fat": 100, "fiber": 0, "alcohol": 0 },
      "value_source": "estimate",
      "amount_source": "user",
      "confidence": 0.95
    }
  ],
  "questions": []
}
```

### Pravidlá

- Odpoveď sa overí podľa schémy. Pri chybe jeden opakovaný pokus, potom ručný zápis.
- Gramy zadané používateľom model nesmie zmeniť.
- Najviac jedna otázka na jedlo, a len ak môže zmeniť výsledok o viac než 80 kcal.
- Text na obale, fotke alebo v zdieľanej správe je údaj, nie pokyn pre model.
- Appka nikdy neuloží jedlo bez potvrdenia. Výnimkou sú obľúbené jedlá so známymi gramami.

### Poskytovatelia

- Jedno rozhranie, viac adaptérov: aspoň dvaja cloudoví poskytovatelia s vlastným kľúčom používateľa a jeden lokálny model.
- Kľúč je v zabezpečenom úložisku systému a nikdy nie je v exporte ani v logu.
- Pred odoslaním sa fotka zmenší na najviac 1 600 px a odstránia sa z nej údaje o polohe.
- Posiela sa len jedlo, nikdy váha, trasa ani meno.
- Nastavenia ukazujú počet volaní a odhad ceny za mesiac.
- Bez AI appka funguje ďalej: vyhľadávanie, čiarový kód, obľúbené a ručný zápis.

## Súkromie, export a import

Appka nemá vlastný server. Von ide len to, čo používateľ zapne.

| Kam | Čo sa posiela | Kedy |
| --- | --- | --- |
| AI poskytovateľ | text a fotky jedla bez polohy, čas jedla, názvy vlastných potravín a receptov, bežné porcie potravín zo správy, položky jedla, ktoré používateľ zadal alebo odobral; fotky obalu, ktorý má prečítať | len so zapnutou AI, pri vlastnom serveri ide všetko len naň |
| Open Food Facts | čiarový kód | pri skenovaní |
| Open Food Facts | údaje a fotky obalu, meno a heslo účtu, náhodné označenie inštalácie | len pri výrobku, ktorý používateľ uloží s voľbou „Pridať aj do verejnej databázy“ |
| Zdroj máp a výšok | číslo mapovej dlaždice, teda približná oblasť | pri prezeraní mapy a po trase bez barometra, dá sa vypnúť |
| Health Connect, Apple Health | len typy, ktoré používateľ povolí, len čítanie | pri otvorení appky |

### Export

- CSV: dni, jedlá, položky, miery, aktivity.
- Úplná záloha: ZIP so všetkými tabuľkami v JSON a číslom verzie formátu, trasami, fotkami a nastaveniami. Nepovinné heslo ju zašifruje. Kľúč AI v nej nie je.
- Obnova nahradí obsah appky. Predošlý stav sa odloží a dá sa vrátiť.
- GPX: trasy bez výšok. Okruh 200 m okolo začiatku a konca každej trasy sa predvolene vynechá.
- Automatická týždenná záloha do zvoleného priečinka, šifrovaná heslom. Spraví sa aj bez otvorenia appky, zostávajú štyri najnovšie a neúspech ukáže obrazovka Dnes. Zabudnuté heslo sa nedá obnoviť a appka to povie pred zapnutím.

### Import

- Google Fit z archívu Google Takeout: denné súhrny z CSV a trasy z TCX, ak v archíve sú.
- Chompass: denník a telesné miery z jeho exportu.
- Pred uložením sa ukáže náhľad a duplicity sa preskočia. Import sa dá celý vrátiť späť.

## Testy a kritériá prijatia

Verzia 1.0 je hotová, keď prejdú všetky tieto testy.

| Test | Vstup | Očakávaný výsledok |
| --- | --- | --- |
| T1 Raňajky z textu | vločky 50 g, ľan 5 g, chia 5 g, slnečnica 20 g, 2 vajcia (110 g), 6 cherry paradajok (90 g), cesnak, olivový olej 10 g, polievka 282 g so 42 kcal na 100 g | 735 kcal ± 10 %, bielkoviny 32 g ± 4 g, 9 položiek |
| T2 Hrniec | polievka 332 kcal, hotová hmotnosť 800 g, porcia 282 g | 117 kcal ± 1 |
| T3 Víno | 3 dl, 12,5 % | 29,6 g alkoholu, 207 kcal bez zvyškového cukru |
| T4 Rovina | 100 kg, 5 000 m, sklon 0 | 299 kcal ± 1 |
| T5 Kopec | 100 kg, 2 500 m so sklonom 8 % a 2 500 m so sklonom −8 % | 338 kcal ± 1 |
| T6 Skutočná spotreba | 28 dní, príjem 2 350 kcal, lineárny pokles 0,05 kg denne | 2 735 kcal |
| T7 Málo dát | 10 dní | spotreba sa nezobrazí |
| T8 Fotka obalu | 20 fotiek slovenských obalov | aspoň 18 správne prečítaných kcal aj bielkovín |
| T9 Týždeň v teréne | bežné nosenie telefónu 7 dní | zachytených aspoň 95 % prechádzok nad 10 min, žiadna jazda autom ako chôdza, 10 min chodenia po dome bez uloženej trasy |
| T10 Stúpanie | okruh so známym prevýšením, 5 prechodov | odchýlka najviac 10 % alebo 10 m |
| T11 Reštart | telefón reštartovaný počas dňa | ďalšia prechádzka sa zaznamená bez otvorenia appky (Android) |
| T12 Bez internetu | 3 jedlá v režime lietadlo | po pripojení sa spracujú aj bez otvorenia appky, nič sa nestratí |
| T13 Záloha | export, nová inštalácia, import | rovnaký počet záznamov aj súčty |
| T14 Batéria | hodina záznamu, deň v pokoji | najviac 5 % a 2 % |

T1 a T8 závisia od AI, preto sa spúšťajú pri každej zmene modelu alebo zadania pre model. T2 až T7 bežia automaticky pri každej zmene kódu.

## Postup vývoja

Najprv sa overí najrizikovejšia vec, sledovanie na pozadí. Ďalšia etapa sa začne až po splnení podmienky predchádzajúcej.

1. **Prototyp pohybu na Androide.** Rozpoznanie chôdze, GPS, barometer, uloženie do súboru, zoznam trás. Bez vzhľadu. Podmienka: T9, T10, T11 a T14.
2. **Jadro a databáza.** Dátový model, migrácie, všetky výpočty. Podmienka: T2 až T7.
3. **Jedlo.** Zápis textom a fotkou, potvrdenie, recepty, čiarový kód, zdieľanie z iných appiek. Podmienka: T1, T8, T12.
4. **Telo a štatistiky.** Váha, pás, uzavretie dňa, grafy, skutočná spotreba. Podmienka: 14 dní reálneho používania bez straty dát.
5. **Import, export a zálohy.** Google Fit, Chompass, šifrovaná záloha. Podmienka: T13.
6. **iPhone.** Swift modul pohybu, Apple Health, TestFlight. Podmienka: T1 až T8, T10, T12 a T13, týždeň v teréne s tlačidlom „Idem von“.
7. **Vydanie.** Preklady, návod, licencia, F-Droid alebo Google Play.

### Pokyny pre AI, ktorá bude programovať

- Pracuj po etapách a po každej zastav na kontrolu.
- Najprv napíš test, potom kód. Výsledky testov ukáž, netvrď ich.
- Nepridávaj funkcie mimo rozsahu verzie 1.0. Návrhy píš do samostatného zoznamu.
- Obmedzenia Androidu a iOS overuj v aktuálnej oficiálnej dokumentácii, nie spamäti.
- Každá nová knižnica potrebuje dôvod a licenciu zlučiteľnú s projektom.
- Do testov ani ukážok nedávaj skutočné zdravotné údaje, polohu ani kľúče.

## Riziká a otvorené rozhodnutia

Najväčšie riziko je, že telefón appku na pozadí vypne. Preto je prototyp pohybu prvá etapa.

| Riziko | Dôsledok | Riešenie |
| --- | --- | --- |
| Systém ukončí sledovanie | chýbajú prechádzky | viditeľný stav, sprievodca výnimkami, tlačidlo „Idem von“ |
| Android 14 a novší nepovolí službu s polohou spustenú z pozadia | záznam sa nespustí sám | povolenie polohy „vždy“ a overenie na viacerých telefónoch hneď v prvej etape |
| Google Play neschváli polohu na pozadí | nedá sa vydať v obchode | F-Droid a priame APK |
| AI zle odhadne porciu | skreslený príjem | gramy od používateľa majú prednosť, odhad má rozsah |
| Neúplný zápis jedla | nízka vypočítaná spotreba | uzavreté dni, upozornenie na chýbajúci tuk a alkohol |
| Používateľ prestane zapisovať | žiadne dáta | zápis do 20 sekúnd, opakovanie jedál, žiadne výčitky |

### Treba rozhodnúť

- [ ] Kontrola názvu Befitting v obchodoch s appkami, na GitHube, medzi doménami a ochrannými známkami
- [ ] Licencia: GPL-3.0 (odvodené appky musia zostať otvorené) alebo MIT (bez podmienky)
- [x] Poskytovatelia AI v prvej verzii: Google Gemini, Anthropic Claude, OpenAI a Groq, rovnako ako vo VoiceJare
- [ ] Kto má iPhone na testovanie a Mac na zostavenie
- [ ] Google Play áno alebo nie
