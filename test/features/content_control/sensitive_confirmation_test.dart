import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pixivo/features/artworks/application/artwork_account_scope.dart';
import 'package:pixivo/features/artworks/domain/artist.dart';
import 'package:pixivo/features/artworks/domain/artwork.dart';
import 'package:pixivo/features/artworks/domain/image_variants.dart';
import 'package:pixivo/features/auth/application/auth_providers.dart';
import 'package:pixivo/features/content_control/application/content_control_providers.dart';
import 'package:pixivo/features/content_control/application/official_mute_provider.dart';
import 'package:pixivo/features/content_control/domain/content_controls.dart';
import 'package:pixivo/features/content_control/domain/official_mute.dart';

import '../../support/content_fakes.dart';

void main() {
  late ProviderContainer c;
  late SyntheticContentControls local;
  late SyntheticOfficialMute mute;
  Artwork work(String id, {bool ai = false}) => Artwork(
    id: id,
    title: '合成',
    artist: const Artist(id: '200000009'),
    images: const ImageVariants(),
    ageRestriction: 1,
    aiType: ai ? 2 : 1,
  );
  setUp(() {
    local = SyntheticContentControls();
    mute = SyntheticOfficialMute();
    c = ProviderContainer(
      overrides: [
        contentControlsRepositoryProvider.overrideWithValue(local),
        officialMuteRepositoryProvider.overrideWithValue(mute),
        currentUserIdProvider.overrideWithValue('synthetic-user'),
        artworkAccountScopeProvider.overrideWithValue(
          const ArtworkAccountScope(accountScope: 'synthetic', accountEpoch: 1),
        ),
      ],
    );
  });
  tearDown(() => c.dispose());
  Future<void> ready() async {
    c.read(contentControlsProvider);
    c.read(officialMuteProvider);
    for (var i = 0; i < 8; i++) {
      await Future<void>.delayed(Duration.zero);
      await c.pump();
    }
  }

  test('single confirmation permits only the selected artwork without storage writes', () async {
    await ready();
    expect(
      c.read(contentControlsProvider.notifier).confirmSensitive(work('1')),
      isTrue,
    );
    expect(c.read(artworkContentGateProvider(work('1'))), isNull);
    expect(
      c.read(artworkContentGateProvider(work('2'))),
      ArtworkContentGate.sensitive,
    );
    expect(local.writes, 0);
  });
  test(
    'session confirmation skips prompts but never local rules or hidden AI',
    () async {
      local.value = LocalContentControls(
        hideAi: true,
        rules: [HiddenContentRule(kind: HiddenContentKind.artwork, value: '3')],
      );
      await ready();
      expect(
        c
            .read(contentControlsProvider.notifier)
            .confirmSensitive(work('1'), forSession: true),
        isTrue,
      );
      expect(c.read(artworkContentGateProvider(work('2'))), isNull);
      expect(
        c.read(artworkContentGateProvider(work('3'))),
        ArtworkContentGate.localRule,
      );
      expect(
        c.read(artworkContentGateProvider(work('4', ai: true))),
        ArtworkContentGate.ai,
      );
      expect(local.writes, 0);
    },
  );
  test(
    'reduced sensitive filtering is not disabled by a session confirmation',
    () async {
      local.value = LocalContentControls(reduceSensitive: true);
      await ready();
      c
          .read(contentControlsProvider.notifier)
          .confirmSensitive(work('1'), forSession: true);
      expect(
        c.read(artworkContentGateProvider(work('2'))),
        ArtworkContentGate.sensitive,
      );
    },
  );
  test(
    'policy updates and new account scopes revoke all volatile confirmations',
    () async {
      await ready();
      final ctl = c.read(contentControlsProvider.notifier);
      ctl.confirmSensitive(work('1'), forSession: true);
      await ctl.setPreferences(hideAi: true);
      expect(
        c.read(contentControlsProvider).sensitiveConfirmedForSession,
        isFalse,
      );
      ctl.confirmSensitive(work('1'), forSession: true);
      c.updateOverrides([
        contentControlsRepositoryProvider.overrideWithValue(local),
        officialMuteRepositoryProvider.overrideWithValue(mute),
        currentUserIdProvider.overrideWithValue('synthetic-user'),
        artworkAccountScopeProvider.overrideWithValue(
          const ArtworkAccountScope(
            accountScope: 'new-synthetic',
            accountEpoch: 2,
          ),
        ),
      ]);
      await ready();
      expect(
        c.read(contentControlsProvider).sensitiveConfirmedForSession,
        isFalse,
      );
    },
  );
  test(
    'confirmation rechecks a newly applied mute and refuses to reveal',
    () async {
      await ready();
      mute.entries.add(
        const OfficialMuteEntry(
          kind: OfficialMuteKind.artist,
          value: '200000009',
          label: '合成作者',
        ),
      );
      await c.read(officialMuteProvider.notifier).refresh();
      expect(
        c
            .read(contentControlsProvider.notifier)
            .confirmSensitive(work('1'), forSession: true),
        isFalse,
      );
      expect(c.read(contentControlsProvider).revealed, isEmpty);
    },
  );
}
