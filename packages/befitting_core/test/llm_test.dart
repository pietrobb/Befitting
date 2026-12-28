import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:befitting_core/befitting_core.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:test/test.dart';

http.Response json(Object body, [int status = 200]) =>
    http.Response.bytes(utf8.encode(jsonEncode(body)), status, headers: {'content-type': 'application/json'});

final answers = <LlmProvider, Object>{
  LlmProvider.gemini: {
    'candidates': [
      {
        'content': {
          'parts': [
            {'text': 'premýšľam', 'thought': true},
            {'text': 'čaj'},
          ],
        },
      },
    ],
    'usageMetadata': {
      'promptTokenCount': 10,
      'cachedContentTokenCount': 7,
      'candidatesTokenCount': 2,
      'thoughtsTokenCount': 3,
    },
  },
  LlmProvider.anthropic: {
    'content': [
      {'type': 'thinking', 'thinking': 'premýšľam'},
      {'type': 'text', 'text': 'čaj'},
    ],
    'usage': {'input_tokens': 2, 'cache_creation_input_tokens': 1, 'cache_read_input_tokens': 7, 'output_tokens': 5},
  },
  for (final p in [LlmProvider.openai, LlmProvider.groq, LlmProvider.local])
    p: {
      'choices': [
        {
          'message': {'content': 'čaj'},
        },
      ],
      'usage': {
        'prompt_tokens': 10,
        'completion_tokens': 5,
        'prompt_tokens_details': {'cached_tokens': 7},
      },
    },
};

LlmClient client(Future<http.Response> Function(http.Request r) handler) =>
    LlmClient(client: MockClient(handler), retryDelay: Duration.zero)..server = 'http://192.168.1.10:11434/v1';

Matcher fails(LlmFailure f) => throwsA(isA<LlmException>().having((e) => e.failure, 'failure', f));

