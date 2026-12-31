import 'dart:io';
import 'dart:math';

import 'package:befitting/add_meal_page.dart';
import 'package:befitting/app_data.dart';
import 'package:befitting/day_bar.dart';
import 'package:befitting/design.dart';
import 'package:befitting/charts.dart';
import 'package:befitting/history_page.dart';
import 'package:befitting/routes_page.dart';
import 'package:befitting/settings_ui.dart';
import 'package:befitting/food_picker.dart';
import 'package:befitting/today_page.dart';
import 'package:befitting/track_art.dart';
import 'package:befitting/track_view.dart';
import 'package:befitting/tracking_page.dart';
import 'package:befitting/trim_page.dart';
import 'package:befitting/voice.dart';
import 'package:befitting/weigh_page.dart';
import 'package:befitting_core/befitting_core.dart';
import 'package:befitting_core/database.dart';
import 'package:drift/native.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:maplibre_gl/maplibre_gl.dart';

class NoKeys extends KeyStore {
  @override
  Future<String?> read(LlmProvider p) async => null;
}

/// Mapa bez natívnej časti: pamätá si, čo sa má kresliť.
class FakeMap extends MapLibrePlatform {
  Map<String, dynamic> shapes = const {};
  int moves = 0;

  @override
  Widget buildView(
    Map<String, dynamic> creationParams,
    OnPlatformViewCreatedCallback onPlatformViewCreated,
    Set<Factory<OneSequenceGestureRecognizer>>? gestureRecognizers,
  ) => _FakeView(onPlatformViewCreated);

  @override
  Future<void> initPlatform(int id) async {}
  @override
  Future<bool?> moveCamera(CameraUpdate cameraUpdate) async => true;
  @override
  Future<bool?> animateCamera(CameraUpdate cameraUpdate, {Duration? duration}) async {
    moves++;
    return true;
  }

  @override
  Future<void> addGeoJsonSource(String sourceId, Map<String, dynamic> geojson, {String? promoteId}) async =>
      shapes = geojson;
  @override
  Future<void> setGeoJsonSource(String sourceId, Map<String, dynamic> geojson) async => shapes = geojson;
  @override
  Future<double> getMetersPerPixelAtLatitude(double latitude) async => 1;

  void tap(double lat, double lon) =>
      onMapClickPlatform({'point': const Point<double>(0, 0), 'latLng': LatLng(lat, lon)});

  @override
  dynamic noSuchMethod(Invocation invocation) => Future<void>.value();
}

class _FakeView extends StatefulWidget {
  const _FakeView(this.created);
  final OnPlatformViewCreatedCallback created;

  @override
  State<_FakeView> createState() => _FakeViewState();
}

class _FakeViewState extends State<_FakeView> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => widget.created(0));
  }

  @override
  Widget build(BuildContext context) => const SizedBox.expand();
}

