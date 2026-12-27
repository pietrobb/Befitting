import 'package:befitting/scan_page.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

Barcode code(String v, Offset at) => Barcode(
  rawValue: v,
  corners: [
    for (final d in const [Offset(-20, -10), Offset(20, -10), Offset(20, 10), Offset(-20, 10)]) at + d,
  ],
);

void main() {
  const image = Size(720, 1280);

  test('z viacerých kódov platí ten najbližšie k stredu', () {
    final codes = [
      code('A', const Offset(100, 200)),
      code('B', const Offset(370, 650)),
      code('C', const Offset(600, 1100)),
    ];
    expect(nearestToCenter(codes, image)?.rawValue, 'B');
    expect(nearestToCenter(codes, Size.zero)?.rawValue, 'A');
    expect(nearestToCenter([const Barcode(rawValue: ' '), codes.last], image)?.rawValue, 'C');
    expect(nearestToCenter(const [], image), isNull);
  });

  test('kód sa vezme až po podržaní, iný kód alebo prestávka začne odznova', () {
    final aim = AimHold();
    final start = DateTime(2026, 12, 28);
    DateTime at(int ms) => start.add(Duration(milliseconds: ms));
    expect(aim.see('A', at(0)), isFalse);
    expect(aim.see('A', at(250)), isFalse);
    expect(aim.see('B', at(500)), isFalse, reason: 'prešlo sa na vedľajší obal');
    expect(aim.see('B', at(750)), isFalse);
    expect(aim.lost(at(1400)), isFalse);
    expect(aim.lost(at(1500)), isTrue);
    expect(aim.see('B', at(1500)), isFalse, reason: 'medzitým bol mimo obrazu');
    expect(aim.see('B', at(2000)), isTrue);
  });
}
