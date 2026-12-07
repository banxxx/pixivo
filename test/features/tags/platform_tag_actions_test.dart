import 'package:flutter_test/flutter_test.dart';
import 'package:share_plus/share_plus.dart';
import 'package:pixivo/features/tags/data/platform_tag_actions.dart';
import 'package:pixivo/features/tags/domain/tag_actions.dart';

void main() {
  test(
    'links encode one tag segment without creating external hosts or queries',
    () {
      const text = ' 夜景 a & b/#?https://invalid.example ';
      final uri = officialTagUri(text);
      expect(uri.scheme, 'https');
      expect(uri.host, 'www.pixiv.net');
      expect(uri.pathSegments, ['tags', text.trim(), 'artworks']);
      expect(uri.query, isEmpty);
      expect(uri.fragment, isEmpty);
      expect(
        Uri.parse(tagDetailLocation(text)).queryParameters['name'],
        text.trim(),
      );
      for (final invalid in ['', '   ', 'a\nb', '\u0000']) {
        expect(() => officialTagUri(invalid), throwsArgumentError);
      }
    },
  );
  test('share provides public tag text and an anchored system sheet', () async {
    ShareParams? sent;
    final actions = PlatformTagActions(
      share: (params) async {
        sent = params;
        return const ShareResult('', ShareResultStatus.success);
      },
    );
    expect(
      await actions.share('夜景', origin: const TagShareOrigin(10, 20, 48, 48)),
      TagShareOutcome.shared,
    );
    expect(sent!.text, '#夜景\n${officialTagUri('夜景')}');
    expect(sent!.sharePositionOrigin!.width, 48);
    expect(sent!.sharePositionOrigin!.top, 20);
  });
  test('dismissed and unavailable shares keep their actual outcome', () async {
    for (final pair in [
      (ShareResultStatus.dismissed, TagShareOutcome.dismissed),
      (ShareResultStatus.unavailable, TagShareOutcome.unavailable),
    ]) {
      final actions = PlatformTagActions(
        share: (_) async => ShareResult('', pair.$1),
      );
      expect(
        await actions.share('tag', origin: const TagShareOrigin(0, 0, 48, 48)),
        pair.$2,
      );
    }
  });
  test('invalid anchor never invokes the platform', () async {
    var calls = 0;
    final actions = PlatformTagActions(
      share: (_) async {
        calls++;
        return const ShareResult('', ShareResultStatus.success);
      },
    );
    for (final o in [
      const TagShareOrigin(0, 0, 0, 1),
      const TagShareOrigin(double.nan, 0, 1, 1),
    ]) {
      await expectLater(actions.share('tag', origin: o), throwsArgumentError);
    }
    expect(calls, 0);
  });
  test(
    'copy and open use the same canonical public URI through substitutes',
    () async {
      String? copied;
      Uri? opened;
      final actions = PlatformTagActions(
        copy: (text) async {
          copied = text;
        },
        launch: (uri) async {
          opened = uri;
          return false;
        },
      );
      await actions.copyLink('夜景/#');
      expect(await actions.open('夜景/#'), isFalse);
      expect(copied, officialTagUri('夜景/#').toString());
      expect(opened, officialTagUri('夜景/#'));
    },
  );
  test('platform exceptions are not reported as success', () async {
    final actions = PlatformTagActions(
      copy: (_) async => throw StateError('synthetic failure'),
    );
    await expectLater(actions.copyLink('tag'), throwsStateError);
  });
}