void main() {
  final pack = File('assets/voices/komornik.json').readAsStringSync();
  late Directory dir;
  late AppData app;
  late DateTime today;
  late FakeMap map;

  /// Chôdza na sever rýchlosťou 1,4 m/s.
  void save(DateTime day, int hour, {int minutes = 10, String end = 'WALK'}) {
    final start = day.add(Duration(hours: hour)).millisecondsSinceEpoch;
    File('${dir.path}/tracks/$start.track').writeAsStringSync(
      [
        'S;$start;0;0',
        for (var s = 0; s <= minutes * 60; s += 5) 'P;${start + s * 1000};${10 + s * 1.4 / 111194.93};20.0;5;;1.4',
        for (var s = 0; s < minutes * 60; s += 5) 'K;${start + s * 1000};9',
        'E;${start + minutes * 60000};$end;still',
      ].join('\n'),
    );
  }

  setUpAll(() async {
    for (final (family, file) in [
      ('Figtree', 'Figtree.ttf'),
      ('Bricolage Grotesque', 'BricolageGrotesque.ttf'),
      ('Playfair Display', 'PlayfairDisplay-Italic.ttf'),
    ]) {
      final bytes = File('assets/fonts/$file').readAsBytesSync();
      await (FontLoader(family)..addFont(Future.value(ByteData.sublistView(bytes)))).load();
    }
  });

  setUp(() async {
    dir = Directory.systemTemp.createTempSync('befitting');
    Directory('${dir.path}/tracks').createSync();
    File('${dir.path}/map_off').createSync();
    app = AppData(dir, BefittingDb(NativeDatabase.memory()), Voice(pack), keys: NoKeys());
    today = app.today;
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(const MethodChannel('befitting/tracking'), (call) async {
      if (call.method == 'delete') File('${dir.path}/tracks/${call.arguments}.track').deleteSync();
      if (call.method != 'status') return null;
      return {
        for (final k in ['enabled', 'serviceRunning', 'location', 'background', 'activity', 'notifications']) k: true,
        for (final k in ['battery', 'gpsOn', 'stepCounter', 'barometer']) k: true,
        'today': dayKey(today),
        'stepDays': {dayKey(today): 4321, dayKey(today.subtract(const Duration(days: 1))): 9876},
        'tracksDir': '${dir.path}/tracks',
      };
    });
    map = FakeMap();
    MapLibrePlatform.createInstance = () => map;
  });

  tearDown(() async {
    await app.db.close();
    dir.deleteSync(recursive: true);
  });

  Future<void> settle(WidgetTester tester) async {
    // Uloženie zmenenej trasy je rad krokov so súbormi, na každý treba jedno kolo.
    for (var i = 0; i < 18; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 15)));
      await tester.pump(const Duration(milliseconds: 60));
    }
  }

  /// Zápis na pomalý disk trvá dlhšie než jedno [settle].
  Future<void> until(WidgetTester tester, bool Function() done) async {
    for (var i = 0; i < 20 && !done(); i++) {
      await settle(tester);
    }
    await settle(tester);
  }

  Future<void> show(WidgetTester tester, Widget page, {double height = 2400}) async {
    tester.view.physicalSize = Size(320, height);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    app.movement.status = null;
    await tester.pumpWidget(MaterialApp(theme: befittingTheme(), home: page));
    await settle(tester);
    // Pod záťažou trvá načítanie trás dlhšie.
    for (var i = 0; i < 8 && app.movement.status == null; i++) {
      await settle(tester);
    }
    await settle(tester);
  }

  /// Časovače stránky musia skončiť skôr než test.
  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await settle(tester);
    expect(tester.takeException(), isNull);
  }

  DateTime ago(int days) => today.subtract(Duration(days: days));

  test('názvy dní', () {
    final sunday = DateTime.utc(2026, 12, 27);
    expect([0, 1, 2, 3].map((n) => dayName(sunday.subtract(Duration(days: n)), sunday)), [
      'Dnes',
      'Včera',
      'Predvčerom',
      'Štvrtok',
    ]);
    expect(dayDate(DateTime.utc(2026, 12, 26), sunday), 'sobota 26. 12.');
    expect(dayDate(DateTime.utc(2025, 12, 26), sunday), '26. 12. 2025');
  });

  test('budúci deň sa zmení na dnešok', () {
    app.showDay(ago(3));
    expect(app.day, ago(3));
    app.showDay(today.add(const Duration(days: 1)));
    expect(app.day, today);
  });

  testWidgets('Pohyb: deň ukáže len svoje trasy, súčet a kroky, šípka ide na včerajšok', (tester) async {
    save(today, 8);
    save(today, 10, minutes: 20);
    save(ago(1), 9, minutes: 30);
    await show(tester, TrackingPage(app));
    expect(find.byType(TrackRow), findsNWidgets(2));
    // 840 + 1680 m, v pondelok je rovnaký aj týždenný súčet.
    expect(
      find.descendant(of: find.byType(DaySummary), matching: find.text('2,5 km', findRichText: true)),
      findsOneWidget,
    );
    expect(find.text('4\u00A0321', findRichText: true), findsOneWidget);

    await tester.tap(find.byTooltip('Predchádzajúci deň'));
    await settle(tester);
    expect(find.text('Včera'), findsOneWidget);
    expect(find.byType(TrackRow), findsOneWidget);
    expect(find.text('9\u00A0876', findRichText: true), findsOneWidget);

    await tester.fling(find.text('Kroky za deň'), const Offset(200, 0), 1000);
    await settle(tester);
    expect(find.text('Predvčerom'), findsOneWidget);
    expect(find.text('V tento deň nie je žiadna trasa.'), findsOneWidget);
    await close(tester);
  });

  testWidgets('ťuknutie na tvar trasy otvorí mapu s podrobnosťami dňa', (tester) async {
    save(today, 8, minutes: 30);
    await show(tester, TrackingPage(app));
    await tester.tapAt(const Offset(160, 180));
    await settle(tester);
    expect(find.byType(RoutesPage), findsOneWidget);
    expect(find.text('Po kilometroch'), findsOneWidget);
    expect(find.text('Celý deň'), findsNothing); // jediná trasa sa ukáže rovno
    await close(tester);
  });

  testWidgets('Pohyb: prepína sa celý deň a jeho trasy, s nimi aj čísla; kreslí sa vždy jedna', (tester) async {
    save(today, 8);
    save(today, 10, minutes: 20);
    save(today, 12, minutes: 5, end: 'INDOOR');
    save(ago(1), 9);
    int drawn() {
      final paints = tester.widgetList<CustomPaint>(find.byType(CustomPaint));
      return paints.map((p) => p.painter).whereType<RoutePainter>().single.tracks.single.localStart.hour;
    }

    Finder inSummary(String text) =>
        find.descendant(of: find.byType(DaySummary), matching: find.text(text, findRichText: true));
    bool selected(String label) => tester.widget<TrackChip>(find.widgetWithText(TrackChip, label)).selected;

    await show(tester, TrackingPage(app));
    expect(find.byType(TrackChip), findsNWidgets(3));
    expect(tester.getTopLeft(find.byType(TrackChip).first).dx, 20);
    expect(selected('Celý deň'), isTrue);
    expect(drawn(), 10);
    for (final text in ['Celý deň', '2,5 km', 'Kroky za deň', '4\u00A0321']) {
      expect(inSummary(text), findsOneWidget, reason: text);
    }
    await tester.tapAt(const Offset(160, 220));
    await settle(tester);
    expect(selected('Celý deň'), isTrue); // mapa celého dňa
    expect(find.byType(TrackDetail), findsNothing);
    await tester.pageBack();
    await settle(tester);

    await tester.tap(find.widgetWithText(TrackChip, '8:00'));
    await settle(tester);
    expect(drawn(), 8);
    for (final text in ['Prechádzka 8:00 – 8:10', '0,84 km', 'Kroky', '1\u00A0080']) {
      expect(inSummary(text), findsOneWidget, reason: text);
    }
    expect(inSummary('Kroky za deň'), findsNothing);
    await tester.tap(find.widgetWithText(TrackChip, 'Celý deň'));
    await settle(tester);
    expect(inSummary('2,5 km'), findsOneWidget);

    await tester.tap(find.widgetWithText(TrackChip, '8:00'));
    await settle(tester);
    await tester.tapAt(const Offset(160, 220));
    await settle(tester);
    expect(find.byType(RoutesPage), findsOneWidget);
    expect(tester.widget<TrackChip>(find.widgetWithText(TrackChip, '8:00')).selected, isTrue);
    await tester.pageBack();
    await settle(tester);
    await tester.tap(find.byTooltip('Predchádzajúci deň'));
    await settle(tester);
    expect(find.byType(TrackChip), findsNothing);
    expect(drawn(), 9);
    await close(tester);
  });

  testWidgets('medzi trasami dňa sa prepína a dajú sa zmazať', (tester) async {
    save(today, 8);
    save(today, 10, minutes: 20);
    save(today, 12, minutes: 5, end: 'INDOOR');
    await show(tester, RoutesPage(app, day: today), height: 1800);
    expect(find.byType(DaySummary), findsOneWidget);
    expect(find.byType(TrackRow), findsNWidgets(3));

    await tester.tap(find.widgetWithText(ChoiceChip, '10:00'));
    await settle(tester);
    expect(find.byType(DaySummary), findsNothing);
    expect(find.text('1,7 km', findRichText: true), findsOneWidget);
    expect(find.text('1. km'), findsOneWidget);

    await tester.tap(find.byTooltip('Zväčšiť mapu'));
    await settle(tester);
    expect(find.byType(TrackDetail), findsNothing);
    await tester.tap(find.byTooltip('Zmenšiť mapu'));
    await settle(tester);

    await tester.tap(find.byTooltip('Upraviť trasu'));
    await settle(tester);
    await tester.tap(find.text('Zmazať'));
    await settle(tester);
    await tester.tap(find.text('Zmazať'));
    await until(tester, () => find.byType(DaySummary).evaluate().isNotEmpty);
    expect(find.byType(DaySummary), findsOneWidget);
    expect(find.byType(TrackRow), findsNWidgets(2));
    await close(tester);
  });

  testWidgets('ťuknutie na čiaru v mape ukáže jej štatistiky, vedľa celý deň', (tester) async {
    save(today, 8);
    save(today, 10, minutes: 20);
    await show(tester, RoutesPage(app, day: today));
    map.onMapStyleLoadedPlatform(null);
    await settle(tester);
    int routes() => (map.shapes['features'] as List).where((f) => f['properties']['part'] == 'route').length;
    expect(routes(), 2);
    map.tap(10.014, 20.0001); // tadiaľto išla len dlhšia
    await settle(tester);
    expect(find.text('1,7 km', findRichText: true), findsOneWidget);
    expect(find.byType(TrackDetail), findsOneWidget);
    expect(routes(), 1);
    expect(map.moves, 1);
    map.tap(10.0, 20.01);
    await settle(tester);
    expect(find.byType(DaySummary), findsOneWidget);
    expect(routes(), 2);
    await close(tester);
  });

  testWidgets('trasa sa dá orezať a zasa vrátiť (P9)', (tester) async {
    save(today, 8, minutes: 60);
    await show(tester, RoutesPage(app, day: today), height: 1800);
    expect(find.text('5,0 km', findRichText: true), findsOneWidget);
    await tester.tap(find.byTooltip('Upraviť trasu'));
    await settle(tester);
    await tester.tap(find.text('Orezať trasu'));
    await settle(tester);
    expect(tester.widget<FilledButton>(find.byType(FilledButton)).onPressed, isNull);
    final slider = tester.getRect(find.byType(RangeSlider));
    await tester.dragFrom(Offset(slider.right - 24, slider.center.dy), Offset(-(slider.width - 48) / 2, 0));
    await settle(tester);
    expect(find.textContaining('8:00 – 8:3'), findsOneWidget);
    await tester.tap(find.text('Uložiť orezanú trasu'));
    await until(tester, () => find.byType(TrimPage).evaluate().isEmpty);
    expect(find.byType(TrimPage), findsNothing);
    expect(find.text('5,0 km', findRichText: true), findsNothing);
    expect(app.movement.tracks.single.distanceM, closeTo(2520, 200));

    await tester.tap(find.byTooltip('Upraviť trasu'));
    await settle(tester);
    await tester.tap(find.text('Orezať trasu'));
    await settle(tester);
    await tester.tap(find.text('Vrátiť celú trasu'));
    await until(tester, () => find.byType(TrimPage).evaluate().isEmpty);
    expect(find.text('5,0 km', findRichText: true), findsOneWidget);
    await close(tester);
  });

  testWidgets('trasa sa dá rozdeliť na dve a zasa spojiť (P9)', (tester) async {
    save(today, 8, minutes: 60);
    await show(tester, RoutesPage(app, day: today), height: 1800);
    Future<void> edit(String label) async {
      await tester.tap(find.byTooltip('Upraviť trasu'));
      await settle(tester);
      await tester.tap(find.text(label));
      await settle(tester);
    }

    await edit('Rozdeliť na dve');
    expect(find.text('Rozdeliť o 8:30'), findsOneWidget);
    await tester.tap(find.text('Rozdeliť na dve trasy'));
    await until(tester, () => app.movement.tracks.length == 2);
    expect(app.movement.tracks.map((t) => t.distanceM), everyElement(closeTo(2520, 30)));
    expect(find.widgetWithText(ChoiceChip, '8:30'), findsOneWidget);

    await tester.tap(find.widgetWithText(ChoiceChip, '8:30'));
    await settle(tester);
    await edit('Spojiť rozdelené časti');
    await until(tester, () => app.movement.tracks.length == 1);
    expect(app.movement.tracks.single.distanceM, closeTo(5040, 10));
    expect(Directory('${dir.path}/tracks').listSync(), hasLength(1));
    await close(tester);
  });

  testWidgets('pohyb sa dá pridať ručne aj k staršiemu dňu a opraviť (P9)', (tester) async {
    app.showDay(ago(1));
    await show(tester, TrackingPage(app));
    await tester.tap(find.text('Pridať pohyb ručne'));
    await settle(tester);
    expect(find.textContaining('Včera'), findsOneWidget);
    expect(tester.widget<FilledButton>(find.byType(FilledButton)).onPressed, isNull);
    await tester.enterText(find.widgetWithText(TextField, 'Trvanie'), '6');
    await tester.enterText(find.widgetWithText(TextField, 'Dĺžka, ak ju poznáte'), '4,5');
    await tester.pump();
    expect(find.textContaining('45 km/h'), findsOneWidget);
    await tester.enterText(find.widgetWithText(TextField, 'Trvanie'), '60');
    await tester.pump();
    await tester.tap(find.text('Uložiť pohyb'));
    await settle(tester);
    await settle(tester);
    final t = app.movement.tracks.single;
    expect((t.day, t.distanceM, t.localStart.hour), (ago(1), 4500, 10));
    await tester.tap(find.widgetWithText(TrackRow, '4,5 km'));
    await settle(tester);
    expect(find.text('Zapísané ručne, energia je odhad.'), findsOneWidget);
    await tester.tap(find.byTooltip('Upraviť trasu'));
    await settle(tester);
    await tester.tap(find.text('Opraviť údaje'));
    await settle(tester);
    expect(find.text('4,5'), findsOneWidget);
    await tester.tap(find.text('Bicykel'));
    await tester.enterText(find.widgetWithText(TextField, 'Dĺžka, ak ju poznáte'), '');
    await tester.pump();
    await tester.tap(find.text('Uložiť pohyb'));
    await settle(tester);
    await settle(tester);
    expect((app.movement.tracks.single.sport, app.movement.tracks.single.hasDistance), (Sport.bike, false));
    await close(tester);
  });

  testWidgets('rovnaká trasa sa porovná a od tretieho prechodu pomenuje (P4)', (tester) async {
    save(ago(9), 8, minutes: 20);
    save(ago(4), 8, minutes: 20);
    save(ago(2), 8, minutes: 60); // Iná dĺžka, iná trasa.
    await show(tester, RoutesPage(app, day: ago(4)));
    expect(find.text('2. prechod z 2'), findsOneWidget);
    expect(find.text('V pohybe rovnako dlho ako zvyčajne.'), findsOneWidget);
    expect(find.text('Pomenovať trasu'), findsNothing);

    save(today, 8, minutes: 20);
    await show(tester, const SizedBox());
    await show(tester, RoutesPage(app, day: today));
    expect(find.text('3. prechod z 3'), findsOneWidget);
    await tester.tap(find.text('Pomenovať trasu'));
    await settle(tester);
    await tester.enterText(find.byType(TextField), 'Okolo jazera');
    await tester.pump();
    await tester.tap(find.text('Uložiť'));
    await settle(tester);
    await settle(tester);
    expect(find.text('Okolo jazera'), findsNWidgets(2));
    await show(tester, HistoryPage(app));
    expect(find.text('Okolo jazera'), findsNWidgets(3));
    expect(find.text('Prechádzka'), findsOneWidget);
    await close(tester);
  });

  testWidgets('deň len s pohybom doma mapu nemá', (tester) async {
    save(today, 8, end: 'INDOOR');
    await show(tester, RoutesPage(app, day: today), height: 640);
    expect(find.byTooltip('Zväčšiť mapu'), findsNothing);
    expect(find.text('Pohyb doma'), findsOneWidget);
    await close(tester);
  });

  testWidgets('Jedlo aj Pohyb zdieľajú deň a trasa sa otvorí tá, na ktorú sa ťuklo', (tester) async {
    save(ago(1), 8);
    save(ago(1), 10, minutes: 20);
    app.showDay(ago(1));
    await show(tester, Scaffold(body: TodayPage(app, onMovement: () {})));
    expect(find.text('Včera'), findsOneWidget);
    expect(find.textContaining('Doplníte ho tlačidlom plus'), findsOneWidget);
    expect(find.byType(TrackRow), findsNothing);
    await show(tester, TrackingPage(app));
    expect(find.text('Včera'), findsOneWidget);
    await tester.tap(find.widgetWithText(TrackRow, '1,7 km'));
    await settle(tester);
    expect(find.byType(TrackDetail), findsOneWidget);
    expect(find.text('1,7 km', findRichText: true), findsOneWidget);
    await close(tester);
  });

  testWidgets('váha na Jedle patrí prezeranému dňu a ťuknutím ukáže graf', (tester) async {
    Future<void> weigh(int days, double kg) async {
      final d = ago(days);
      await tester.runAsync(() => app.db.setWeight(kg, DateTime(d.year, d.month, d.day, 7)));
    }

    Finder button(String text) => find.widgetWithText(FilledButton, text);
    Future<void> openDay(int days) async {
      app.showDay(ago(days));
      await settle(tester);
    }

    await show(tester, Scaffold(body: TodayPage(app, onMovement: () {})));
    await tester.tap(button('Váha')); // Bez histórie rovno zápis.
    await settle(tester);
    expect(find.byType(WeighPage), findsOneWidget);
    await tester.tap(find.byTooltip('Zavrieť'));
    await settle(tester);

    await weigh(100, 101.5);
    await weigh(2, 98.4);
    await weigh(0, 97.9);
    await openDay(0);
    app.changed();
    await settle(tester);
    expect(button('97,9 kg'), findsOneWidget);
    await openDay(1);
    expect(button('≈ 98,4 kg'), findsOneWidget); // Včera sa nevážilo.
    await openDay(2);
    expect(button('98,4 kg'), findsOneWidget);
    await openDay(101);
    expect(button('Váha'), findsOneWidget); // Dovtedy žiadna, neskoršia sa nevydáva za vtedajšiu.
    await openDay(100);
    await tester.tap(button('101,5 kg'));
    await settle(tester);
    TrendChart chart() => tester.widget<TrendChart>(find.byType(TrendChart));
    expect(chart().mark, ago(100));
    expect(chart().dots, {ago(100): 101.5});
    expect(find.text('Zadať váhu'), findsNothing); // Zapisuje sa len dnešná.
    await tester.tap(find.text('Rok'));
    await settle(tester);
    expect(chart().dots, hasLength(3));
    await tester.pageBack();
    await settle(tester);

    await openDay(0);
    await tester.tap(button('97,9 kg'));
    await settle(tester);
    expect(chart().dots, hasLength(2));
    await tester.tap(find.text('Zadať váhu'));
    await settle(tester);
    expect(find.byType(WeighPage), findsOneWidget);
    await close(tester);
  });

  testWidgets('zoznam všetkých trás je po mesiacoch', (tester) async {
    save(DateTime.utc(2025, 3, 5), 8);
    save(DateTime.utc(2025, 3, 6), 8);
    save(DateTime.utc(2025, 2, 6), 8, minutes: 20);
    await tester.runAsync(app.movement.refresh);
    await show(tester, HistoryPage(app));
    expect(find.text('marec 2025'), findsOneWidget);
    expect(find.text('1,7 km, 20 bodov'), findsNWidgets(2));
    await tester.tap(find.byType(TrackRow).last);
    await settle(tester);
    expect(find.text('6. 2. 2025'), findsOneWidget);
    await close(tester);
  });

  testWidgets('naležato nič nezasahuje pod systémové tlačidlá na bokoch', (tester) async {
    save(today, 8);
    save(today, 10);
    Future<void> sideways(Widget page, List<Finder> inside) async {
      await show(tester, page);
      tester.view.physicalSize = const Size(800, 1200);
      tester.view.padding = tester.view.viewPadding = const FakeViewPadding(left: 48, right: 48);
      await settle(tester);
      for (final f in inside) {
        final box = tester.getRect(f.first);
        expect(box.left, greaterThanOrEqualTo(48), reason: '$f');
        expect(box.right, lessThanOrEqualTo(752), reason: '$f');
      }
    }

    await sideways(TrackingPage(app), [
      find.byTooltip('Predchádzajúci deň'),
      find.byType(DayBar),
      find.byType(TrackChip),
      find.byType(TrackRow),
      find.bySubtype<FilledButton>(),
    ]);
    await sideways(HistoryPage(app), [find.byType(TrackRow)]);
    await sideways(const SettingsScaffold('Menu', [SettingsTitle('Nadpis')]), [find.byType(SettingsTitle)]);
    await close(tester);
  });

  testWidgets('jedlo pridané pri prezeraní včerajška patrí včerajšku', (tester) async {
    app.showDay(ago(1));
    await show(tester, AddMealPage(app), height: 640);
    expect(find.text('Čo ste jedli včera?'), findsOneWidget);
    Future<int?> meals() => tester.runAsync(() async => (await app.db.mealsOn(dayKey(ago(1)))).length);
    await tester.tap(find.text('Ručne'));
    await settle(tester);
    expect(find.byType(FoodPicker), findsOneWidget);
    await tester.pageBack();
    await settle(tester);
    expect(await meals(), 0); // Bez potraviny nevznikne prázdne jedlo.
    await tester.enterText(find.byType(TextField), 'guláš');
    await tester.tap(find.text('Ručne'));
    await settle(tester);
    expect(await meals(), 1);
    await close(tester);
  });
}
