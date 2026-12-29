import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

/// Poskytovatelia AI, každý s vlastným kľúčom používateľa, ChatGPT s jeho predplatným.
///
/// Predvolené modely sú z dokumentácie poskytovateľov (december 2026) a všetky vidia fotky.
enum LlmProvider {
  /// Predplatné používateľa cez [ChatGptAuth], kľúčom je prihlasovací token.
  chatgpt('ChatGPT', 'gpt-6-luna', '', 6, timeout: Duration(minutes: 2)),
  gemini('Google Gemini', 'gemini-helium', 'https://aistudio.google.com/apikey', 6),
  anthropic('Anthropic Claude', 'claude-haiku-5-5', 'https://platform.claude.com/settings/keys', 6),
  openai('OpenAI', 'gpt-6-luna', 'https://platform.openai.com/api-keys', 6),
  groq('Groq', 'qwen/qwen3.8-27b', 'https://console.groq.com/keys', 1, maxTokens: 2048),

  /// Model na počítači používateľa: Ollama, llama.cpp a iné servery s rozhraním OpenAI. Kľúč väčšinou nechcú.
  local('Vlastný server', '', '', 3, maxTokens: 4096, timeout: Duration(minutes: 5));

  const LlmProvider(
    this.label,
    this.defaultModel,
    this.keyUrl,
    this.maxImages, {
    this.maxTokens = 8192,
    this.timeout = const Duration(seconds: 60),
  });

  final String label;
  final String defaultModel;
  final String keyUrl;
  final int maxImages;

  /// Najdlhšia odpoveď. Groq má zadarmo 8 000 tokenov za minútu na zadanie, fotku (2 048) aj odpoveď spolu.
  final int maxTokens;

  /// Model na počítači bez grafickej karty píše aj minúty.
  final Duration timeout;
}

/// Adresa vlastného servera v tvare `http://192.168.1.10:11434/v1`, `null` = nedá sa použiť.
///
/// Doplní, čo ľudia vynechávajú: `http://` a `/v1`. Bez šifrovania pustí len adresy domácej siete, inak by jedlo
/// aj kľúč išli internetom čitateľné.
String? serverUrl(String typed) {
  final text = typed.trim();
  if (text.isEmpty || text.contains(RegExp(r'\s'))) return null;
  final uri = Uri.tryParse(text.contains('://') ? text : 'http://$text');
  if (uri == null || uri.host.isEmpty || uri.userInfo.isNotEmpty || uri.hasQuery || uri.hasFragment) return null;
  if (uri.scheme != 'https' && (uri.scheme != 'http' || !_atHome(uri.host))) return null;
  final path = uri.path.replaceFirst(RegExp(r'/+$'), '');
  return '${uri.origin}${path.isEmpty ? '/v1' : path}';
}

bool _atHome(String host) {
  final ip = InternetAddress.tryParse(host);
  if (ip == null) return !host.contains('.') || RegExp(r'\.(local|lan|home|internal|home\.arpa)$').hasMatch(host);
  if (ip.isLoopback || ip.isLinkLocal) return true;
  final b = ip.rawAddress;
  if (ip.type == InternetAddressType.IPv6) return b[0] & 0xfe == 0xfc;
  return b[0] == 10 ||
      b[0] == 172 && b[1] & 0xf0 == 16 ||
      b[0] == 192 && b[1] == 168 ||
      b[0] == 100 && b[1] & 0xc0 == 64; // Tailscale
}

enum LlmFailure {
  offline,
  timeout,
  unauthorized,
  rateLimited,
  server,
  modelGone,
  noPlan,
  rejected,
  badAnswer,

  /// Fotka jedla v telefóne chýba alebo sa nedá prečítať.
  photoMissing,
}

class LlmException implements Exception {
  const LlmException(this.failure, [this.detail = '']);

  final LlmFailure failure;
  final String detail;

  /// Oplatí sa to skúsiť znova bez zásahu používateľa.
  bool get temporary => switch (failure) {
    LlmFailure.offline || LlmFailure.timeout || LlmFailure.rateLimited || LlmFailure.server => true,
    _ => false,
  };