void main() {
  for (final p in LlmProvider.values) {
    test('${p.label}: pošle fotku, preskočí uvažovanie, spočíta tokeny a kľúč nedá do adresy', () async {
      late http.Request sent;
      final c = client((r) async {
        sent = r;
        return json(answers[p]!);
      });
      final jpeg = Uint8List.fromList([255, 216, 1, 2]);
      final reply = await c.ask(p, 'tajne', 'Čo je to?', system: 'Stále pokyny', jpegs: [jpeg]);
      expect(
        (reply.text, reply.model, reply.inputTokens, reply.cachedTokens, reply.outputTokens),
        ('čaj', p.defaultModel, 10, 7, 5),
      );
      expect('${sent.url}', isNot(contains('tajne')));
      expect(sent.headers.values.join(), contains('tajne'));
      expect(sent.body, contains(base64Encode(jpeg)));
      final sentText = utf8.decode(sent.bodyBytes);
      final order = [
        for (final s in ['Stále pokyny', 'Čo je to?', base64Encode(jpeg)]) sentText.indexOf(s),
      ];
      expect(order, everyElement(isNonNegative));
      expect(order.first, lessThan(order.skip(1).reduce(min)), reason: 'cache porovnáva zadanie od začiatku');
    });
  }

  test('koniec stálych pokynov sa vyznačí len tomu, kto to pozná', () async {
    Future<String> body(LlmProvider p, [String? model]) async {
      late String sent;
      final c = client((r) async {
        sent = utf8.decode(r.bodyBytes);
        return json(answers[p]!);
      });
      await c.ask(p, 'k', 'x', system: 'Stále pokyny', model: model);
      return sent;
    }

    expect(await body(LlmProvider.anthropic), contains('"text":"Stále pokyny","cache_control":{"type":"ephemeral"}'));
    expect(await body(LlmProvider.openai), contains('"prompt_cache_breakpoint":{"mode":"explicit"}'));
    expect(await body(LlmProvider.openai, 'gpt-5.4-mini'), isNot(contains('cache')));
    expect(await body(LlmProvider.groq), isNot(contains('cache')));
    // Bezplatný Groq pustí najviac 8 000 tokenov za minútu.
    expect(await body(LlmProvider.groq), contains('"max_completion_tokens":2048'));
    expect(await body(LlmProvider.gemini), isNot(contains('cache')));
    expect(await body(LlmProvider.gemini), contains('"thinkingConfig":{"thinkingLevel":"low"}'));
    expect(await body(LlmProvider.gemini, 'gemini-2.5-flash'), isNot(contains('thinking')));
  });

  test('výpadok servera sa skúsi trikrát, zlý kľúč len raz', () async {
    var calls = 0;
    final flaky = client((_) async => ++calls < 3 ? json({}, 503) : json(answers[LlmProvider.openai]!));
    expect((await flaky.ask(LlmProvider.openai, 'k', 'x')).text, 'čaj');
    expect(calls, 3);

    calls = 0;
    final denied = client((_) async {
      calls++;
      return json({
        'error': {'message': 'API key not valid. Please pass a valid API key.'},
      }, 400);
    });
    await expectLater(denied.ask(LlmProvider.gemini, 'k', 'x'), fails(LlmFailure.unauthorized));
    expect(calls, 1);
  });

  test('bez internetu sa neopakuje, jedlo počká', () async {
    var calls = 0;
    final c = client((_) async {
      calls++;
      throw const SocketException('nie je sieť');
    });
    await expectLater(c.ask(LlmProvider.gemini, 'k', 'x'), fails(LlmFailure.offline));
    expect(calls, 1);
  });

  test('vyradený model nahradí predvolený, inak podobný zo zoznamu', () async {
    LlmClient withModels(List<String> ids) => client((r) async {
      if (r.method == 'GET') {
        return json({
          'data': [
            for (final id in ids) {'id': id},
          ],
        });
      }
      final model = (jsonDecode(r.body) as Map)['model'];
      return ids.contains(model)
          ? json(answers[LlmProvider.openai]!)
          : json({
              'error': {'code': 'model_not_found', 'message': 'The model `$model` does not exist'},
            }, 404);
    });
    Future<String> used(List<String> ids) async =>
        (await withModels(ids).ask(LlmProvider.openai, 'k', 'x', model: 'stary')).model;
    expect(await used(['gpt-6-astra', 'gpt-6-luna', 'gpt-7-luna']), 'gpt-6-luna');
    expect(await used(['gpt-9-astra', 'gpt-9-luna', 'gpt-9-luna-tts', 'gpt-9-luna-preview']), 'gpt-9-luna');
    await expectLater(used([]), fails(LlmFailure.modelGone));
  });

  test('vlastný server: adresa sa doplní, nešifrovaná platí len doma', () {
    for (final (typed, url) in [
      ('192.168.1.10:11434', 'http://192.168.1.10:11434/v1'),
      (' http://192.168.1.10:11434/ ', 'http://192.168.1.10:11434/v1'),
      ('http://10.0.2.2:8080/v1/', 'http://10.0.2.2:8080/v1'),
      ('mojpocitac:11434', 'http://mojpocitac:11434/v1'),
      ('pocitac.local:11434', 'http://pocitac.local:11434/v1'),
      ('100.101.1.1:11434', 'http://100.101.1.1:11434/v1'),
      ('https://openrouter.ai/api/v1', 'https://openrouter.ai/api/v1'),
      ('http://openrouter.ai/api/v1', null),
      ('8.8.8.8:11434', null),
      ('172.32.0.1:11434', null),
      ('ftp://192.168.1.10', null),
      ('http://meno:heslo@192.168.1.10', null),
      ('môj počítač', null),
      ('', null),
    ]) {
      expect(serverUrl(typed), url, reason: typed);
    }
  });

  test('vlastný server: bez kľúča, na svoju adresu, bez polí iných poskytovateľov', () async {
    late http.Request sent;
    final c = client((r) async {
      sent = r;
      return json(answers[LlmProvider.local]!);
    });
    await c.ask(LlmProvider.local, '', 'x', system: 'Stále pokyny', model: 'qwen3:14b');
    expect('${sent.url}', 'http://192.168.1.10:11434/v1/chat/completions');
    expect(sent.headers, isNot(contains('authorization')));
    expect(sent.body, contains('"max_tokens":4096'));
    expect(sent.body, isNot(anyOf(contains('reasoning_format'), contains('cache'))));
  });

  test('Gemini ponúkne len modely, ktoré vedia odpovedať', () async {
    final c = client(
      (_) async => json({
        'models': [
          for (final (id, method) in [('gemini-helium', 'generateContent'), ('gemini-embedding-2', 'embedContent')])
            {
              'name': 'models/$id',
              'supportedGenerationMethods': [method],
            },
        ],
      }),
    );
    expect(await c.models(LlmProvider.gemini, 'k'), ['gemini-helium']);
  });

  test('prázdna odpoveď je chyba, nie prázdne jedlo', () async {
    final c = client((_) async => json({'candidates': <Object>[]}));
    await expectLater(c.ask(LlmProvider.gemini, 'k', 'x'), fails(LlmFailure.badAnswer));
  });
}
