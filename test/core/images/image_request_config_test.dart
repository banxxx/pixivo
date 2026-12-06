import 'dart:convert';
import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pixivo/core/errors/app_failure.dart';
import 'package:pixivo/core/images/image_request_config.dart';
import 'package:pixivo/core/images/image_source.dart';
import 'package:pixivo/core/images/pixiv_image_file_service.dart';

import '../../support/source_fakes.dart';

void main() {
  final mapping = BaseImageMapping('https://mirror.example.invalid');
  ImageRequestDraft draft({
    ImageAuthentication mode = ImageAuthentication.bearer,
    List<ImageRequestHeader> headers = const [],
    ImageApiKeyLocation location = ImageApiKeyLocation.header,
    String apiName = 'X-API-Key',
  }) => ImageRequestDraft(
    mode: mode,
    boundOrigin: mapping.origin.origin,
    bearer: 'synthetic-token',
    username: 'mirror-user',
    password: 'synthetic:password',
    apiName: apiName,
    apiValue: 'synthetic+/&=% 中文',
    location: location,
    headers: headers,
  );
  final target = Uri.parse('https://mirror.example.invalid/p.png?old=a%2Fb');
  test('modes send only final selected credentials and redact diagnostics', () {
    for (final mode in ImageAuthentication.values) {
      final value = draft(mode: mode).compile(mapping);
      final sent = value.prepare(target, const {});
      switch (mode) {
        case ImageAuthentication.none:
          expect(sent.headers, isEmpty);
        case ImageAuthentication.bearer:
          expect(sent.headers, {'authorization': 'Bearer synthetic-token'});
        case ImageAuthentication.basic:
          expect(
            utf8.decode(
              base64.decode(sent.headers['authorization']!.substring(6)),
            ),
            'mirror-user:synthetic:password',
          );
          expect(value.draft.bearer, isEmpty);
        case ImageAuthentication.apiKey:
          expect(sent.headers, {'x-api-key': 'synthetic+/&=% 中文'});
      }
      expect('$value ${value.draft} $sent', isNot(contains('synthetic-token')));
    }
  });
  test(
    'query auth encodes once, preserves public query, rejects collisions',
    () {
      final config = draft(
        mode: ImageAuthentication.apiKey,
        location: ImageApiKeyLocation.query,
      ).compile(mapping);
      final sent = config.prepare(target, const {});
      expect(sent.uri.query, startsWith('old=a%2Fb&'));
      expect(sent.uri.queryParameters['X-API-Key'], 'synthetic+/&=% 中文');
      expect(sent.headers['authorization'], isNull);
      expect(() => config.prepare(sent.uri, const {}), throwsFormatException);
      expect(config.prepare(sent.uri, const {}, redirect: true).uri, sent.uri);
      expect(
        () => config.prepare(
          Uri.parse('$target&X-API-Key=other'),
          const {},
          redirect: true,
        ),
        throwsFormatException,
      );
      expect(
        () => config.prepare(
          Uri.parse('${sent.uri}&X-API-Key=duplicate'),
          const {},
          redirect: true,
        ),
        throwsFormatException,
      );
    },
  );
  test(
    'empty existing query receives one delimiter; query names retain case',
    () {
      final config = draft(
        mode: ImageAuthentication.apiKey,
        location: ImageApiKeyLocation.query,
      ).compile(mapping);
      final sent = config.prepare(
        Uri.parse('https://mirror.example.invalid/p.png?'),
        const {},
      );
      expect(sent.uri.queryParameters.keys, ['X-API-Key']);
      expect(
        config.sameAs(
          draft(
            mode: ImageAuthentication.apiKey,
            location: ImageApiKeyLocation.query,
            apiName: 'x-api-key',
          ).compile(mapping),
        ),
        isFalse,
      );
    },
  );
  test('validates origin, template key conflict and Basic colon', () {
    expect(
      draft().issues(
        BaseImageMapping('https://mirror.example.invalid:8443'),
      )['binding'],
      ImageRequestIssue.binding,
    );
    expect(
      draft(mode: ImageAuthentication.basic)
          .copyWith(username: 'bad:name')
          .issues(mapping)['username'],
      ImageRequestIssue.invalid,
    );
    final template = TemplateImageMapping(
      'https://mirror.example.invalid/?X-API-Key=public&url={url_encoded}',
    );
    expect(
      draft(
        mode: ImageAuthentication.apiKey,
        location: ImageApiKeyLocation.query,
      ).issues(template)['apiName'],
      ImageRequestIssue.duplicate,
    );
  });
  test('headers reject protocol, session, condition and range control', () {
    for (final name in [
      'Host',
      'Cookie',
      'Set-Cookie',
      'Authorization',
      'Content-Length',
      'Connection',
      'Transfer-Encoding',
      'Proxy-Authorization',
      'If-None-Match',
      'Range',
      'Cache-Control',
      'Accept-Encoding',
      'TE',
    ]) {
      expect(
        draft(headers: [ImageRequestHeader(name, 'synthetic')])
            .issues(mapping)['header-0-name'],
        ImageRequestIssue.forbidden,
        reason: name,
      );
    }
    expect(
      draft(headers: const [ImageRequestHeader('Bad Name', 'a')])
          .issues(mapping)['header-0-name'],
      ImageRequestIssue.invalid,
    );
    expect(
      draft(headers: const [ImageRequestHeader('X-One', 'a\r\nb')])
          .issues(mapping)['header-0-value'],
      ImageRequestIssue.invalid,
    );
    expect(
      draft(
        headers: const [
          ImageRequestHeader('X-One', 'a'),
          ImageRequestHeader('x-one', 'b'),
        ],
      ).issues(mapping)['header-1-name'],
      ImageRequestIssue.duplicate,
    );
    expect(
      draft(
        mode: ImageAuthentication.apiKey,
        headers: const [ImageRequestHeader('x-api-key', 'b')],
      ).issues(mapping)['header-0-name'],
      ImageRequestIssue.duplicate,
    );
    expect(
      draft(
        headers: List.generate(
          9,
          (i) => ImageRequestHeader('X-$i', 'synthetic'),
        ),
      ).issues(mapping)['headers'],
      ImageRequestIssue.limit,
    );
  });
  test('explicit defaults override once, bound headers apply without auth', () {
    final config = draft(
      mode: ImageAuthentication.none,
      headers: const [
        ImageRequestHeader('rEfErEr', 'https://example.invalid/'),
      ],
    ).compile(mapping);
    expect(config.prepare(target, {'Referer': 'old'}).headers, {
      'referer': 'https://example.invalid/',
    });
    for (final address in [
      'http://mirror.example.invalid/p.png',
      'https://other.example.invalid/p.png',
      'https://mirror.example.invalid:444/p.png',
      'https://user@mirror.example.invalid/p.png',
      'https://mirror.example.invalid/p.png#f',
    ]) {
      expect(
        () => config.prepare(Uri.parse(address), const {}),
        throwsFormatException,
      );
    }
  });
  ImageSource source() => ImageSource(
    id: 'custom',
    label: 'Synthetic',
    kind: ImageSourceKind.custom,
    mapping: mapping,
    revision: '1',
    verifiedRevision: '1',
    requestId: 'opaque-1',
    redirectOrigins: {Uri.parse('https://other.example.invalid')},
  );
  PixivImageFileService service(
    SyntheticSourceAdapter adapter,
    ImageRequestConfig? config,
  ) => PixivImageFileService(
    adapter: adapter,
    routePlan: ImageRoutePlan(
      ImageSourceRegistry(revision: '1', sources: [source()]),
      const ImageSourceSelection(preferredId: 'custom'),
    ),
    resolveRequest: (_) async => config,
  );
  test('real image routing rejects even allowlisted cross-origin before forwarding', () async {
    final adapter = SyntheticSourceAdapter()
      ..respond = (_) => ResponseBody.fromString(
        '',
        302,
        headers: {
          'location': ['https://other.example.invalid/p.png'],
        },
      );
    final transport = service(adapter, draft().compile(mapping));
    addTearDown(transport.close);
    await expectLater(
      transport.load(
        'https://i.pximg.net/synthetic.png',
        consume: (r) async => r.content.drain<void>(),
      ),
      throwsA(isA<AppFailure>()),
    );
    expect(adapter.requests, hasLength(1));
    expect(
      adapter.requests.single.headers['authorization'],
      'Bearer synthetic-token',
    );
  });
  test(
    'same-origin redirects regenerate bound headers and query exactly once',
    () async {
      final adapter = SyntheticSourceAdapter()
        ..respond = (r) => r.uri.path == '/synthetic.png'
            ? ResponseBody.fromString(
                '',
                302,
                headers: {
                  'location': ['/next.png?public=1'],
                },
              )
            : ResponseBody.fromBytes(
                [1],
                200,
                headers: {
                  'content-type': ['image/png'],
                },
              );
      final transport = service(
        adapter,
        draft(
          mode: ImageAuthentication.apiKey,
          location: ImageApiKeyLocation.query,
        ).compile(mapping),
      );
      addTearDown(transport.close);
      await transport.load(
        'https://i.pximg.net/synthetic.png',
        consume: (r) async => r.content.drain<void>(),
      );
      expect(adapter.requests, hasLength(2));
      expect(adapter.requests.last.uri.queryParametersAll['X-API-Key'], [
        'synthetic+/&=% 中文',
      ]);
      expect(source().cacheIdentity, isNot(contains('synthetic')));
    },
  );
  test('unresolved credentials fail closed without a network call', () async {
    final adapter = SyntheticSourceAdapter();
    final missing = service(adapter, null);
    addTearDown(missing.close);
    await expectLater(
      missing.get('https://i.pximg.net/synthetic.png'),
      throwsA(isA<AppFailure>()),
    );
    expect(adapter.requests, isEmpty);
  });
  test('scope close while resolving credentials discards late values before network', () async {
    final gate = Completer<ImageRequestConfig?>(),
        adapter = SyntheticSourceAdapter();
    final transport = PixivImageFileService(
      adapter: adapter,
      resolveRequest: (_) => gate.future,
      routePlan: ImageRoutePlan(
        ImageSourceRegistry(revision: '1', sources: [source()]),
        const ImageSourceSelection(preferredId: 'custom'),
      ),
    );
    final pending = transport.get('https://i.pximg.net/synthetic.png');
    final assertion = expectLater(pending, throwsA(isA<Exception>()));
    transport.close();
    gate.complete(draft().compile(mapping));
    await assertion;
    expect(adapter.requests, isEmpty);
  });
}