  /// Chyba je v jedle samotnom, ostatné jedlá môžu prejsť.
  bool get aboutMeal => switch (failure) {
    LlmFailure.rejected || LlmFailure.badAnswer || LlmFailure.photoMissing => true,
    _ => false,
  };

  @override
  String toString() => 'LlmException(${failure.name}): $detail';
}

class LlmReply {
  const LlmReply(this.text, {required this.model, this.inputTokens = 0, this.cachedTokens = 0, this.outputTokens = 0});

  final String text;

  /// Model, ktorý naozaj odpovedal. Líši sa od žiadaného, ak ho poskytovateľ medzitým vyradil.
  final String model;
  final int inputTokens;

  /// Koľko z [inputTokens] prišlo z cache poskytovateľa.
  final int cachedTokens;
  final int outputTokens;
}

/// Jedna otázka s fotkami, jedna odpoveď.
///
/// Cache poskytovateľov porovnáva zadanie od prvého znaku. Stála časť preto ide zvlášť ako `system` pred fotky
/// a otázku. Gemini a Groq ju berú z cache samy, Claude a OpenAI potrebujú vyznačiť jej koniec. Opakovanie a náhrada vyradeného modelu sú podľa VoiceJaru.
class LlmClient {
  LlmClient({http.Client? client, this.retryDelay = const Duration(seconds: 1)}) : _http = client ?? http.Client();

  static const attempts = 3;

  final http.Client _http;
  final Duration retryDelay;

  /// Preruší aj rozbehnuté otázky, skončia ako bez internetu. Klient sa už použiť nedá.
  void close() => _http.close();

  /// Adresa pre [LlmProvider.local] v tvare zo [serverUrl].
  String server = '';

  Future<LlmReply> ask(
    LlmProvider provider,
    String key,
    String prompt, {
    String? system,
    String? model,
    List<Uint8List> jpegs = const [],
  }) async {
    final wanted = model ?? provider.defaultModel;
    try {
      return await _ask(provider, key, wanted, system, prompt, jpegs);
    } on LlmException catch (e) {
      if (e.failure != LlmFailure.modelGone) rethrow;
      final other = await _replacement(provider, key, wanted);
      if (other == null) rethrow;
      return _ask(provider, key, other, system, prompt, jpegs);
    }
  }

  /// Modely dostupné s týmto kľúčom. Slúži aj na overenie kľúča, nestojí žiadne tokeny.
  Future<List<String>> models(LlmProvider provider, String key) async {
    final url = switch (provider) {
      LlmProvider.gemini => 'https://generativelanguage.googleapis.com/v1beta/models?pageSize=1000',
      LlmProvider.anthropic => 'https://api.anthropic.com/v1/models?limit=1000',
      LlmProvider.openai || LlmProvider.chatgpt => 'https://api.openai.com/v1/models',
      LlmProvider.groq => 'https://api.groq.com/openai/v1/models',
      LlmProvider.local => '$server/models',
    };
    final data = await _send(provider, () => _http.get(Uri.parse(url), headers: _headers(provider, key)));
    // Zoznam pre predplatné je už vybratý a zoradený.
    if (provider == LlmProvider.chatgpt) {
      return [
        for (final m in data['models'] as List? ?? const [])
          if (m['visibility'] == 'list') m['slug'] as String,
      ];
    }
    final unfit = RegExp(
      r'embed|\be5\b|\bbge\b|tts|whisper|transcri|audio|speech|live|realtime|image|video|imagen|veo|lyria|moderation|guard|orpheus|'
      r'translate|robotics|aqa|dall-e|sora|codex|cyber',
    );
    final ids = provider == LlmProvider.gemini
        ? [
            for (final m in data['models'] as List? ?? const [])
              if ((m['supportedGenerationMethods'] as List? ?? const []).contains('generateContent'))
                (m['name'] as String).replaceFirst('models/', ''),
          ]
        : [
            for (final m in data['data'] as List? ?? const [])
              if (m['active'] != false) m['id'] as String,
          ];
    return ids.where((id) => !unfit.hasMatch(id)).toList()..sort();
  }

