import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:befitting_core/befitting_core.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:test/test.dart';

String answer(Map<String, Object?> per100, {Object? name = 'Tvaroh', Object? language = 'sk'}) => jsonEncode({
  'name': name,
  'language': language,
  'brand': 'Rajo',
  'quantity': '250 g',
  'drink': false,
  'per_100': per100,
});

const curd = {'kcal': 98, 'kj': 412, 'fat': 3.5, 'saturated': 2.3, 'carbs': 4, 'sugars': 4, 'protein': 12, 'salt': 0.1};

void main() {
  group('odpoveď AI', () {
    test('čo na obale nevidno, zostane prázdne a nie je nula', () {
      final l = parseLabel(answer({...curd, 'fiber': null}));
      expect(l.values.containsKey(LabelValue.fiber), isFalse);
      expect((l.name, l.brand, l.values[LabelValue.salt], l.complete), ('Tvaroh', 'Rajo', 0.1, true));
      expect(parseLabel(answer({...curd, 'protein': null})).complete, isFalse);
      expect(parseLabel(answer(const {}, name: null)).per100, isNull);
    });

    test('nezmysel sa vráti modelu', () {
      for (final bad in [
        {...curd, 'kj': 142},
        {...curd, 'fat': 350},
        {...curd, 'saturated': 5},
        {...curd, 'carbs': 95},
        {...curd, 'protein': '12 g'},
      ]) {
        expect(() => parseLabel(answer(bad)), throwsFormatException, reason: '$bad');
      }
      expect(() => parseLabel('neviem'), throwsFormatException);
    });

    test('energia len v kJ sa prepočíta, čudný kód jazyka sa zahodí', () {
      final l = parseLabel(answer({...curd, 'kcal': null}, language: 'slovak'));
      expect((l.values[LabelValue.kcal], l.language), (98, null));
    });
  });

  test('kalórie, ktoré nesedia so živinami, stoja za kontrolu', () {
    ProductLabel of(double kcal) => ProductLabel(
      name: 'x',
      values: {LabelValue.kcal: kcal, LabelValue.fat: 3.5, LabelValue.carbs: 4, LabelValue.protein: 12},
    );
    expect(of(98).energyFits, isTrue);
    expect(of(198).energyFits, isFalse);
  });

  test('obsah balenia', () {
    expect(['250 g', '0,5 l', '6 x 330 ml', '1 kg', '33 cl', '400 g e', 'veľké', null].map(packSize), [
      250,
      500,
      1980,
      1000,
      330,
      400,
      null,
      null,
    ]);
  });

  test('uloženie do frontu nič nestratí', () {
    final l = parseLabel(answer(curd));
    expect(ProductLabel.fromJson(jsonDecode(jsonEncode(l)) as Map<String, dynamic>).toJson(), l.toJson());
  });

  group('zápis', () {
    const me = (user: 'jano', password: 'tajné & heslo');
    final sent = <(String, String)>[];
    FoodFacts facts(Object reply, [int status = 200]) => FoodFacts(
      client: MockClient((r) async {
        sent.add((r.url.path, utf8.decode(r.bodyBytes, allowMalformed: true)));
        return http.Response.bytes(utf8.encode(reply is String ? reply : jsonEncode(reply)), status);
      }),
    );
    String? field(String name) =>
        RegExp('name="${RegExp.escape(name)}"(?:\r\n[^\r]+)*\r\n\r\n([^\r]*)').firstMatch(sent.last.$2)?[1];
    Matcher fails(LookupFailure f) => throwsA(isA<LookupException>().having((e) => e.failure, 'dôvod', f));
    const ok = {'status': 1, 'status_verbose': 'fields saved'};
    setUp(sent.clear);

    test('nový výrobok ide celý, prázdna vláknina sa neposiela', () async {
      await facts(ok).saveProduct(me, '3017620422003', parseLabel(answer(curd)), known: null, install: 'abc');
      expect(sent.single.$1, '/cgi/product_jqm2.pl');
      expect(
        [
          'user_id', 'password', 'code', 'lang', 'product_name_sk', 'add_brands', 'quantity', //
          'nutrition_data_per', 'nutriment_energy-kcal', 'nutriment_proteins', 'nutriment_fat', 'app_uuid',
        ].map(field),
        ['jano', 'tajné & heslo', '3017620422003', 'sk', 'Tvaroh', 'Rajo', '250 g', '100g', '98', '12', '3.5', 'abc'],
      );
      expect((field('nutriment_fiber'), field('brands')), (null, null));
    });

    test('údaje od iných sa neprepíšu a úplný výrobok sa neposiela vôbec', () async {
      const partial = Product('1', name: 'Curd', quantity: '250 g');
      await facts(ok).saveProduct(me, '1', parseLabel(answer(curd)), known: partial, install: 'abc');
      expect((field('product_name_sk'), field('quantity'), field('lang')), (null, null, null));
      expect((field('add_brands'), field('nutriment_salt')), ('Rajo', '0.1'));
      sent.clear();
      const full = Product('1', name: 'Curd', brand: 'Rajo', quantity: '250 g', per100: Nutrients(kcal: 98));
      await facts(ok).saveProduct(me, '1', parseLabel(answer(curd)), known: full, install: 'abc');
      expect(sent, isEmpty);
    });

    test('fotka, ktorú databáza už má, nie je chyba', () async {
      final jpeg = Uint8List.fromList([1, 2, 3]);
      await facts({'status': 'status ok', 'imgid': 5}).savePhoto(me, '1', LabelPhoto.front, 'sk', jpeg);
      expect((sent.single.$1, field('imagefield')), ('/cgi/product_image_upload.pl', 'front_sk'));
      expect(sent.single.$2, contains('name="imgupload_front_sk"; filename="front_sk.jpg"'));
      await facts({'status': 'status not ok', 'imgid': -3}).savePhoto(me, '1', LabelPhoto.front, 'sk', jpeg);
      await expectLater(
        facts({
          'status': 'status not ok',
          'imgid': -4,
          'error': 'malá',
        }).savePhoto(me, '1', LabelPhoto.front, 'sk', jpeg),
        fails(LookupFailure.rejected),
      );
    });

    test('zlé heslo, výpadok, odmietnutie a bez internetu sú štyri rôzne veci', () async {
      Future<void> save(FoodFacts f) => f.saveProduct(me, '1', parseLabel(answer(curd)), known: null, install: 'abc');
      await expectLater(facts('<html>', 403).signIn(me), fails(LookupFailure.unauthorized));
      await expectLater(save(facts('<html>', 403)), fails(LookupFailure.unauthorized));
      await expectLater(
        save(facts({'status': 0, 'status_verbose': 'no user credentials'})),
        fails(LookupFailure.unauthorized),
      );
      await expectLater(
        save(facts({'status': 0, 'status_verbose': 'Edit against edit rules'})),
        fails(LookupFailure.rejected),
      );
      await expectLater(save(facts('<html>', 503)), fails(LookupFailure.busy));
      await expectLater(save(facts('<html>údržba')), fails(LookupFailure.busy));
      await expectLater(
        save(FoodFacts(client: MockClient((_) async => throw const SocketException('x')))),
        fails(LookupFailure.offline),
      );
    });
  });
}
