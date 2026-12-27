import 'package:befitting/tracking.dart';
import 'package:befitting/tracking_page.dart';
import 'package:befitting_core/befitting_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const ok = {
  'enabled': true, 'needsService': false, 'serviceRunning': false, 'state': 'IDLE',
  'location': true, 'background': true, 'activity': true, 'notifications': true,
  'battery': true, 'gpsOn': true, 'stepCounter': true, 'barometer': true,
};

Widget tile(String text, {void Function(bool)? onDecide}) => MaterialApp(
  home: Scaffold(body: TrackTile(Track.parse('x', text), onDelete: () {}, onDecide: onDecide ?? (_) {})),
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

  test('zastavenie systémom je viditeľné (P6)', () {
    expect(TrackingStatus({...ok, 'needsService': true}).headline, 'Sledovanie zastavil systém');
    expect(TrackingStatus({...ok, 'enabled': false}).headline, 'Automatické sledovanie je vypnuté');
  });

  testWidgets('pohyb doma neukazuje vzdialenosť ani stúpanie (P12)', (tester) async {
    await tester.pumpWidget(tile('S;0;0;60\nK;5000;700\nE;600000;INDOOR;still\n'));
    expect(find.textContaining('Pohyb doma'), findsOneWidget);
    expect(find.text('10 min · 700 krokov'), findsOneWidget);
  });

  testWidgets('ručný záznam bez opustenia domu sa pýta (P12)', (tester) async {
    bool? kept;
    await tester.pumpWidget(tile('S;0;1;60\nE;600000;ASK;user\n', onDecide: (k) => kept = k));
    await tester.tap(find.text('Len čas a kroky'));
    expect(kept, isFalse);
  });

  testWidgets('trasa ukáže miestny čas, kilometre a chýbajúci barometer', (tester) async {
    await tester.pumpWidget(tile('S;0;0;60\nP;0;10.0;20.0;5;;\nP;600000;10.009;20.0;5;;\nE;600000;WALK;still\n'));
    expect(find.text('1. 1. 01:00 · Trasa'), findsOneWidget);
    expect(find.text('10 min · 1,00 km · stúpanie nezmerané · 0 krokov'), findsOneWidget);
  });
}
