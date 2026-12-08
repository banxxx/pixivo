import 'package:flutter_test/flutter_test.dart';
import 'package:share_plus/share_plus.dart';
import 'package:pixivo/features/novels/domain/novel_link_actions.dart';
import 'package:pixivo/features/novels/data/platform_novel_link_actions.dart';

void main() {
  const origin = (left: 10.0, top: 20.0, width: 48.0, height: 48.0);
  test(
    'T1 link actions construct fixed HTTPS novel path without private metadata',
    () async {
      final copied = <String>[], opened = <Uri>[];
      final shares = <ShareParams>[];
      final a = PlatformNovelLinkActions(
        copy: (v) async {
          copied.add(v);
        },
        launch: (v) async {
          opened.add(v);
          return true;
        },
        share: (v) async {
          shares.add(v);
          return const ShareResult('', ShareResultStatus.success);
        },
      );
      await a.copyLink('810001');
      expect(await a.open('810001'), true);
      expect(await a.share('810001', origin: origin), NovelShareOutcome.shared);
      expect(copied, ['https://www.pixiv.net/novel/show.php?id=810001']);
      expect(opened.single.toString(), copied.single);
      expect(shares.single.text, copied.single);
      expect(shares.single.sharePositionOrigin!.width, 48);
    },
  );
  for (final id in [
    '0',
    '-1',
    '810001?x=1',
    'https://elsewhere.invalid',
    '../1',
    ' 1',
  ]) {
    test('T1 invalid novel link $id never reaches platform', () async {
      var calls = 0;
      final a = PlatformNovelLinkActions(
        copy: (v) async {
          calls++;
        },
        launch: (v) async {
          calls++;
          return true;
        },
        share: (v) async {
          calls++;
          return const ShareResult('', ShareResultStatus.dismissed);
        },
      );
      expect(() => a.copyLink(id), throwsArgumentError);
      expect(() => a.open(id), throwsArgumentError);
      await expectLater(a.share(id, origin: origin), throwsArgumentError);
      expect(calls, 0);
    });
  }
  test(
    'T1 invalid share anchor and unavailable platform do not report success',
    () async {
      var calls = 0;
      final a = PlatformNovelLinkActions(
        share: (v) async {
          calls++;
          return const ShareResult('', ShareResultStatus.unavailable);
        },
      );
      await expectLater(
        a.share(
          '810001',
          origin: (left: double.nan, top: 0.0, width: 48.0, height: 48.0),
        ),
        throwsArgumentError,
      );
      expect(calls, 0);
      expect(
        await a.share('810001', origin: origin),
        NovelShareOutcome.unavailable,
      );
    },
  );
}
