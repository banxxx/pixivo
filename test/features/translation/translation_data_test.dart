import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:pixivo/core/network/cancellation_signal.dart';
import 'package:pixivo/features/translation/data/chat_completions_gateway.dart';
import 'package:pixivo/features/translation/data/secure_translation_repository.dart';
import 'package:pixivo/features/translation/domain/translation_configuration.dart';

import '../../support/translation_fakes.dart';

void main() {
  test(
    'HTTPS URL rejects embedded credentials query fragment and invalid host',
    () {
      for (final url in [
        'http://example.test',
        'https://user:pw@example.test',
        'https://example.test?k=demo',
        'https://example.test/#token',
        'https:///',
        'not-url',
      ]) {
        expect(TranslationVendor.validBaseUrl(url), isFalse, reason: url);
      }
      expect(
        TranslationVendor.validBaseUrl('https://example.test/custom/v1'),
        isTrue,
      );
    },
  );
  test('chat request uses exact configured vendor endpoint and fixed synthetic text', () async {
    Uri? url;
    Map<String, Object?>? request;
    Map<String, String>? sentHeaders;
    final gateway = ChatCompletionsGateway((
      uri,
      method,
      headers,
      body,
      signal,
    ) async {
      url = uri;
      sentHeaders = headers;
      request = body;
      expect(method, 'POST');
      return {
        'choices': [
          {
            'message': {'role': 'assistant', 'content': '早上好。'},
          },
        ],
      };
    });
    final result = await gateway.test(
      syntheticVendor(),
      'DEMO-NOT-A-KEY',
      CancellationSignal(),
    );
    expect(url.toString(), 'https://api.example.com/v1/chat/completions');
    expect(sentHeaders!['Authorization'], 'Bearer DEMO-NOT-A-KEY');
    expect(request!['messages'], [
      {
        'role': 'system',
        'content': 'Translate the following English text to Simplified Chinese. Return only the translation.',
      },
      {'role': 'user', 'content': translationTestInput},
    ]);
    expect(request!.keys, unorderedEquals(['model', 'stream', 'messages']));
    expect(result.text, '早上好。');
    expect(result.elapsed.inMicroseconds, greaterThanOrEqualTo(0));
  });
  test('discovery is GET only and uses provider-scoped ids', () async {
    final gateway = ChatCompletionsGateway((
      uri,
      method,
      headers,
      body,
      signal,
    ) async {
      expect(uri.path, '/v1/models');
      expect(method, 'GET');
      expect(body, isNull);
      return {
        'data': [
          {'id': 'one'},
          {'id': 'one'},
          {'id': 'two'},
        ],
      };
    });
    final found = await gateway.discover(
      syntheticVendor(),
      'DEMO-NOT-A-KEY',
      CancellationSignal(),
    );
    expect(found.map((m) => m.id), ['one', 'two']);
  });
  for (final response in [
    {'choices': []},
    {
      'choices': [
        {
          'message': {'content': ''},
        },
      ],
    },
    {
      'choices': [
        {
          'message': {'content': 'DEMO-NOT-A-KEY'},
        },
      ],
    },
    {
      'choices': [
        {
          'message': {'content': 'blocked', 'refusal': 'no'},
        },
      ],
    },
    {
      'choices': [
        {
          'message': {'content': 17},
        },
      ],
    },
    {'raw': 'not chat completions'},
  ]) {
    test(
      'invalid/empty/refused/credential echo does not pass ${jsonEncode(response)}',
      () async {
        final gateway = ChatCompletionsGateway(
          (uri, method, headers, body, signal) async => response,
        );
        await expectLater(
          gateway.test(
            syntheticVendor(),
            'DEMO-NOT-A-KEY',
            CancellationSignal(),
          ),
          throwsA(isA<TranslationException>()),
        );
      },
    );
  }
  test('unsupported protocol never calls transport', () async {
    var calls = 0;
    final gateway = ChatCompletionsGateway((
      uri,
      method,
      headers,
      body,
      signal,
    ) async {
      calls++;
      return null;
    });
    await expectLater(
      gateway.test(
        syntheticVendor().copyWith(protocol: TranslationProtocol.gemini),
        'DEMO',
        CancellationSignal(),
      ),
      throwsA(isA<TranslationException>()),
    );
    expect(calls, 0);
  });
  test('no auth service has no authorization header', () async {
    final gateway = ChatCompletionsGateway((
      uri,
      method,
      headers,
      body,
      signal,
    ) async {
      expect(headers.containsKey('Authorization'), isFalse);
      return {'data': []};
    });
    await gateway.discover(
      syntheticVendor().copyWith(requiresKey: false, clearCredential: true),
      null,
      CancellationSignal(),
    );
  });
  test('storage refuses corrupt envelope and cannot overwrite it', () async {
    var writes = 0;
    final repository = SecureTranslationRepository(
      read: () async => 'synthetic corrupt',
      write: (_) async {
        writes++;
      },
    );
    await expectLater(repository.read(), throwsA(isA<TranslationException>()));
    await expectLater(
      repository.save(TranslationDirectory(), expectedRevision: 0),
      throwsA(isA<TranslationException>()),
    );
    expect(writes, 0);
  });
  test('secure round trip preserves metadata but credential values stay outside it', () async {
    final f = TranslationFixture();
    addTearDown(f.dispose);
    await f.seed();
    final directory = await f.repository.read();
    expect(directory.active!.selectedModel, 'translate-standard');
    expect(
      directory.vendors.first.credentialRef,
      'synthetic-vendor-credential',
    );
    expect(directory.toString(), isNot(contains('DEMO-NOT-A-KEY')));
    expect(
      await f.repository.credential('synthetic-vendor-credential'),
      'DEMO-NOT-A-KEY',
    );
  });
  test('immutable credential references cannot be repointed', () async {
    final f = TranslationFixture();
    addTearDown(f.dispose);
    await f.seed();
    final d = await f.repository.read();
    await expectLater(
      f.repository.save(
        d,
        expectedRevision: d.revision,
        credentials: {'synthetic-vendor-credential': 'DEMO-OTHER'},
      ),
      throwsA(isA<TranslationException>()),
    );
    expect(
      await f.repository.credential('synthetic-vendor-credential'),
      'DEMO-NOT-A-KEY',
    );
  });
  test('simultaneous writers serialize and one conflicts', () async {
    final f = TranslationFixture();
    addTearDown(f.dispose);
    await f.seed();
    final d = await f.repository.read();
    final a = f.repository.save(d, expectedRevision: d.revision);
    final b = expectLater(
      f.repository.save(d, expectedRevision: d.revision),
      throwsA(isA<TranslationException>()),
    );
    await a;
    await b;
    expect((await f.repository.read()).revision, d.revision + 1);
  });
}
