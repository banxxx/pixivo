import 'package:flutter_test/flutter_test.dart';
import 'package:pixivo/core/errors/app_failure.dart';
import 'package:pixivo/features/content_control/data/remote_account_content_repository.dart';
import 'package:pixivo/features/content_control/data/remote_official_mute_repository.dart';
import 'package:pixivo/features/content_control/data/platform_official_content_actions.dart';
import 'package:pixivo/features/content_control/domain/official_mute.dart';

import '../../support/synthetic_metadata.dart';

void main() {
  late SyntheticMetadata api;
  setUp(() => api = SyntheticMetadata());
  tearDown(() => api.client.close());

  test('reads distinct account preferences and preserves false', () async {
    api.respond = (r) => syntheticJson(
      r.uri.path.contains('ai-show')
          ? {'show_ai': false}
          : {'is_restricted_mode_enabled': true},
    );
    final value = await RemoteAccountContentRepository(api.client).read();
    expect(value.showAi, isFalse);
    expect(value.restrictedMode, isTrue);
    expect(api.requests.map((r) => r.uri.path), [
      '/v1/user/ai-show-settings',
      '/v1/user/restricted-mode-settings',
    ]);
  });

  test(
    'writes exact preference paths and boolean fields without query filters',
    () async {
      final repo = RemoteAccountContentRepository(api.client);
      await repo.setShowAi(false);
      await repo.setRestrictedMode(true);
      expect(api.requests.first.uri.path, '/v1/user/ai-show-settings/edit');
      expect(api.requests.first.form, {'show_ai': 'false'});
      expect(api.requests.last.uri.path, '/v1/user/restricted-mode-settings');
      expect(api.requests.last.form, {'is_restricted_mode_enabled': 'true'});
      expect(
        api.requests.every(
          (r) => r.options.method == 'POST' && !r.uri.hasQuery,
        ),
        isTrue,
      );
    },
  );

  test('unknown account settings never default to false', () async {
    api.respond = (_) => syntheticJson({'show_ai': 0});
    await expectLater(
      RemoteAccountContentRepository(api.client).read(),
      throwsA(
        isA<AppFailure>().having(
          (f) => f.kind,
          'kind',
          AppFailureKind.invalidData,
        ),
      ),
    );
  });

  test('reads wrapped mute users and tags with server quota', () async {
    api.respond = (_) => syntheticJson(_muteResponse());
    final list = await RemoteOfficialMuteRepository(api.client).read();
    expect(api.requests.single.uri.path, '/v1/mute/list');
    expect(list.count, 2);
    expect(list.limit, 7);
    expect(list.entries.map((entry) => (entry.kind, entry.value)), [
      (OfficialMuteKind.artist, '200000001'),
      (OfficialMuteKind.tag, '雪 夜'),
    ]);
  });

  for (final kind in OfficialMuteKind.values) {
    for (final muted in [true, false]) {
      test('serializes $kind mute=$muted as a single exact form value', () async {
        final value = kind == OfficialMuteKind.artist ? '200000001' : '雪 夜 & +';
        await RemoteOfficialMuteRepository(api.client).setMuted(
          OfficialMuteEntry(kind: kind, value: value, label: '合成'),
          muted,
        );
        expect(api.requests.single.uri.path, '/v1/mute/edit');
        expect(api.requests.single.form, {
          '${muted ? 'add' : 'delete'}_${kind == OfficialMuteKind.artist ? 'user_ids' : 'tags'}[]':
              value,
        });
      });
    }
  }

  test('malformed mute records fail without claiming an empty list', () async {
    api.respond = (_) => syntheticJson({
      ..._muteResponse(),
      'muted_users': [
        {
          'user': {'id': null},
        },
      ],
    });
    await expectLater(
      RemoteOfficialMuteRepository(api.client).read(),
      throwsA(isA<AppFailure>()),
    );
  });

  test('official report action constructs a verified work target and reports failure', () async {
    final opened = <Uri>[];
    final actions = PlatformOfficialContentActions(
      launch: (uri) async {
        opened.add(uri);
        return false;
      },
    );
    expect(await actions.openArtworkForReport('100000001'), isFalse);
    expect(
      opened.single.toString(),
      'https://www.pixiv.net/artworks/100000001',
    );
    await expectLater(
      actions.openArtworkForReport('1?unsafe=x'),
      throwsA(isA<AppFailure>()),
    );
    expect(opened.length, 1);
  });
  test(
    'artist report action opens the official user path with no reason or query',
    () async {
      final opened = <Uri>[];
      final actions = PlatformOfficialContentActions(
        launch: (uri) async {
          opened.add(uri);
          return true;
        },
      );
      expect(await actions.openArtistForReport('200000009'), isTrue);
      expect(opened.single.toString(), 'https://www.pixiv.net/users/200000009');
      for (final id in [
        '0',
        '-1',
        '1?reason=spam',
        '../1',
        'https://example.invalid',
      ]) {
        await expectLater(
          actions.openArtistForReport(id),
          throwsA(isA<AppFailure>()),
        );
      }
      expect(opened, hasLength(1));
    },
  );
  test(
    'artist launcher errors become safe failures without raw details',
    () async {
      final actions = PlatformOfficialContentActions(
        launch: (_) async => throw StateError('synthetic platform failure'),
      );
      await expectLater(
        actions.openArtistForReport('200000009'),
        throwsA(
          isA<AppFailure>().having(
            (e) => e.kind,
            'kind',
            AppFailureKind.unknown,
          ),
        ),
      );
    },
  );
}

Map<String, Object?> _muteResponse() => {
  'muted_users': [
    {
      'user': {'id': 200000001, 'name': '合成作者'},
    },
  ],
  'muted_tags': [
    {
      'tag': {'name': '雪 夜'},
    },
  ],
  'muted_count': 2,
  'mute_limit_count': 7,
};
