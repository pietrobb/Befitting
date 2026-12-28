import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;

import 'llm.dart';

/// Prihlásený účet ChatGPT. Po odhlásení zostane len [clientId], aby sa appka v účte nezaložila druhýkrát.
class ChatGptAccount {
  const ChatGptAccount({
    required this.clientId,
    required this.subject,
    this.email,
    this.idToken,
    this.access,
    this.refresh,
    this.expires,
  });

  factory ChatGptAccount.fromJson(Map<String, dynamic> m) => ChatGptAccount(
    clientId: m['client_id'] as String,
    subject: m['subject'] as String,
    email: m['email'] as String?,
    idToken: m['id_token'] as String?,
    access: m['access_token'] as String?,
    refresh: m['refresh_token'] as String?,
    expires: m['expires'] is int ? DateTime.fromMillisecondsSinceEpoch(m['expires'] as int) : null,
  );

  final String clientId;
  final String subject;
  final String? email;
  final String? idToken;
  final String? access;
  final String? refresh;
  final DateTime? expires;

  bool get signedIn => access != null;

  /// Token platí hodinu. Obnoví sa skôr, aby nevypršal uprostred otázky s fotkami.
  bool staleAt(DateTime now) => expires == null || !now.isBefore(expires!.subtract(const Duration(minutes: 5)));

  ChatGptAccount get signedOut => ChatGptAccount(clientId: clientId, subject: subject, email: email);

  Map<String, Object?> toJson() => {
    'client_id': clientId,
    'subject': subject,
    'email': email,
    'id_token': idToken,
    'access_token': access,
    'refresh_token': refresh,
    'expires': expires?.millisecondsSinceEpoch,
  };
}

enum SignInFailure {
  /// Používateľ prihlásenie zavrel alebo odmietol.
  cancelled,

  /// Prihlásil sa, ale nepovolil appke používať predplatné.
  planNotAllowed,
  offline,
  failed,
}

class SignInException implements Exception {
  const SignInException(this.failure, [this.detail = '']);

  final SignInFailure failure;
  final String detail;

  @override
  String toString() => 'SignInException(${failure.name}): $detail';
}

/// Oficiálne „Sign in with ChatGPT“ pre appky s otvoreným kódom (developers.openai.com/siwc).
///
/// Prihlasuje sa v prehliadači, appka heslo nevidí. Prehliadač sa vráti na adresu v telefóne, na ktorej appka
/// počúva len počas prihlasovania.
class ChatGptAuth {
  ChatGptAuth({http.Client? client, DateTime Function()? now})
    : _http = client ?? http.Client(),
      _now = now ?? DateTime.now;

  static const issuer = 'https://auth.openai.com';
  static const _api = '$issuer/api/accounts';
  static const _resource = 'https://api.openai.com/v1';
  static const _planScope = 'chatgpt.tokens.use.direct';

  final http.Client _http;
  final DateTime Function() _now;
  final _random = Random.secure();

  Completer<Map<String, String>>? _pending;

  /// Zruší čakanie na prehliadač.
  void cancel() {
    final p = _pending;
    if (p != null && !p.isCompleted) p.completeError(const SignInException(SignInFailure.cancelled));
  }

  /// Náhodné označenie telefónu, pre OpenAI musí zostať rovnaké.
  String newHostId() {
    final b = List.generate(16, (_) => _random.nextInt(256));
    b[6] = b[6] & 0x0f | 0x40;
    b[8] = b[8] & 0x3f | 0x80;
    final h = b.map((x) => x.toRadixString(16).padLeft(2, '0')).join();
    return 'urn:uuid:${h.substring(0, 8)}-${h.substring(8, 12)}-${h.substring(12, 16)}-${h.substring(16, 20)}-${h.substring(20)}';
  }

