import 'dart:convert';
import 'dart:io';

import 'package:befitting_core/befitting_core.dart';
import 'package:befitting_core/database.dart' show FoodGroup;
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:test/test.dart';

void main() {
  test('čiarový kód: kontrolná číslica, medzery, doplnenie nuly', () {
    expect(productCode('3017620422003'), '3017620422003');
    expect(productCode('3017 6204 22003'), '3017620422003');
    expect(productCode('3017620422004'), isNull);
    expect(productCode('036000291452'), '0036000291452');
    expect(productCode('96385074'), '96385074');
    expect(productCode('96385075'), isNull);
    expect(productCode('jogurt'), isNull);
    expect(productCode('12345'), isNull);
  });

  test('kód z váhy v predajni sa pozná, krátky kód obchodu je bežný výrobok', () {
    expect(isStoreCode('2000000000008'), isTrue);
    expect(isStoreCode('0212345678901'), isTrue);
    expect(isStoreCode('3017620422003'), isFalse);
    expect(isStoreCode('20005733'), isFalse);
  });

  // Tvar odpovedí je zo skutočného API, december 2026.
  test('výrobok s úplnými hodnotami', () {
    final p = parseProduct('3017620422003', {
      'brands': 'Ferrero, Nutella',
      'product_name': 'Nutella',
      'quantity': '400 g e',
      'product_quantity': 400,
      'product_quantity_unit': 'g',
      'nutriments': {
        'energy-kcal_100g': 539,
        'proteins_100g': 6.3,
        'carbohydrates_100g': 57.5,
        'fat_100g': 30.9,
        'fiber_100g': 0,
        'salt_100g': 0.107,
      },
    });
    expect((p.title, p.drink, p.pack, p.per100!.kcal, p.per100!.fat), ('Nutella, Ferrero', false, 400, 539, 30.9));
    expect(p.per100!.salt, 0.107);
  });

  test('skupina podľa kategórií databázy', () {
    FoodGroup? group(List<String> tags) => parseProduct('1', {
      'categories_tags': [for (final t in tags) 'en:$t'],
    }).group;
    expect(
      group(['plant-based-foods', 'nuts-and-their-products', 'fats', 'vegetable-oils', 'walnut-oils']),
      FoodGroup.fats,
    );
    expect(group(['dairies', 'cheeses', 'gouda']), FoodGroup.cheese);
    expect(group(['seafood', 'fishes', 'canned-tunas']), FoodGroup.fish);
    expect(group(['spreads', 'legume-butters', 'peanut-butters']), FoodGroup.nuts);
    expect(group(['breakfasts', 'spreads', 'sweet-spreads', 'hazelnut-spreads']), FoodGroup.sweets);
    expect(group(['cereals-and-their-products', 'breads', 'flatbreads', 'tortillas']), FoodGroup.bread);
    expect(group(['meats-and-their-products', 'prepared-meats', 'hams']), FoodGroup.meat);
    expect(group(['beverages', 'nuts-and-their-products', 'nut-based-drinks']), FoodGroup.other);
    expect(group(['meals', 'pizzas']), FoodGroup.other);
    expect(group(['dairies', 'desserts', 'yogurts']), isNull);
    expect(parseProduct('1', const {}).group, isNull);
  });

  test('značka sa v názve neopakuje', () {
    String? title(String name, String brands) => parseProduct('1', {'product_name': name, 'brands': brands}).title;
    expect(title('Coca-Cola Original', 'COCA-COLA SERVICES SA/NV'), 'Coca-Cola Original');
    expect(title('Tvaroh', 'Rajo'), 'Tvaroh, Rajo');
  });

  test('pivo: alkohol je v percentách objemu, nie v gramoch', () {
    final p = parseProduct('5410228142218', {
      'brands': 'Leffe, InBev',
      'product_name': 'Leffe Blonde',
      'quantity': '33 cl',
      'product_quantity': '330',
      'nutriments': {
        'alcohol_100g': 6.6,
        'alcohol_unit': '% vol',
        'energy-kcal_100g': 58,
        'proteins_100g': 0.4,
        'carbohydrates_100g': 5.4,
        'fat_100g': 0,
      },
    });
    expect((p.title, p.drink, p.pack), ('Leffe Blonde', true, 330));
    expect(p.per100!.alcohol, closeTo(5.21, 0.01));
  });

  test('neúplné a nezmyselné hodnoty sa nedopĺňajú nulami', () {
    Nutrients? per100(Map<String, Object?> n) => parseProduct('1', {'nutriments': n}).per100;
    const full = {'energy-kcal_100g': 100, 'proteins_100g': 5, 'carbohydrates_100g': 10, 'fat_100g': 4};
    expect(per100(full)!.kcal, 100);
    expect(per100({...full}..remove('proteins_100g')), isNull);
    expect(per100({...full}..remove('energy-kcal_100g')), isNull);
    expect(per100({...full, 'energy-kcal_100g': 5390}), isNull);
    expect(per100({...full, 'fat_100g': 95}), isNull);
    expect(per100({...full, 'energy-kcal_100g': null, 'energy-kj_100g': 418.4})!.kcal, closeTo(100, 0.01));
    expect(parseProduct('1', const {}).title, isNull);
  });

  group('čítanie', () {
    FoodFacts facts(Future<http.Response> Function(http.Request) reply) => FoodFacts(client: MockClient(reply));
    http.Response json(Object body, int status) =>
        http.Response.bytes(utf8.encode(jsonEncode(body)), status, headers: {'content-type': 'application/json'});
    Matcher fails(LookupFailure f) => throwsA(isA<LookupException>().having((e) => e.failure, 'dôvod', f));

    test('posiela len kód a predstaví sa', () async {
      late http.Request sent;
      final p = await facts((r) async {
        sent = r;
        return json({
          'product': {'product_name_sk': 'Bryndza', 'product_name': 'Sheep cheese'},
        }, 200);
      }).product('3017620422003');
      expect(p!.title, 'Bryndza');
      expect(sent.url.path, '/api/v3.4/product/3017620422003');
      expect(sent.headers['user-agent'], startsWith('Befitting/'));
    });

    test('neznámy výrobok, výpadok a bez internetu sú tri rôzne veci', () async {
      expect(await facts((_) async => json({'status': 'failure'}, 404)).product('1'), isNull);
      await expectLater(facts((_) async => http.Response('<html>', 503)).product('1'), fails(LookupFailure.busy));
      await expectLater(
        facts((_) async => throw const SocketException('x')).product('1'),
        fails(LookupFailure.offline),
      );
    });

    test('najviac 15 čítaní za minútu', () async {
      var calls = 0;
      final f = facts((_) async {
        calls++;
        return json({'status': 'failure'}, 404);
      });
      for (var i = 0; i < 15; i++) {
        await f.product('$i');
      }
      await expectLater(f.product('x'), fails(LookupFailure.busy));
      expect(calls, 15);
    });
  });
}
