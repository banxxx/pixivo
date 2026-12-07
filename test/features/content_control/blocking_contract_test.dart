import 'package:flutter_test/flutter_test.dart';
import 'package:pixivo/features/content_control/data/platform_blocking_links.dart';
import 'package:pixivo/features/content_control/data/remote_official_mute_repository.dart';
import 'package:pixivo/features/content_control/domain/official_mute.dart';

import '../../support/synthetic_metadata.dart';

void main() {
  late SyntheticMetadata api;
  setUp(() => api = SyntheticMetadata());
  tearDown(() => api.client.close());
  Map<String, Object?> response(Object user) => {
    'muted_users': [
      {'user': user},
    ],
    'muted_tags': [],
    'muted_count': 1,
    'mute_limit_count': 7,
  };
  test(
    'mute optional display fields use existing artist image host policy',
    () async {
      api.respond = (_) => syntheticJson(
        response({
          'id': 940001,
          'name': '合成',
          'account': ' moon ',
          'profile_image_urls': {
            'medium': 'https://i.pximg.net/synthetic/avatar.png',
          },
        }),
      );
      final e = (await RemoteOfficialMuteRepository(
        api.client,
      ).read()).entries.single;
      expect(e.accountName, 'moon');
      expect(
        e.avatarUrl.toString(),
        'https://i.pximg.net/synthetic/avatar.png',
      );
    },
  );
  test(
    'missing or unsafe optional avatars remain absent without hiding rule',
    () async {
      for (final url in [
        'http://i.pximg.net/a.png',
        'https://evil.invalid/a.png',
        'https://x@i.pximg.net/a.png',
        'https://i.pximg.net:444/a.png',
        'https://i.pximg.net/a.png#x',
      ]) {
        api.respond = (_) => syntheticJson(
          response({
            'id': 940001,
            'name': '合成',
            'profile_image_urls': {'medium': url},
          }),
        );
        final e = (await RemoteOfficialMuteRepository(
          api.client,
        ).read()).entries.single;
        expect(e.accountName, isNull);
        expect(e.avatarUrl, isNull);
        expect(e.value, '940001');
      }
    },
  );
  test('optional profile metadata does not change mute identity', () {
    const a = OfficialMuteEntry(
      kind: OfficialMuteKind.artist,
      value: '940001',
      label: '旧',
    );
    final b = OfficialMuteEntry(
      kind: OfficialMuteKind.artist,
      value: '940001',
      label: '新',
      accountName: 'new',
      avatarUrl: Uri.parse('https://i.pximg.net/a.png'),
    );
    expect(a, b);
    expect(a.hashCode, b.hashCode);
  });
  test('Premium adapter only opens fixed public information target', () async {
    final opened = <Uri>[];
    final actions = PlatformBlockingLinks(
      launch: (uri) async {
        opened.add(uri);
        return true;
      },
    );
    expect(await actions.openPremiumInformation(), isTrue);
    expect(opened.single.toString(), 'https://www.pixiv.net/premium.php');
    expect(opened.single.userInfo, isEmpty);
    expect(opened.single.hasQuery, isFalse);
  });
  test('Premium rejection and exception return failure', () async {
    expect(
      await PlatformBlockingLinks(launch: (_) async => false)
          .openPremiumInformation(),
      isFalse,
    );
    expect(
      await PlatformBlockingLinks(
        launch: (_) async => throw StateError('synthetic'),
      ).openPremiumInformation(),
      isFalse,
    );
  });
}