  /// [known] je účet, ktorý sa v tomto telefóne už prihlasoval. [donePage] sa ukáže v prehliadači po návrate.
  Future<ChatGptAccount> signIn({
    required String hostId,
    required Future<void> Function(Uri url) openBrowser,
    ChatGptAccount? known,
    String donePage = 'Befitting',
    Duration timeout = const Duration(minutes: 10),
  }) async {
    cancel();
    final pending = _pending = Completer<Map<String, String>>();
    final state = _secret(), nonce = _secret(), verifier = _secret();
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    try {
      final callback = 'http://127.0.0.1:${server.port}/auth/callback';
      server.listen((r) => _onCallback(r, state, donePage, pending));
      final url = Uri.parse('$_api/authorize').replace(
        queryParameters: {
          'client_id': known?.clientId ?? 'dynamic_agent_client',
          if (known == null) 'agent_name_hint': 'Befitting',
          'ext_agent_host_id': hostId,
          'id_token_hint': ?known?.idToken,
          'login_hint': ?known?.email,
          'response_type': 'code',
          'redirect_uri': callback,
          'scope': 'openid profile email offline_access resource.invoke $_planScope',
          'resource': _resource,
          'state': state,
          'nonce': nonce,
          'code_challenge_method': 'S256',
          'code_challenge': _base64(sha256.convert(ascii.encode(verifier)).bytes),
        },
      );
      // Zrušenie môže prísť skôr, než sa prehliadač otvorí.
      final answer = pending.future.timeout(
        timeout,
        onTimeout: () => throw const SignInException(SignInFailure.cancelled, 'čas vypršal'),
      );
      unawaited(answer.then<void>((_) {}, onError: (_) {}));
      await openBrowser(url);
      final back = await answer;

      if (back['error'] case final error?) {
        throw SignInException(error == 'access_denied' ? SignInFailure.cancelled : SignInFailure.failed, error);
      }
      final clientId = back['client_id'] ?? known?.clientId;
      final code = back['code'];
      if (clientId == null || code == null || clientId == 'dynamic_agent_client') {
        throw const SignInException(SignInFailure.failed, 'neúplná odpoveď');
      }
      if (known != null && clientId != known.clientId) {
        throw const SignInException(SignInFailure.failed, 'iná registrácia');
      }
      final tokens = await _token({
        'grant_type': 'authorization_code',
        'client_id': clientId,
        'code': code,
        'code_verifier': verifier,
        'redirect_uri': callback,
        'resource': _resource,
      });
      final idToken = tokens['id_token'] as String? ?? '';
      final claims = await _verify(idToken, clientId, nonce);
      final subject = claims['sub'] as String;
      if (known != null && subject != known.subject) throw const SignInException(SignInFailure.failed, 'iný účet');
      if (!'${tokens['scope']}'.split(' ').contains(_planScope)) {
        throw const SignInException(SignInFailure.planNotAllowed);
      }
      return _account(
        tokens,
        clientId: clientId,
        subject: subject,
        email: claims['email'] as String?,
        idToken: idToken,
      );
    } on SocketException catch (e) {
      throw SignInException(SignInFailure.offline, e.message);
    } on LlmException catch (e) {
      final offline = e.failure == LlmFailure.offline || e.failure == LlmFailure.timeout;
      throw SignInException(offline ? SignInFailure.offline : SignInFailure.failed, e.detail);
    } finally {
      if (identical(_pending, pending)) _pending = null;
      // Prehliadač ešte dočítava poslednú stránku.
      unawaited(server.close());
    }
  }

  /// Nový token za starý. [LlmFailure.unauthorized] znamená, že sa treba prihlásiť znova.
  Future<ChatGptAccount> refresh(ChatGptAccount a) async {
    final old = a.refresh;
    if (old == null) throw const LlmException(LlmFailure.unauthorized, 'chýba obnovovací token');
    final tokens = await _token({
      'grant_type': 'refresh_token',
      'client_id': a.clientId,
      'refresh_token': old,
      'resource': _resource,
    });
    return _account(
      tokens,
      clientId: a.clientId,
      subject: a.subject,
      email: a.email,
      idToken: tokens['id_token'] as String? ?? a.idToken,
      oldRefresh: old,
    );
  }

  /// Zruší prihlásenie aj u OpenAI, `false` = nepotvrdené, napríklad bez internetu.
  Future<bool> signOut(ChatGptAccount a) async {
    if (a.refresh == null) return true;
    try {
      final r = await _http
          .post(
            Uri.parse('$_api/oauth/revoke'),
            body: {'token': a.refresh, 'token_type_hint': 'refresh_token', 'client_id': a.clientId},
          )
          .timeout(const Duration(seconds: 15));
      return r.statusCode == 200;
    } on Exception {
      return false;
    }
  }

  static Future<void> _onCallback(
    HttpRequest r,
    String state,
    String page,
    Completer<Map<String, String>> pending,
  ) async {
    final q = r.uri.queryParameters;
    // Na adresu v telefóne môže zavolať ktokoľvek v ňom. Bez správneho `state` sa čaká ďalej.
    final ours = r.uri.path == '/auth/callback' && q['state'] == state && (q['iss'] == null || q['iss'] == issuer);
    r.response.statusCode = ours ? 200 : 404;
    if (ours) {
      r.response.headers
        ..contentType = ContentType.html
        ..set('cache-control', 'no-store');
      r.response.write(
        '<!doctype html><meta charset="utf-8"><meta name="viewport" content="width=device-width">'
        '<body style="font:20px sans-serif;margin:3em 1.5em;text-align:center">'
        '${const HtmlEscape().convert(page)}</body>',
      );
    }
    await r.response.close();
    if (ours && !pending.isCompleted) pending.complete(q);
  }

