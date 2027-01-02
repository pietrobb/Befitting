import 'package:befitting/pace_view.dart';
import 'package:befitting/sport.dart';
import 'package:befitting/track_art.dart';
import 'package:befitting/tracking.dart';
import 'package:befitting/tracking_settings_page.dart';
import 'package:befitting/track_view.dart';
import 'package:befitting/ask_number.dart';
import 'package:befitting_core/befitting_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

const ok = {
  'enabled': true,
  'serviceRunning': true,
  'state': 'IDLE',
  'location': true,
  'background': true,
  'activity': true,
  'notifications': true,
  'battery': true,
  'gpsOn': true,
  'stepCounter': true,
  'barometer': true,
};

Widget tile(String text, {void Function(bool)? onDecide, ValueChanged<double>? onWeight, double? kcal}) => MaterialApp(
  home: Scaffold(
    body: TrackDetail(
      Track.parse('x', text),
      energyKcal: kcal,
      onDelete: () {},
      onDecide: onDecide ?? (_) {},
      onWeight: onWeight ?? (_) {},
    ),
  ),
);

void main() {
  test('všetko povolené: žiadny problém', () {
    const s = TrackingStatus(ok);
    expect(s.problems, isEmpty);
    expect(s.headline, 'Čakám na chôdzu');
  });

  test('poloha vždy sa pýta až po bežnej polohe', () {
    expect(TrackingStatus({...ok, 'location': false, 'background': false}).problems.map((p) => p.fix), ['location']);
    expect(TrackingStatus({...ok, 'background': false}).problems.map((p) => p.fix), ['background']);
  });

  testWidgets('pred otázkou na polohu vždy appka vysvetlí, načo ju zbiera', (tester) async {
    final asked = <Object?>[];
    const channel = MethodChannel('befitting/tracking');
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (call) async => asked.add(call.arguments));
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, null));
    Future<void> fix(String what) async {
      await tester.tap(find.text(what));
      await tester.pumpAndSettle();
    }

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Column(
            children: [
              for (final what in ['location', 'background'])
                TextButton(onPressed: () => fixProblem(context, TrackingProblem('', what)), child: Text(what)),
            ],
          ),
        ),
      ),
    );
    await fix('location');
    expect(asked, ['location']);
    await fix('background');
    expect(find.textContaining('aj keď je appka zavretá'), findsOneWidget);
    await fix('Zrušiť');
    expect(asked, ['location']);
    await fix('background');
    await fix('Pokračovať');
    expect(asked, ['location', 'background']);
  });

  test('kroky dnes sú len z dneška, bez sledovania sa neukážu (P10)', () {
    const steps = {
      ...ok,
      'today': '2026-12-27',
      'stepDays': {'2026-12-26': 9000, '2026-12-27': 1240},
    };
    expect(const TrackingStatus(steps).stepsToday, 1240);
    expect(TrackingStatus({...steps, 'today': '2026-12-28'}).stepsToday, 0);
    expect(TrackingStatus({...steps, 'enabled': false}).stepsToday, isNull);
  });

  test('zastavenie systémom je viditeľné (P6)', () {
    expect(TrackingStatus({...ok, 'serviceRunning': false}).headline, 'Sledovanie zastavil systém');
    expect(TrackingStatus({...ok, 'enabled': false}).headline, 'Automatické sledovanie je vypnuté');
  });

  test('cesta do údolia sa opíše hĺbkou, nie nulou nad štartom', () {
    Track walk(double hPaPerS) => Track.parse(
      'x',
      [
        'S;0;0;60',
        for (var s = 0; s <= 600; s++) 'B;${s * 1000};${950 + hPaPerS * (300 - (s - 300).abs())}',
        'E;600000;WALK;still',
      ].join('\n'),
    );
    expect(extremeLabel(walk(0.01)), matches(r'^najviac 2\d m pod štartom$'));
    expect(extremeLabel(walk(-0.01)), matches(r'^najviac 2\d m nad štartom$'));
    expect(extremeLabel(walk(0)), isNull);
  });

  testWidgets('pohyb doma neukazuje vzdialenosť ani stúpanie (P12)', (tester) async {
    final steps = [for (var k = 0; k <= 700; k++) 'K;${k * 600};1'].join('\n');
    await tester.pumpWidget(tile('S;0;0;60\n$steps\nE;600000;INDOOR;still\n'));
    expect(find.text('7 min', findRichText: true), findsOneWidget);
    expect(find.textContaining('celkovo 10:00 min', findRichText: true), findsOneWidget);
    expect(find.text('701', findRichText: true), findsOneWidget);
    expect(find.textContaining('km', findRichText: true), findsNothing);
    expect(find.text('Stúpanie'), findsNothing);
  });

  testWidgets('pohyb bez GPS ukáže len čas a kroky', (tester) async {
    const text = 'S;0;0;60\nK;5000;700\nE;600000;UNPLACED;still\n';
    expect(trackTitle(Track.parse('x', text)), 'Pohyb bez GPS');
    await tester.pumpWidget(tile(text));
    expect(find.text('700', findRichText: true), findsOneWidget);
    expect(find.textContaining('km', findRichText: true), findsNothing);
  });

  testWidgets('ručný záznam bez opustenia domu sa pýta (P12)', (tester) async {
    bool? kept;
    await tester.pumpWidget(tile('S;0;1;60\nE;600000;ASK;user\n', onDecide: (k) => kept = k));
    await tester.tap(find.text('Len čas a kroky'));
    expect(kept, isFalse);
  });

  testWidgets('trasa ukáže miestny čas, kilometre a chýbajúci barometer', (tester) async {
    await tester.pumpWidget(tile('S;0;0;60\nP;0;10.0;20.0;5;;\nP;600000;10.009;20.0;5;;\nE;600000;WALK;still\n'));
    expect(find.text('1:00 – 1:10\n10:00 min v pohybe\ncelkovo 10:00 min', findRichText: true), findsOneWidget);
    expect(find.text('1,0 km', findRichText: true), findsOneWidget);
    expect(find.text('nezmerané'), findsOneWidget);
    expect(find.text('zadať váhu'), findsOneWidget);
    expect(find.text('Výškový profil'), findsNothing);
  });

  testWidgets('chýbajúca váha sa dá zadať ťuknutím na energiu', (tester) async {
    const text = 'S;0;0;60\nP;0;10.0;20.0;5;;\nP;600000;10.009;20.0;5;;\nE;600000;WALK;still\n';
    double? saved;
    await tester.pumpWidget(tile(text, onWeight: (kg) => saved = kg));
    await tester.tap(find.text('Energia'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '98,4');
    await tester.pump();
    await tester.tap(find.text('Uložiť'));
    await tester.pumpAndSettle();
    expect(saved, 98.4);
  });

  testWidgets('energia bez barometra prizná, že ráta rovinu', (tester) async {
    const text = 'S;0;0;60\nP;0;10.0;20.0;5;;\nP;600000;10.009;20.0;5;;\nE;600000;WALK;still\n';
    await tester.pumpWidget(tile(text, kcal: 59.6));
    expect(find.text('60 kcal', findRichText: true), findsOneWidget);
    expect(find.textContaining('ako po rovine'), findsOneWidget);
  });

  testWidgets('váha sa dá zadať s čiarkou, nezmysel nie', (tester) async {
    double? saved;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) =>
              TextButton(onPressed: () async => saved = await askWeight(context, null), child: const Text('váha')),
        ),
      ),
    );
    await tester.tap(find.text('váha'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '984');
    await tester.pump();
    await tester.tap(find.text('Uložiť'));
    await tester.pumpAndSettle();
    expect(saved, isNull);
    await tester.enterText(find.byType(TextField), '98,4');
    await tester.pump();
    await tester.tap(find.text('Uložiť'));
    await tester.pumpAndSettle();
    expect(saved, 98.4);
  });

  testWidgets('bicykel má energiu ako chôdza, kroky neukazuje', (tester) async {
    const text = 'S;0;1;60\nA;BIKE\nP;0;10.0;20.0;5;;\nP;600000;10.009;20.0;5;;\nE;600000;WALK;still\n';
    expect(trackTitle(Track.parse('x', text)), 'Bicykel');
    await tester.pumpWidget(tile(text));
    expect(find.text('zadať váhu'), findsOneWidget);
    expect(find.textContaining('jazdu bez motora'), findsOneWidget);
    expect(find.text('Kroky'), findsNothing);
  });

  testWidgets('pred záznamom sa dá zvoliť, ako sa ide', (tester) async {
    tester.view.physicalSize = const Size(320, 560);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    Sport? chosen;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) =>
              TextButton(onPressed: () async => chosen = await askSport(context), child: const Text('von')),
        ),
      ),
    );
    await tester.tap(find.text('von'));
    await tester.pumpAndSettle();
    expect(find.text('Pešo'), findsOneWidget);
    await tester.tap(find.text('Na kolobežke'));
    await tester.pumpAndSettle();
    expect(chosen, Sport.scooter);
    expect(tester.takeException(), isNull);
  });

  testWidgets('trasa ukáže rýchlosť, priemer a zastávky', (tester) async {
    tester.view.physicalSize = const Size(320, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final text = [
      'S;0;0;60',
      // 10 min chôdze rýchlosťou 5,4 km/h, uprostred minúta státia
      for (var s = 0, north = 0; s <= 600; s += 5) ...[
        'P;${s * 1000};${10 + (s > 300 && s <= 360 ? north : north += 1) * 7.5 / 111194.93};20.0;5;;'
            '${s > 300 && s <= 360 ? 0.0 : 1.5}',
        if (s < 300 || s > 360)
          for (var k = 0; k < 9; k++) 'K;${s * 1000 + k * 550};1',
      ],
      'E;600000;WALK;still',
    ].join('\n');
    await tester.pumpWidget(tile(text));
    expect(find.text('5 km/h', findRichText: true), findsOneWidget);
    expect(find.text('5,5 km/h', findRichText: true), findsOneWidget);
    expect(find.text('Státie'), findsOneWidget);
    expect(find.textContaining(RegExp(r'^1:0\d min$'), findRichText: true), findsOneWidget);
    expect(find.text('1 zastávka'), findsOneWidget);
    expect(find.textContaining('chôdza'), findsOneWidget);
    expect(find.textContaining('beh'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  test('čas s hodinami aj bez nich', () {
    expect(clock(const Duration(seconds: 62)), '1:02 min');
    expect(clock(const Duration(hours: 1, minutes: 2, seconds: 5)), '1:02:05 h');
  });

  testWidgets('pluhovanie na štvorkolke sa ukáže ako jazda bez kilometrov', (tester) async {
    final lines = [
      'S;0;0;60',
      for (var s = 0; s <= 300; s += 5) ...['P;${s * 1000};${10 + s * 2.5 / 111194.93};20.0;5;;2.5', 'K;${s * 1000};3'],
      'E;300000;WALK;vehicle',
    ];
    await tester.pumpWidget(tile(lines.join('\n'), kcal: 0));
    expect(trackTitle(Track.parse('x', lines.join('\n'))), 'Jazda');
    expect(find.text('jazda 5:00 min'), findsOneWidget);
    expect(find.textContaining('vyzerá ako jazda'), findsOneWidget);
    expect(find.textContaining('0,00', findRichText: true), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('legenda: na kolesách sú hranice, zmiešaný deň má všeobecné slová', () {
    expect(bandLabel(Band.fast, [Sport.walk]), 'beh');
    expect(bandLabel(Band.fast, [Sport.bike]), 'nad 20 km/h');
    expect(bandLabel(Band.fast, [Sport.bike, Sport.walk]), 'rýchlo');
  });

  test('tisícky oddelí medzera', () {
    expect(grouped(700), '700');
    expect(grouped(7140), '7\u00A0140');
    expect(grouped(1234567), '1\u00A0234\u00A0567');
  });
}
