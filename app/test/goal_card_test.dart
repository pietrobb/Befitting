import 'package:befitting/goal_card.dart';
import 'package:befitting_core/befitting_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Hodina chôdze po rovine rýchlosťou 5 km/h.
Track walk(int month, int day, {String sport = 'WALK'}) {
  final start = DateTime.utc(2026, month, day, 10).millisecondsSinceEpoch;
  return Track.parse(
    'x',
    [
      'S;$start;0;60',
      'A;$sport',
      for (var s = 0; s <= 3600; s += 5) 'P;${start + s * 1000};${10 + s * 5000 / 3600 / 111194.93};20.0;5;;1.4',
      'E;${start + 3600000};WALK;still',
    ].join('\n'),
  );
}

void main() {
  DateTime? opened;

  Future<void> show(WidgetTester tester, List<Track> tracks, {DateTime? day}) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: GoalCard(
              tracks,
              day: day ?? DateTime.utc(2026, 12, 27),
              today: DateTime.utc(2026, 12, 27),
              onDay: (d) => opened = d,
            ),
          ),
        ),
      ),
    );
  }

  testWidgets('ukáže týždenný cieľ a kilometre len za zvolené obdobie', (tester) async {
    await show(tester, [walk(12, 27), walk(12, 10), walk(5, 1), walk(12, 26, sport: 'BIKE')]);
    expect(find.text('120 z 150 bodov', findRichText: true), findsOneWidget);
    expect(find.text('Do cieľa zostáva 30 bodov.'), findsOneWidget);
    expect(find.text('5,0 km'), findsOneWidget);
    expect(find.text('pešo vonku, na kolesách a inak 5,0 km'), findsOneWidget);
    await tester.tap(find.text('Mesiac'));
    await tester.pump();
    expect(find.text('10,0 km'), findsOneWidget);
    await tester.tap(find.text('Rok'));
    await tester.pump();
    expect(find.text('15,0 km'), findsOneWidget);
    expect(find.text('120 z 150 bodov', findRichText: true), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('splnený cieľ a prázdny začiatok', (tester) async {
    await show(tester, [walk(12, 25), walk(12, 26), walk(12, 27)]);
    expect(find.text('Cieľ na tento týždeň je splnený.'), findsOneWidget);
    await show(tester, const []);
    expect(find.text('Do cieľa zostáva 150 bodov.'), findsOneWidget);
    expect(find.text('0,00 km'), findsOneWidget);
  });

  testWidgets('starší deň ukáže celý svoj týždeň a dni sa dajú otvoriť', (tester) async {
    await show(tester, [walk(12, 27), walk(11, 30), walk(12, 4), walk(12, 5)], day: DateTime.utc(2026, 11, 30));
    expect(find.text('Týždeň 30. 11. – 6. 12.'), findsOneWidget);
    expect(find.text('Cieľ bol splnený.'), findsOneWidget);
    expect(find.text('15,0 km'), findsOneWidget);
    await tester.tap(find.text('Mesiac'));
    await tester.pump();
    expect(find.text('pešo vonku, november 2026'), findsOneWidget);
    await tester.tap(find.text('Pi'));
    expect(opened, DateTime.utc(2026, 12, 4));
    await tester.tap(find.byTooltip('Predchádzajúci týždeň'));
    expect(opened, DateTime.utc(2026, 11, 23));
    expect(tester.takeException(), isNull);
  });

  testWidgets('budúci deň ani týždeň sa otvoriť nedá', (tester) async {
    opened = null;
    await show(tester, const [], day: DateTime.utc(2026, 12, 27));
    await tester.tap(find.byTooltip('Nasledujúci týždeň'));
    expect(opened, isNull);
  });

  testWidgets('vysvetlenie bodov sa zmestí na malý displej', (tester) async {
    await show(tester, const []);
    await tester.tap(find.byTooltip('Ako sa rátajú body'));
    await tester.pumpAndSettle();
    expect(find.text('Body za námahu'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('skloňovanie bodov', () {
    expect([1, 3, 5, 22].map(points), ['1 bod', '3 body', '5 bodov', '22 bodov']);
  });
}
