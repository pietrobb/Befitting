import 'package:befitting/sport.dart';
import 'package:befitting/track_art.dart';
import 'package:befitting/tracking.dart';
import 'package:befitting/track_view.dart';
import 'package:befitting/weight_row.dart';
import 'package:befitting_core/befitting_core.dart';
import 'package:flutter/material.dart';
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

  testWidgets('kroky dnes sa zmestia aj na úzky displej', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: StepsToday(123456))));
    expect(find.text('123\u00A0456'), findsOneWidget);
    expect(tester.takeException(), isNull);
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
    await tester.pumpWidget(tile('S;0;0;60\nK;5000;700\nE;600000;INDOOR;still\n'));
    expect(find.text('10 min', findRichText: true), findsOneWidget);
    expect(find.text('700', findRichText: true), findsOneWidget);
    expect(find.textContaining('km', findRichText: true), findsNothing);
    expect(find.text('Stúpanie'), findsNothing);
  });

  testWidgets('pohyb bez GPS ukáže len čas a kroky', (tester) async {
    const text = 'S;0;0;60\nK;5000;700\nE;600000;UNPLACED;still\n';
    expect(trackTitle(Track.parse('x', text)), 'Pohyb bez GPS');
    await tester.pumpWidget(tile(text));
    expect(find.text('10 min', findRichText: true), findsOneWidget);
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
    expect(find.text('1. 1. 1:00\n10 min'), findsOneWidget);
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
        home: Scaffold(body: WeightRow(null, onChanged: (kg) => saved = kg)),
      ),
    );
    await tester.tap(find.byType(WeightRow));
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

  testWidgets('bicykel nepýta váhu a neukazuje kroky ani energiu', (tester) async {
    const text = 'S;0;1;60\nA;BIKE\nP;0;10.0;20.0;5;;\nP;600000;10.009;20.0;5;;\nE;600000;WALK;still\n';
    expect(trackTitle(Track.parse('x', text)), 'Bicykel');
    await tester.pumpWidget(tile(text));
    expect(find.text('zatiaľ nerátam'), findsOneWidget);
    expect(find.text('zadať váhu'), findsNothing);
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

  test('tisícky oddelí medzera', () {
    expect(grouped(700), '700');
    expect(grouped(7140), '7\u00A0140');
    expect(grouped(1234567), '1\u00A0234\u00A0567');
  });
}