  ChatGptAccount _account(
    Map<String, dynamic> t, {
    required String clientId,
    required String subject,
    required String? email,
    required String? idToken,
    String? oldRefresh,
  }) => ChatGptAccount(
    clientId: clientId,
    subject: subject,
    email: email,
    idToken: idToken,
    access: t['access_token'] as String,
    refresh: t['refresh_token'] as String? ?? oldRefresh,
    expires: _now().add(Duration(seconds: (t['expires_in'] as num? ?? 3600).toInt())),
  );

  Future<Map<String, dynamic>> _token(Map<String, String> form) async {
    final (status, data) = await _call(() => _http.post(Uri.parse('$_api/oauth/token'), body: form));
    if (status == 200 && data['access_token'] is String) return data;
    final error = data['error'];
    final code = '${error is Map ? error['code'] : error}';
    const over = {
      'invalid_grant',
      'invalid_refresh_token',
      'token_expired',
      'refresh_token_expired',
      'refresh_token_invalidated',
      'refresh_token_reused',
    };
    throw LlmException(
      over.contains(code)
          ? LlmFailure.unauthorized
          : status >= 500 || status == 429
          ? LlmFailure.server
          : LlmFailure.rejected,
      'HTTP $status $code',
    );
  }

  static Future<(int, Map<String, dynamic>)> _call(Future<http.Response> Function() request) async {
    try {
      final r = await request().timeout(const Duration(seconds: 30));
      Object? data;
      try {
        data = jsonDecode(utf8.decode(r.bodyBytes, allowMalformed: true));
      } on FormatException {
        data = null;
      }
      return (r.statusCode, data is Map<String, dynamic> ? data : const <String, dynamic>{});
    } on TimeoutException {
      throw const LlmException(LlmFailure.timeout);
    } on IOException catch (e) {
      throw LlmException(LlmFailure.offline, '$e');
    } on http.ClientException catch (e) {
      throw LlmException(LlmFailure.offline, e.message);
    }
  }

  /// Overí podpis a obsah totožnosti, ktorú OpenAI poslala.
  Future<Map<String, dynamic>> _verify(String token, String clientId, String nonce) async {
    const bad = SignInException(SignInFailure.failed, 'neplatná totožnosť');
    final parts = token.split('.');
    if (parts.length != 3) throw bad;
    final Map<String, dynamic> head, claims;
    final Uint8List signature;
    try {
      head = jsonDecode(utf8.decode(_bytes(parts[0]))) as Map<String, dynamic>;
      claims = jsonDecode(utf8.decode(_bytes(parts[1]))) as Map<String, dynamic>;
      signature = _bytes(parts[2]);
    } on FormatException {
      throw bad;
    }
    final (_, jwks) = await _call(() => _http.get(Uri.parse('$issuer/.well-known/jwks.json')));
    final key = (jwks['keys'] as List? ?? const [])
        .whereType<Map<String, dynamic>>()
        .where((k) => k['kid'] == head['kid'] && k['kty'] == 'RSA')
        .firstOrNull;
    final audience = claims['aud'];
    final seconds = _now().millisecondsSinceEpoch ~/ 1000;
    final valid =
        key != null &&
        head['alg'] == 'RS256' &&
        rs256(
          ascii.encode('${parts[0]}.${parts[1]}'),
          signature,
          _bytes(key['n'] as String),
          _bytes(key['e'] as String),
        ) &&
        claims['iss'] == issuer &&
        (audience is List ? audience.contains(clientId) : audience == clientId) &&
        claims['nonce'] == nonce &&
        claims['sub'] is String &&
        // Hodiny telefónu sa môžu o pár minút líšiť.
        (claims['exp'] as num? ?? 0) > seconds - 300;
    if (!valid) throw bad;
    return claims;
  }

  String _secret() => _base64(List.generate(32, (_) => _random.nextInt(256)));
  static String _base64(List<int> b) => base64Url.encode(b).replaceAll('=', '');
  static Uint8List _bytes(String s) => base64Url.decode(base64Url.normalize(s));
}

/// Podpis RSA PKCS#1 v1.5 so SHA-256 (RFC 8017, 8.2.2).
bool rs256(List<int> message, List<int> signature, List<int> modulus, List<int> exponent) {
  BigInt number(List<int> b) => b.fold(BigInt.zero, (n, x) => (n << 8) | BigInt.from(x));
  final n = number(modulus), s = number(signature);
  final size = (n.bitLength + 7) ~/ 8;
  if (size < 256 || signature.length != size || s >= n) return false;
  const sha256Prefix = [48, 49, 48, 13, 6, 9, 96, 134, 72, 1, 101, 3, 4, 2, 1, 5, 0, 4, 32];
  final tail = [0, ...sha256Prefix, ...sha256.convert(message).bytes];
  final expected = [0, 1, ...List.filled(size - 2 - tail.length, 255), ...tail];
  return s.modPow(number(exponent), n) == number(expected);
}
