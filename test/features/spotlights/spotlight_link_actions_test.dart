import 'package:flutter_test/flutter_test.dart';
import 'package:share_plus/share_plus.dart';
import 'package:pixivo/features/spotlights/data/platform_spotlight_link_actions.dart';
import 'package:pixivo/features/spotlights/domain/spotlight_link_actions.dart';

void main() {
  const origin = (left: 1.0, top: 2.0, width: 80.0, height: 60.0);
  final uri = Uri.parse('https://www.pixivision.net/ja/a/920100/');
  test(
    'T3 platform adapter forwards validated copy and external browser target',
    () async {
      final copied = <String>[], launched = <Uri>[];
      final links = PlatformSpotlightLinkActions(
        copy: (v) async {
          copied.add(v);
        },
        launch: (v) async {
          launched.add(v);
          return true;
        },
      );
      await links.copy('920100', uri);
      expect(await links.open('920100', uri), true);
      expect(copied, [uri.toString()]);
      expect(launched, [uri]);
    },
  );
  test('T3 platform rejects mismatched hosts ids queries and protocols before callback', () async {
    var calls = 0;
    final links = PlatformSpotlightLinkActions(
      copy: (_) async {
        calls++;
      },
      launch: (_) async {
        calls++;
        return true;
      },
    );
    for (final u in [
      'http://www.pixivision.net/zh/a/920100',
      'https://www.pixivision.net/zh/a/1',
      'https://www.pixivision.net.evil.invalid/zh/a/920100',
      'https://www.pixivision.net/zh/a/920100?x=1',
      'https://www.pixivision.net/zh/a/920100#x',
    ]) {
      expect(() => links.copy('920100', Uri.parse(u)), throwsArgumentError);
      expect(() => links.open('920100', Uri.parse(u)), throwsArgumentError);
    }
    expect(calls, 0);
  });
  test(
    'T3 platform maps native share outcomes and supplies actual anchor',
    () async {
      final captured = <ShareParams>[];
      var status = ShareResultStatus.success;
      final links = PlatformSpotlightLinkActions(
        share: (p) async {
          captured.add(p);
          return ShareResult('synthetic', status);
        },
      );
      expect(
        await links.share('920100', uri, origin: origin),
        SpotlightLinkResult.shared,
      );
      status = ShareResultStatus.dismissed;
      expect(
        await links.share('920100', uri, origin: origin),
        SpotlightLinkResult.dismissed,
      );
      status = ShareResultStatus.unavailable;
      expect(
        await links.share('920100', uri, origin: origin),
        SpotlightLinkResult.unavailable,
      );
      expect(captured.first.text, uri.toString());
      expect(captured.first.sharePositionOrigin!.width, 80);
    },
  );
  test(
    'T3 platform rejects invalid share origin without invoking native callback',
    () async {
      var calls = 0;
      final links = PlatformSpotlightLinkActions(
        share: (p) async {
          calls++;
          return const ShareResult('synthetic', ShareResultStatus.success);
        },
      );
      await expectLater(
        links.share(
          '920100',
          uri,
          origin: (left: 0, top: 0, width: 0, height: 1),
        ),
        throwsArgumentError,
      );
      await expectLater(
        links.share(
          '920100',
          uri,
          origin: (left: double.nan, top: 0, width: 1, height: 1),
        ),
        throwsArgumentError,
      );
      expect(calls, 0);
    },
  );
}