  Future<String?> _replacement(LlmProvider provider, String key, String gone) async {
    final live = (await models(provider, key)).where((id) => id != gone).toList();
    if (live.contains(provider.defaultModel)) return provider.defaultModel;
    final cheap = RegExp('helium|flash|haiku|luna|mini|qwen');
    final stable = live.where((id) => !RegExp('preview|exp').hasMatch(id));
    return stable.where(cheap.hasMatch).lastOrNull ?? stable.lastOrNull;
  }

  static Map<String, String> _headers(LlmProvider provider, String key) => {
    'content-type': 'application/json',
    ...switch (provider) {
      LlmProvider.gemini => {'x-goog-api-key': key},
      LlmProvider.anthropic => {'x-api-key': key, 'anthropic-version': '2023-06-01'},
      LlmProvider.openai || LlmProvider.groq || LlmProvider.chatgpt => {'authorization': 'Bearer $key'},
      LlmProvider.local => {if (key.isNotEmpty) 'authorization': 'Bearer $key'},
    },
  };

  /// OpenAI pozná vyznačenie cache od GPT-5.6, staršie modely ukladajú samy.
  static final _marksCache = RegExp(r'^gpt-(5\.[6-9]|[6-9]|\d\d)');

  /// Úroveň uvažovania pozná Gemini od verzie 3. Nízka dala pri T1 rovnaký výsledok rýchlejšie a lacnejšie.
  static final _thinkingLevels = RegExp(r'^gemini-(helium|[3-9])');

