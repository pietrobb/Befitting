import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:befitting_core/befitting_core.dart';
import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:test/test.dart';

String b64(List<int> b) => base64Url.encode(b).replaceAll('=', '');
List<int> bytes(BigInt n) => [
  for (var i = (n.bitLength + 7) ~/ 8 - 1; i >= 0; i--) ((n >> (8 * i)) & BigInt.from(255)).toInt(),
];

/// Kľúč len pre test, aby sa podpis overoval naozaj.
class TestKey {
  TestKey() {
    BigInt prime() {
      while (true) {
        var p = BigInt.one;
        for (var i = 0; i < 1023; i++) {
          p = (p << 1) | BigInt.from(i == 0 || i == 1022 || _r.nextBool() ? 1 : 0);
        }
        final composite = [2, 3, 5, 7, 11, 13].any((a) => BigInt.from(a).modPow(p - BigInt.one, p) != BigInt.one);
        if (!composite && (p - BigInt.one).gcd(e) == BigInt.one) return p;
      }
    }

    final p = prime(), q = prime();
    n = p * q;
    _d = e.modInverse((p - BigInt.one) * (q - BigInt.one));
  }

  static final _r = Random(7);
  static final e = BigInt.from(65537);
  late final BigInt n, _d;

  String sign(Map<String, Object?> claims) {
    final text = '${b64(utf8.encode('{"alg":"RS256","kid":"k1"}'))}.${b64(utf8.encode(jsonEncode(claims)))}';
    final size = (n.bitLength + 7) ~/ 8;
    final tail = [
      0,
      ...[48, 49, 48, 13, 6, 9, 96, 134, 72, 1, 101, 3, 4, 2, 1, 5, 0, 4, 32],
      ...sha256.convert(ascii.encode(text)).bytes,
    ];
    final block = [0, 1, ...List.filled(size - 2 - tail.length, 255), ...tail];
    final s = bytes(block.fold(BigInt.zero, (a, x) => (a << 8) | BigInt.from(x)).modPow(_d, n));
    return '$text.${b64([...List.filled(size - s.length, 0), ...s])}';
  }
}

