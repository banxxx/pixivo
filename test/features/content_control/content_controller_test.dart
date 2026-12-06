import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pixivo/features/artworks/application/artwork_account_scope.dart';
import 'package:pixivo/features/artworks/domain/artist.dart';
import 'package:pixivo/features/artworks/domain/artwork.dart';
import 'package:pixivo/features/artworks/domain/artwork_tag.dart';
import 'package:pixivo/features/artworks/domain/image_variants.dart';
import 'package:pixivo/features/auth/application/auth_providers.dart';
import 'package:pixivo/features/content_control/application/content_control_providers.dart';
import 'package:pixivo/features/content_control/application/official_mute_provider.dart';
import 'package:pixivo/features/content_control/domain/content_controls.dart';
import 'package:pixivo/features/content_control/domain/official_mute.dart';

import '../../support/content_fakes.dart';

void main() {
  late ProviderContainer container;
  late SyntheticContentControls local;
  late SyntheticAccountContent account;
  late SyntheticOfficialMute mute;
  var epoch = 1;
  void configure() => container.updateOverrides([
    contentControlsRepositoryProvider.overrideWithValue(local),
    accountContentRepositoryProvider.overrideWithValue(account),
    officialMuteRepositoryProvider.overrideWithValue(mute),
    currentUserIdProvider.overrideWithValue('20000000$epoch'),
    artworkAccountScopeProvider.overrideWithValue(
      ArtworkAccountScope(
        accountScope: 'synthetic-$epoch',
        accountEpoch: epoch,
      ),
    ),
  ]);
  setUp(() {
    epoch = 1;
    local = SyntheticContentControls();
    account = SyntheticAccountContent();
    mute = SyntheticOfficialMute();
    container = ProviderContainer(
      overrides: [
        contentControlsRepositoryProvider.overrideWithValue(local),
        accountContentRepositoryProvider.overrideWithValue(account),
        officialMuteRepositoryProvider.overrideWithValue(mute),
        currentUserIdProvider.overrideWithValue('200000001'),
        artworkAccountScopeProvider.overrideWithValue(
          const ArtworkAccountScope(
            accountScope: 'synthetic-1',
            accountEpoch: 1,
          ),
        ),
      ],
    );
  });
  tearDown(() => container.dispose());
  ContentControlsController controls() =>
      container.read(contentControlsProvider.notifier);
  AccountContentController remote() =>
      container.read(accountContentProvider.notifier);
  OfficialMuteController mutes() =>
      container.read(officialMuteProvider.notifier);
  Future<void> ready() async {
    controls();
    remote();
    mutes();
    await _settle(container);
  }

  final artworkRule = HiddenContentRule(
    kind: HiddenContentKind.artwork,
    value: '100000001',
  );
  const artistMute = OfficialMuteEntry(
    kind: OfficialMuteKind.artist,
    value: '200000009',
    label: '合成作者',
  );
  final artwork = Artwork(
    id: '100000001',
    title: '合成作品',
    artist: const Artist(id: '200000009', name: '合成作者'),
    images: const ImageVariants(),
    tags: [ArtworkTag(name: '風景')],
  );

  test(
    'restoring policies withholds content before any local read completes',
    () async {
      final gate = Completer<LocalContentControls>();
      local.onRead = () => gate.future;
      final subscription = container.listen(
        artworkContentGateProvider(artwork),
        (_, _) {},
      );
      expect(subscription.read(), ArtworkContentGate.restoring);
      gate.complete(LocalContentControls(rules: [artworkRule]));
      await ready();
      expect(subscription.read(), ArtworkContentGate.localRule);
    },
  );
  test(
    'corrupt or unreadable policies remain protected until explicit retry',
    () async {
      local.failRead = true;
      await ready();
      expect(container.read(contentControlsProvider).restoreFailed, isTrue);
      expect(
        container.read(artworkContentGateProvider(artwork)),
        ArtworkContentGate.restoreFailed,
      );
      expect(await controls().addRule(artworkRule), isFalse);
      expect(local.writes, 0);
      local.failRead = false;
      container.invalidate(contentControlsProvider);
      await ready();
      expect(container.read(artworkContentGateProvider(artwork)), isNull);
    },
  );
  test(
    'rapid rule changes serialize and undo does not erase other rules',
    () async {
      await ready();
      final second = HiddenContentRule(
        kind: HiddenContentKind.tag,
        value: '風景',
      );
      final first = controls().addRule(artworkRule);
      final next = controls().addRule(second);
      await Future.wait([first, next]);
      expect(local.value.rules, [artworkRule, second]);
      await controls().removeRule(artworkRule);
      expect(local.value.rules, [second]);
      await controls().addRule(artworkRule);
      expect(local.value.rules.toSet(), {artworkRule, second});
    },
  );
  test('hide saved works commits only after persistence and recovers after failure', () async {
    await ready();
    final gate = Completer<void>();
    local.beforeWrite = () => gate.future;
    local.failWrite = true;
    final pending = controls().setPreferences(hideBookmarked: true);
    await _settle(container);
    expect(container.read(contentControlsProvider).isSaving, isTrue);
    expect(
      container.read(contentControlsProvider).value.hideBookmarked,
      isFalse,
    );
    gate.complete();
    expect(await pending, isFalse);
    expect(
      container.read(contentControlsProvider).value.hideBookmarked,
      isFalse,
    );
    local.failWrite = false;
    local.beforeWrite = null;
    expect(await controls().setPreferences(hideBookmarked: true), isTrue);
    expect(
      container.read(contentControlsProvider).value.hideBookmarked,
      isTrue,
    );
  });
  test(
    'late hide-saved writes cannot apply to a newly selected account',
    () async {
      await ready();
      final gate = Completer<void>();
      local.beforeWrite = () => gate.future;
      final old = controls().setPreferences(hideBookmarked: true);
      await _settle(container);
      local = SyntheticContentControls();
      epoch++;
      configure();
      await ready();
      gate.complete();
      expect(await old, isFalse);
      expect(
        container.read(contentControlsProvider).value.hideBookmarked,
        isFalse,
      );
      expect(local.writes, 0);
    },
  );
  test(
    'failed local writes retain both policy and revealed session state',
    () async {
      local.value = LocalContentControls(rules: [artworkRule]);
      await ready();
      controls().reveal(artwork.id);
      local.failWrite = true;
      expect(await controls().removeRule(artworkRule), isFalse);
      final state = container.read(contentControlsProvider);
      expect(state.value.rules, [artworkRule]);
      expect(state.revealed, contains(artwork.id));
      expect(state.failure, isNotNull);
    },
  );
  test(
    'successful policy changes revoke temporary display permission',
    () async {
      local.value = LocalContentControls(rules: [artworkRule]);
      await ready();
      controls().reveal(artwork.id);
      expect(container.read(artworkContentGateProvider(artwork)), isNull);
      await controls().setPreferences(hideAi: true);
      expect(
        container.read(artworkContentGateProvider(artwork)),
        ArtworkContentGate.localRule,
      );
    },
  );
  test(
    'account switches discard old reads and queued old-account writes',
    () async {
      final oldRead = Completer<LocalContentControls>();
      local.onRead = () => oldRead.future;
      controls();
      await _settle(container);
      final previous = local;
      local = SyntheticContentControls();
      epoch++;
      configure();
      await ready();
      oldRead.complete(LocalContentControls(rules: [artworkRule]));
      await _settle(container);
      expect(container.read(contentControlsProvider).value.rules, isEmpty);
      expect(previous.reads, 1);
      expect(local.reads, 1);
    },
  );
  test(
    'restricted mode preserves and locks local sensitive settings',
    () async {
      local.value = LocalContentControls(
        reduceSensitive: true,
        confirmSensitive: false,
      );
      account.value = const AccountContentPreferences(
        showAi: true,
        restrictedMode: true,
      );
      await ready();
      expect(await controls().setPreferences(reduceSensitive: false), isFalse);
      expect(await controls().setPreferences(confirmSensitive: true), isFalse);
      expect(local.writes, 0);
      await remote().setRestrictedMode(false);
      expect(
        container.read(contentControlsProvider).value.reduceSensitive,
        isTrue,
      );
      expect(
        container.read(contentControlsProvider).value.confirmSensitive,
        isFalse,
      );
      expect(await controls().setPreferences(reduceSensitive: false), isTrue);
    },
  );
  test(
    'a queued sensitive change is refused if restriction is enabled meanwhile',
    () async {
      await ready();
      final gate = Completer<void>();
      local.beforeWrite = () => gate.future;
      final first = controls().setPreferences(hideAi: true);
      final queued = controls().setPreferences(reduceSensitive: true);
      await remote().setRestrictedMode(true);
      gate.complete();
      await first;
      expect(await queued, isFalse);
      expect(local.value.reduceSensitive, isFalse);
    },
  );
  test(
    'account writes are confirmed by GET even after a lost response',
    () async {
      await ready();
      account.loseWriteResponse = true;
      await remote().setShowAi(false);
      final state = container.read(accountContentProvider);
      expect(state.value?.showAi, isFalse);
      expect(state.failure, isNull);
      expect(account.writes, 1);
      expect(account.reads, 2);
    },
  );
  test(
    'a rejected account preference preserves the confirmed server value',
    () async {
      await ready();
      account.rejectWrite = true;
      await remote().setShowAi(false);
      expect(container.read(accountContentProvider).value?.showAi, isTrue);
      expect(container.read(accountContentProvider).failure, isNotNull);
      expect(account.writes, 1);
    },
  );
  test(
    'unconfirmed account writes require a read before the next write',
    () async {
      await ready();
      account.failRead = true;
      await remote().setShowAi(false);
      expect(container.read(accountContentProvider).needsVerification, isTrue);
      expect(container.read(accountContentProvider).value?.showAi, isTrue);
      await remote().setShowAi(false);
      expect(account.writes, 1);
      account.failRead = false;
      await remote().refresh();
      expect(container.read(accountContentProvider).value?.showAi, isFalse);
      expect(account.writes, 1);
    },
  );
  test('concurrent account preference taps send only one write', () async {
    await ready();
    final gate = Completer<void>();
    account.beforeWrite = () => gate.future;
    final first = remote().setShowAi(false);
    await remote().setRestrictedMode(true);
    gate.complete();
    await first;
    expect(account.writes, 1);
    expect(
      container.read(accountContentProvider).value?.restrictedMode,
      isFalse,
    );
  });
  test(
    'late account read results cannot replace a new account preference',
    () async {
      final gate = Completer<AccountContentPreferences>();
      account.onRead = () => gate.future;
      remote();
      await _settle(container);
      final previous = account;
      account = SyntheticAccountContent();
      epoch++;
      configure();
      await ready();
      gate.complete(
        const AccountContentPreferences(showAi: false, restrictedMode: true),
      );
      await _settle(container);
      expect(previous.lastCancellation?.isCancelled, isTrue);
      expect(
        container.read(accountContentProvider).value?.restrictedMode,
        isFalse,
      );
    },
  );
  test('official mute enforces shared account quota before sending', () async {
    mute.limit = 0;
    await ready();
    expect(await mutes().setMuted(artistMute, true), isFalse);
    expect(mute.writes, 0);
    expect(container.read(officialMuteProvider).failure, isNotNull);
  });
  test(
    'mute lost responses reconcile without replay, including removal',
    () async {
      await ready();
      mute.loseWriteResponse = true;
      expect(await mutes().setMuted(artistMute, true), isTrue);
      expect(
        container.read(artworkContentGateProvider(artwork)),
        ArtworkContentGate.muted,
      );
      controls().reveal(artwork.id);
      expect(
        container.read(artworkContentGateProvider(artwork)),
        ArtworkContentGate.muted,
      );
      expect(await mutes().setMuted(artistMute, false), isTrue);
      expect(container.read(artworkContentGateProvider(artwork)), isNull);
      expect(mute.writes, 2);
    },
  );
  test(
    'a confirmed mute list overrides stale metadata after unmuting',
    () async {
      await ready();
      final flagged = Artwork(
        id: '99',
        title: '',
        artist: artwork.artist,
        images: const ImageVariants(),
        isMuted: true,
      );
      expect(container.read(artworkContentGateProvider(flagged)), isNull);
    },
  );
  test(
    'unconfirmed mute writes stay locked until read and never auto replay',
    () async {
      await ready();
      mute.failRead = true;
      expect(await mutes().setMuted(artistMute, true), isFalse);
      expect(container.read(officialMuteProvider).needsVerification, isTrue);
      await mutes().setMuted(artistMute, true);
      expect(mute.writes, 1);
      mute.failRead = false;
      await mutes().refresh();
      expect(
        container.read(officialMuteProvider).value?.contains(artistMute),
        isTrue,
      );
      expect(mute.writes, 1);
    },
  );
  test(
    'rejected mute writes retain the server relationship and error',
    () async {
      await ready();
      mute.rejectWrite = true;
      expect(await mutes().setMuted(artistMute, true), isFalse);
      expect(container.read(officialMuteProvider).value?.entries, isEmpty);
      expect(container.read(officialMuteProvider).failure, isNotNull);
    },
  );
  test('late mute reads are discarded on account switch', () async {
    final gate = Completer<OfficialMuteList>();
    mute.onRead = () => gate.future;
    mutes();
    await _settle(container);
    final previous = mute;
    mute = SyntheticOfficialMute();
    epoch++;
    configure();
    await ready();
    gate.complete(OfficialMuteList(entries: [artistMute], count: 1, limit: 10));
    await _settle(container);
    expect(previous.lastCancellation?.isCancelled, isTrue);
    expect(container.read(officialMuteProvider).value?.entries, isEmpty);
  });
  test(
    'tags match exact originals; local rules deduplicate by kind and value',
    () {
      final tag = HiddenContentRule(
        kind: HiddenContentKind.tag,
        value: '  風景  ',
      );
      final translated = HiddenContentRule(
        kind: HiddenContentKind.tag,
        value: '风景',
      );
      expect(tag.matches(artwork), isTrue);
      expect(translated.matches(artwork), isFalse);
      expect(
        LocalContentControls(rules: [tag, tag, artworkRule]).rules,
        hasLength(2),
      );
    },
  );
}

Future<void> _settle(ProviderContainer container) async {
  for (var i = 0; i < 4; i++) {
    await container.pump();
    await Future<void>.delayed(Duration.zero);
  }
}