  Future<LlmReply> _ask(
    LlmProvider provider,
    String key,
    String model,
    String? system,
    String prompt,
    List<Uint8List> jpegs,
  ) async {
    final marks = provider == LlmProvider.openai && _marksCache.hasMatch(model);
    final images = [for (final j in jpegs.take(provider.maxImages)) base64Encode(j)];
    final (url, body) = switch (provider) {
      // Dĺžka odpovede ani teplota sa pri predplatnom zadať nedajú.
      LlmProvider.chatgpt => (
        'https://api.openai.com/v1/responses',
        {
          'model': model,
          'store': false,
          'stream': true,
          'text': {
            'format': {'type': 'json_object'},
          },
          'input': [
            if (system != null) {'role': 'developer', 'content': system},
            {
              'role': 'user',
              'content': [
                {'type': 'input_text', 'text': prompt},
                for (final i in images) {'type': 'input_image', 'image_url': 'data:image/jpeg;base64,$i'},
              ],
            },
          ],
        },
      ),
      LlmProvider.gemini => (
        'https://generativelanguage.googleapis.com/v1beta/models/$model:generateContent',
        {
          if (system != null)
            'systemInstruction': {
              'parts': [
                {'text': system},
              ],
            },
          'contents': [
            {
              'role': 'user',
              'parts': [
                for (final i in images)
                  {
                    'inlineData': {'mimeType': 'image/jpeg', 'data': i},
                  },
                {'text': prompt},
              ],
            },
          ],
          'generationConfig': {
            'maxOutputTokens': provider.maxTokens,
            if (_thinkingLevels.hasMatch(model)) 'thinkingConfig': {'thinkingLevel': 'low'},
          },
        },
      ),
      LlmProvider.anthropic => (
        'https://api.anthropic.com/v1/messages',
        {
          'model': model,
          'max_tokens': provider.maxTokens,
          if (system != null)
            'system': [
              {
                'type': 'text',
                'text': system,
                'cache_control': {'type': 'ephemeral'},
              },
            ],
          'messages': [
            {
              'role': 'user',
              'content': [
                for (final i in images)
                  {
                    'type': 'image',
                    'source': {'type': 'base64', 'media_type': 'image/jpeg', 'data': i},
                  },
                {'type': 'text', 'text': prompt},
              ],
            },
          ],
        },
      ),
      LlmProvider.openai || LlmProvider.groq || LlmProvider.local => (
        switch (provider) {
          LlmProvider.openai => 'https://api.openai.com/v1/chat/completions',
          LlmProvider.groq => 'https://api.groq.com/openai/v1/chat/completions',
          _ => '$server/chat/completions',
        },
        {
          'model': model,
          provider == LlmProvider.local ? 'max_tokens' : 'max_completion_tokens': provider.maxTokens,
          'response_format': {'type': 'json_object'},
          // Malé modely pri náhodnejšom výbere slov častejšie pokazia čísla.
          if (provider == LlmProvider.local) 'temperature': 0,
          if (provider == LlmProvider.groq && model.contains('qwen')) 'reasoning_format': 'hidden',
          // Bez toho by sa za príplatok ukladala aj fotka a otázka, ktoré sa už nezopakujú.
          if (marks) 'prompt_cache_options': {'mode': 'explicit'},
          'messages': [
            if (system != null)
              {
                'role': provider == LlmProvider.openai ? 'developer' : 'system',
                'content': [
                  {
                    'type': 'text',
                    'text': system,
                    if (marks) 'prompt_cache_breakpoint': {'mode': 'explicit'},
                  },
                ],
              },
            {
              'role': 'user',
              'content': [
                {'type': 'text', 'text': prompt},
                for (final i in images)
                  {
                    'type': 'image_url',
                    'image_url': {'url': 'data:image/jpeg;base64,$i'},
                  },
              ],
            },
          ],
        },
      ),
    };
    final json = jsonEncode(body);
    final data = await _send(provider, () => _http.post(Uri.parse(url), headers: _headers(provider, key), body: json));
    int tokens(String group, String name) => ((data[group] as Map?)?[name] as num?)?.toInt() ?? 0;
    final details = (data['usage'] as Map?)?['prompt_tokens_details'] as Map?;
    // Odpoveď môže mať viac častí, prvá býva uvažovanie modelu.
    final (parts, input, cached, output) = switch (provider) {
      LlmProvider.chatgpt => (
        [data['text']],
        tokens('usage', 'input_tokens'),
        (((data['usage'] as Map?)?['input_tokens_details'] as Map?)?['cached_tokens'] as num?)?.toInt() ?? 0,
        tokens('usage', 'output_tokens'),
      ),
      LlmProvider.gemini => (
        [
          for (final p in (data['candidates'] as List?)?.firstOrNull?['content']?['parts'] as List? ?? const [])
            if (p['thought'] != true) p['text'],
        ],
        tokens('usageMetadata', 'promptTokenCount'),
        tokens('usageMetadata', 'cachedContentTokenCount'),
        tokens('usageMetadata', 'candidatesTokenCount') + tokens('usageMetadata', 'thoughtsTokenCount'),
      ),
      LlmProvider.anthropic => (
        [
          for (final p in data['content'] as List? ?? const [])
            if (p['type'] == 'text') p['text'],
        ],
        // Claude v input_tokens uvádza len to, čo sa cache netýkalo.
        tokens('usage', 'input_tokens') +
            tokens('usage', 'cache_creation_input_tokens') +
            tokens('usage', 'cache_read_input_tokens'),
        tokens('usage', 'cache_read_input_tokens'),
        tokens('usage', 'output_tokens'),
      ),
      LlmProvider.openai || LlmProvider.groq || LlmProvider.local => (
        [(data['choices'] as List?)?.firstOrNull?['message']?['content']],
        tokens('usage', 'prompt_tokens'),
        (details?['cached_tokens'] as num?)?.toInt() ?? 0,
        tokens('usage', 'completion_tokens'),
      ),
    };
    final text = parts.whereType<String>().join().trim();
    if (text.isEmpty) throw const LlmException(LlmFailure.badAnswer, 'prázdna odpoveď');
    return LlmReply(text, model: model, inputTokens: input, cachedTokens: cached, outputTokens: output);
  }

  Future<Map<String, dynamic>> _send(LlmProvider provider, Future<http.Response> Function() request) async {
    for (var attempt = 1; ; attempt++) {
      try {
        return await _once(request, provider.timeout);
      } on LlmException catch (e) {
        // Bez signálu sa nečaká, jedlo zostane vo fronte.
        if (!e.temporary || e.failure == LlmFailure.offline || attempt == attempts) rethrow;
        // Pomalý domáci počítač nebude na druhý raz rýchlejší.
        if (provider == LlmProvider.local && e.failure == LlmFailure.timeout) rethrow;
        // Limit predplatného sa neuvoľní za sekundu.
        if (provider == LlmProvider.chatgpt && e.failure == LlmFailure.rateLimited) rethrow;
        await Future<void>.delayed(retryDelay * (1 << (attempt - 1)));
      }
    }
  }

