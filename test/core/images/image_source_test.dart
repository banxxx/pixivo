import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:pixivo/core/images/image_source.dart';

import '../../support/source_fakes.dart';

void main() {
  test('query-only template normalizes its empty root path', () {
    final image = RegisteredImageUri(Uri.parse('https://i.pximg.net/a.png'), {
      'i.pximg.net',
    });
    final mapping = TemplateImageMapping(
      'https://mirror.example.invalid?url={url_encoded}',
    );
    expect(
      mapping.canonical,
      TemplateImageMapping('https://mirror.example.invalid/?url={url_encoded}')
          .canonical,
    );
    expect(mapping.map(image).path, '/');
    expect(mapping.map(image).queryParameters['url'], image.value.toString());
  });
  final original = RegisteredImageUri(
    Uri.parse('https://i.pximg.net/img/a%20b%2Fc.png?x=a%2Fb&x=2'),
    {'i.pximg.net'},
  );
  test('base preserves escaped path/query once, normalizes host port and prefix slash', () {
    final a = BaseImageMapping('https://MIRROR.example.invalid:443/prefix///');
    expect(
      a.canonical,
      BaseImageMapping('https://mirror.example.invalid/prefix').canonical,
    );
    expect(
      a.map(original).toString(),
      'https://mirror.example.invalid/prefix/img/a%20b%2Fc.png?x=a%2Fb&x=2',
    );
    expect(
      BaseImageMapping('https://mirror.example.invalid').map(original).path,
      original.value.path,
    );
  });
  test(
    'template path omits original query and retains fixed nonsecret query',
    () {
      expect(
        TemplateImageMapping(
          'https://mirror.example.invalid/p{path}?size=small',
        ).map(original).toString(),
        'https://mirror.example.invalid/p/img/a%20b%2Fc.png?size=small',
      );
    },
  );
  test('template encodes URL and unpadded base64URL without a second pass', () {
    final mapped = TemplateImageMapping(
      'https://mirror.example.invalid/resize?url={url_encoded}&b={url_base64}',
    ).map(original);
    expect(mapped.queryParameters['url'], original.value.toString());
    final encoded = mapped.queryParameters['b']!;
    expect(encoded.contains('='), isFalse);
    expect(
      utf8.decode(base64Url.decode(base64Url.normalize(encoded))),
      original.value.toString(),
    );
    expect(
      TemplateImageMapping('https://mirror.example.invalid/{url}')
          .map(original)
          .toString(),
      'https://mirror.example.invalid/${original.value}',
    );
  });
  test('invalid input image origins never enter a mapping', () {
    for (final url in [
      'http://i.pximg.net/a',
      'https://i.pximg.net:8443/a',
      'https://i.pximg.net.evil.invalid/a',
      'https://u@i.pximg.net/a',
      'https://i.pximg.net/a#f',
      'https://app-api.pixiv.net/v1/a',
      'https://i.pximg.net/',
    ]) {
      expect(
        () => RegisteredImageUri(Uri.parse(url), {'i.pximg.net'}),
        throwsFormatException,
      );
    }
  });
  test('rejects invalid base targets without echoing input', () {
    for (final url in [
      'http://mirror.example.invalid',
      'https://u@mirror.example.invalid',
      'https://mirror.example.invalid/#f',
      'https://mirror.example.invalid/?x=1',
      'https://mirror.example.invalid/%zz',
      ' https://mirror.example.invalid',
      'https://mirror.example.invalid/{path}',
    ]) {
      expect(() => BaseImageMapping(url), throwsFormatException);
    }
  });
  test('template origin is literal and only supported balanced variables are accepted', () {
    for (final url in [
      'https://{path}.example.invalid/a',
      'https://example.invalid:{path}/a',
      '{url}/a',
      'https://example.invalid/a',
      'https://example.invalid/{unknown}',
      'https://example.invalid/{path',
      'https://example.invalid/{path}}',
      'https://u@example.invalid/{path}',
      'https://example.invalid/{path}#fragment',
    ]) {
      expect(
        () => TemplateImageMapping(url),
        throwsFormatException,
        reason: url,
      );
    }
  });
  test('fixed selection never includes a fallback and missing source is not replaced', () {
    final registry = syntheticSources(customs: 2, customBackup: true);
    expect(
      ImageRoutePlan(
        registry,
        const ImageSourceSelection(
          preferredId: 'source-1',
          fixedId: 'source-2',
        ),
      ).candidates(original).map((s) => s.id),
      ['source-2'],
    );
    expect(
      ImageRoutePlan(
        registry,
        const ImageSourceSelection(preferredId: 'missing', automatic: true),
      ).candidates(original),
      isEmpty,
    );
  });
  test('custom backups require verified revision and explicit permission', () {
    List<String> ids(ImageSourceRegistry r) => ImageRoutePlan(
      r,
      const ImageSourceSelection(preferredId: 'source-2', automatic: true),
    ).candidates(original).map((s) => s.id).toList();
    expect(ids(syntheticSources(customs: 2)), [
      'source-2',
      'source-1',
      'source-3',
    ]);
    expect(ids(syntheticSources(customs: 2, customBackup: true)), [
      'source-2',
      'source-1',
      'source-3',
      'custom-1',
      'custom-2',
    ]);
    expect(
      ids(syntheticSources(customs: 2, customBackup: true, verified: false)),
      ['source-2', 'source-1', 'source-3'],
    );
  });
  test('verified custom can be preferred without backup permission', () {
    expect(
      ImageRoutePlan(
        syntheticSources(customs: 1),
        const ImageSourceSelection(preferredId: 'custom-1'),
      ).candidates(original).single.id,
      'custom-1',
    );
    expect(
      ImageRoutePlan(
        syntheticSources(customs: 1, verified: false),
        const ImageSourceSelection(preferredId: 'custom-1'),
      ).candidates(original),
      isEmpty,
    );
  });
  test(
    'registry rejects sixth custom source, duplicates and repeated identities',
    () {
      expect(() => syntheticSources(customs: 6), throwsFormatException);
      final source = syntheticSources(customs: 1).sources.last;
      expect(
        () => ImageSourceRegistry(revision: '1', sources: [source, source]),
        throwsFormatException,
      );
      expect(
        () => ImageSourceRegistry(
          revision: '1',
          sources: [
            source,
            ImageSource(
              id: 'second',
              label: 'second',
              kind: ImageSourceKind.custom,
              mapping: BaseImageMapping(
                'https://CUSTOM-1.example.invalid:443/',
              ),
              revision: '1',
            ),
          ],
        ),
        throwsFormatException,
      );
    },
  );
}