void main() {
  final key = TestKey();
  final now = DateTime(2026, 12, 28, 12);
  const host = 'urn:uuid:1';

  late List<Map<String, String>> forms;
  late Map<String, String> asked;
  late Map<String, Object?> Function(Map<String, Object?> claims) forge;
  var scope = '';
  var tokenError = '';

  setUp(() {
    forms = [];
    asked = {};
    forge = (c) => c;
    scope = 'openid offline_access chatgpt.tokens.use.direct';
    tokenError = '';
  });

  ChatGptAuth auth() => ChatGptAuth(
    now: () => now,
    client: MockClient((r) async {
      if (r.url.path.endsWith('jwks.json')) {
        return http.Response(
          jsonEncode({
            'keys': [
              {'kty': 'RSA', 'kid': 'k1', 'n': b64(bytes(key.n)), 'e': b64(bytes(TestKey.e))},
            ],
          }),
          200,
        );
      }
      forms.add(r.bodyFields);
      if (r.url.path.endsWith('revoke')) return http.Response('', 200);
      if (tokenError.isNotEmpty) return http.Response(jsonEncode({'error': tokenError}), 400);
      return http.Response(
        jsonEncode({
          'access_token': 'pristup${forms.length}',
          'refresh_token': 'obnova${forms.length}',
          'expires_in': 3600,
          'scope': scope,
          'id_token': key.sign(
            forge({
              'iss': 'https://auth.openai.com',
              'aud': 'oaiapp_1',
              'sub': 'user-1',
              'email': 'ja@example.com',
              'nonce': asked['nonce'],
              'exp': now.millisecondsSinceEpoch ~/ 1000 + 600,
            }),
          ),
        }),
        200,
      );
    }),
  );

  /// Prehliadač: prihlási sa a vráti sa na adresu, ktorú appka zadala.
  Future<void> Function(Uri) browser([Map<String, String>? answer]) => (url) async {
    asked = url.queryParameters;
    final back = Uri.parse(asked['redirect_uri']!);
    final c = http.Client();
    // Cudzie volanie bez správneho state nič nezmení.
    final foreign = await c.get(back.replace(queryParameters: {'code': 'cudzi', 'state': 'zly', 'client_id': 'x'}));
    expect(foreign.statusCode, 404);
    final r = await c.get(
      back.replace(
        queryParameters: {
          ...answer ?? {'code': 'kod', 'client_id': 'oaiapp_1'},
          'state': asked['state']!,
        },
      ),
    );
    expect((r.statusCode, r.body.contains('&lt;Hotovo')), (200, true));
    c.close();
  };

  Future<ChatGptAccount> signIn({Map<String, String>? answer, ChatGptAccount? known}) =>
      auth().signIn(hostId: host, openBrowser: browser(answer), known: known, donePage: '<Hotovo');

  Matcher fails(SignInFailure f) => throwsA(isA<SignInException>().having((e) => e.failure, 'failure', f));

  test('prvé prihlásenie: registruje appku, overí totožnosť a vymení kód', () async {
    final a = await signIn();
    expect(
      (asked['client_id'], asked['agent_name_hint'], asked['ext_agent_host_id']),
      ('dynamic_agent_client', 'Befitting', host),
    );
    expect(asked['redirect_uri'], matches(r'^http://127\.0\.0\.1:\d+/auth/callback$'));
    final form = forms.single;
    expect((form['client_id'], form['code'], form['redirect_uri']), ('oaiapp_1', 'kod', asked['redirect_uri']));
    expect(b64(sha256.convert(ascii.encode(form['code_verifier']!)).bytes), asked['code_challenge']);
    expect((a.clientId, a.email, a.access, a.signedIn), ('oaiapp_1', 'ja@example.com', 'pristup1', true));
    expect(a.staleAt(now.add(const Duration(minutes: 54))), isFalse);
    expect(a.staleAt(now.add(const Duration(minutes: 56))), isTrue);

    final again = ChatGptAccount.fromJson(jsonDecode(jsonEncode(a)) as Map<String, dynamic>);
    expect(again.toJson(), a.toJson());
  });

  test('ďalšie prihlásenie použije tú istú registráciu', () async {
    final first = await signIn();
    final again = await signIn(answer: {'code': 'kod'}, known: first.signedOut);
    expect((asked['client_id'], asked['agent_name_hint'], asked['login_hint']), ('oaiapp_1', null, 'ja@example.com'));
    expect(again.clientId, 'oaiapp_1');
  });

  test('podvrhnutá totožnosť sa neprijme', () async {
    for (final wrong in [
      {'nonce': 'iny'},
      {'aud': 'ina-appka'},
      {'iss': 'https://example.com'},
      {'exp': 1},
    ]) {
      forge = (c) => {...c, ...wrong};
      await expectLater(signIn(), fails(SignInFailure.failed), reason: '$wrong');
    }
    final message = ascii.encode('správa'.replaceAll('á', 'a'));
    final token = key.sign({}).split('.');
    expect(rs256(message, base64Url.decode(base64Url.normalize(token[2])), bytes(key.n), bytes(TestKey.e)), isFalse);
  });

  test('odmietnutie, chýbajúci súhlas s predplatným a zrušenie', () async {
    await expectLater(signIn(answer: {'error': 'access_denied'}), fails(SignInFailure.cancelled));
    expect(forms, isEmpty);
    scope = 'openid';
    await expectLater(signIn(), fails(SignInFailure.planNotAllowed));

    final a = auth();
    late String address;
    final waiting = a.signIn(
      hostId: host,
      openBrowser: (url) async {
        address = url.queryParameters['redirect_uri']!;
        a.cancel();
      },
    );
    await expectLater(waiting, fails(SignInFailure.cancelled));
    // Server sa zatvára bez čakania, macOS vtedy vie vrátiť aj holý OSError.
    await expectLater(
      Socket.connect('127.0.0.1', Uri.parse(address).port),
      throwsA(anyOf(isA<SocketException>(), isA<OSError>())),
    );
  });

  test('obnova vymení oba tokeny, skončené prihlásenie sa ohlási', () async {
    final first = await signIn();
    final next = await auth().refresh(first);
    expect((forms.last['refresh_token'], next.access, next.refresh), ('obnova1', 'pristup2', 'obnova2'));
    tokenError = 'refresh_token_expired';
    await expectLater(
      auth().refresh(next),
      throwsA(isA<LlmException>().having((e) => e.failure, 'failure', LlmFailure.unauthorized)),
    );
  });

  test('odhlásenie zruší token aj u OpenAI', () async {
    final a = await signIn();
    expect(await auth().signOut(a), isTrue);
    expect((forms.last['token'], a.signedOut.signedIn, a.signedOut.clientId), ('obnova1', false, 'oaiapp_1'));
  });
}