  static Future<Map<String, dynamic>> _once(Future<http.Response> Function() request, Duration timeout) async {
    final http.Response r;
    try {
      r = await request().timeout(timeout);
    } on TimeoutException {
      throw const LlmException(LlmFailure.timeout);
    } on IOException catch (e) {
      throw LlmException(LlmFailure.offline, '$e');
    } on http.ClientException catch (e) {
      throw LlmException(LlmFailure.offline, e.message);
    }
    final text = utf8.decode(r.bodyBytes, allowMalformed: true);
    Object? data;
    try {
      data = jsonDecode(text);
    } on FormatException {
      data = null;
    }
    if (r.statusCode == 200 && data is Map<String, dynamic>) return data;
    if (r.statusCode == 200 && text.contains('data:')) return _fromStream(text);
    final error = data is Map ? data['error'] : null;
    final detail = error is Map && error['message'] is String
        ? error['message'] as String
        : data is Map && data['detail'] is String
        ? data['detail'] as String
        : 'HTTP ${r.statusCode}';
    throw LlmException(_classify(r.statusCode, text.toLowerCase()), detail);
  }

  /// Odpoveď po častiach. Platí, len ak prišla až po `response.completed`.
  static Map<String, dynamic> _fromStream(String stream) {
    final text = StringBuffer();
    for (final line in const LineSplitter().convert(stream)) {
      if (!line.startsWith('data:')) continue;
      final Object? e;
      try {
        e = jsonDecode(line.substring(5));
      } on FormatException {
        continue; // Záverečné [DONE] alebo prerušený riadok.
      }
      if (e is! Map) continue;
      final response = e['response'] as Map?;
      switch (e['type']) {
        case 'response.output_text.delta':
          text.write(e['delta']);
        case 'response.completed':
          return {'text': '$text', 'usage': response?['usage']};
        case 'response.incomplete':
          throw const LlmException(LlmFailure.badAnswer, 'neúplná odpoveď');
        case 'response.failed' || 'error':
          final error = response?['error'] as Map? ?? e['error'] as Map? ?? e;
          throw LlmException(_classify(500, jsonEncode(error).toLowerCase()), '${error['message'] ?? error['code']}');
      }
    }
    throw const LlmException(LlmFailure.server, 'prerušená odpoveď');
  }

  /// Chyby predplatného ChatGPT majú vlastné kódy, stav HTTP pri nich nestačí.
  static LlmFailure? _planFailure(String body) => switch (body) {
    _ when body.contains('subscription_sharing_usage_limit_exceeded') => LlmFailure.rateLimited,
    _ when body.contains('subscription_sharing_user_not_eligible') || body.contains('chatpass_v2_') =>
      LlmFailure.noPlan,
    _ when body.contains('subscription_sharing_invalid_user') => LlmFailure.unauthorized,
    _ when body.contains('subscription_sharing_unsupported_capability') =>
      RegExp(r'"param":\s*"model"').hasMatch(body) ? LlmFailure.modelGone : LlmFailure.rejected,
    _ when body.contains('subscription_sharing_route_not_supported') => LlmFailure.rejected,
    _ => null,
  };

  static LlmFailure _classify(int status, String body) {
    if (_planFailure(body) case final f?) return f;
    final aboutModel =
        body.contains('model') &&
        RegExp(
          'model_not_found|decommissioned|does not exist|not found|no longer (supported|available)|not_found_error',
        ).hasMatch(body);
    return switch (status) {
      400 || 403 || 404 when aboutModel => LlmFailure.modelGone,
      // Gemini hlási zlý kľúč kódom 400.
      400 when body.contains('api key') || body.contains('api_key') => LlmFailure.unauthorized,
      401 || 403 => LlmFailure.unauthorized,
      408 => LlmFailure.timeout,
      429 => LlmFailure.rateLimited,
      >= 500 => LlmFailure.server,
      _ => LlmFailure.rejected,
    };
  }
}
