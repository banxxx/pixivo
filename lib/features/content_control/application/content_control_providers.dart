import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/network/cancellation_signal.dart';
import '../../artworks/application/artwork_account_scope.dart';
import '../../artworks/domain/artwork.dart';
import '../../auth/application/auth_providers.dart';
import '../../history/application/local_storage_providers.dart';
import '../data/stored_content_controls_repository.dart';
import '../domain/content_controls.dart';
import 'official_mute_provider.dart';

final contentControlsRepositoryProvider = Provider<ContentControlsRepository>(
  (ref) =>
      StoredContentControlsRepository(ref.watch(localStorageSessionProvider)),
);

final contentControlsProvider =
    NotifierProvider<ContentControlsController, ContentControlsState>(
      ContentControlsController.new,
    );

final class ContentControlsState {
  ContentControlsState({
    LocalContentControls? value,
    this.isRestoring = false,
    this.isSaving = false,
    this.restoreFailed = false,
    this.failure,
    this.sensitiveConfirmedForSession = false,
    Set<String> revealed = const {},
  }) : value = value ?? LocalContentControls(),
       revealed = Set.unmodifiable(revealed);
  final LocalContentControls value;
  final bool isRestoring;
  final bool isSaving;
  final bool restoreFailed;
  final AppFailure? failure;

  /// Volatile confirmation only; never persisted as an account permission.
  final bool sensitiveConfirmedForSession;
  final Set<String> revealed;

  ContentControlsState copyWith({
    LocalContentControls? value,
    bool? isRestoring,
    bool? isSaving,
    bool? restoreFailed,
    AppFailure? failure,
    bool? sensitiveConfirmedForSession,
    Set<String>? revealed,
  }) => ContentControlsState(
    value: value ?? this.value,
    isRestoring: isRestoring ?? this.isRestoring,
    isSaving: isSaving ?? this.isSaving,
    restoreFailed: restoreFailed ?? this.restoreFailed,
    failure: failure,
    sensitiveConfirmedForSession:
        sensitiveConfirmedForSession ?? this.sensitiveConfirmedForSession,
    revealed: revealed ?? this.revealed,
  );
}

final class ContentControlsController extends Notifier<ContentControlsState> {
  int _generation = 0;
  Future<void> _pending = Future.value();
  late ContentControlsRepository _repository;

  @override
  ContentControlsState build() {
    final repository = _repository = ref.watch(
      contentControlsRepositoryProvider,
    );
    ref.watch(artworkAccountScopeProvider);
    ref.watch(currentUserIdProvider);
    final generation = ++_generation;
    _pending = Future.value();
    ref.onDispose(() => _generation++);
    scheduleMicrotask(() {
      if (_current(generation)) unawaited(_restore(generation, repository));
    });
    return ContentControlsState(isRestoring: true);
  }

  Future<void> _restore(
    int generation,
    ContentControlsRepository repository,
  ) async {
    try {
      final value = await repository.read();
      if (_current(generation)) state = ContentControlsState(value: value);
    } catch (error) {
      if (_current(generation)) {
        state = ContentControlsState(
          restoreFailed: true,
          failure: _failure(error),
        );
      }
    }
  }

  Future<bool> setPreferences({
    bool? reduceSensitive,
    bool? confirmSensitive,
    bool? hideAi,
    bool? hideBookmarked,
  }) {
    if ((reduceSensitive != null || confirmSensitive != null) &&
        ref.read(effectiveRestrictedModeProvider)) {
      return Future.value(false);
    }
    return _change(
      (value) => value.copyWith(
        reduceSensitive: reduceSensitive,
        confirmSensitive: confirmSensitive,
        hideAi: hideAi,
        hideBookmarked: hideBookmarked,
      ),
      allowed: () =>
          (reduceSensitive == null && confirmSensitive == null) ||
          !ref.read(effectiveRestrictedModeProvider),
    );
  }

  Future<bool> addRule(HiddenContentRule rule) =>
      _change((value) => value.copyWith(rules: [...value.rules, rule]));
  Future<bool> removeRule(HiddenContentRule rule) => _change(
    (value) => value.copyWith(rules: value.rules.where((item) => item != rule)),
  );

  Future<bool> _change(
    LocalContentControls Function(LocalContentControls) transform, {
    bool Function()? allowed,
  }) {
    if (state.isRestoring || state.restoreFailed) return Future.value(false);
    final generation = _generation;
    final repository = _repository;
    final result = _pending.then((_) async {
      if (!_current(generation) || allowed?.call() == false) return false;
      final value = transform(state.value);
      state = state.copyWith(isSaving: true);
      try {
        await repository.write(value);
        if (!_current(generation)) return false;
        state = state.copyWith(
          value: value,
          isSaving: false,
          revealed: const {},
          sensitiveConfirmedForSession: false,
        );
        return true;
      } catch (error) {
        if (_current(generation)) {
          state = state.copyWith(isSaving: false, failure: _failure(error));
        }
        return false;
      }
    });
    _pending = result.then<void>((_) {});
    return result;
  }

  void reveal(String artworkId) {
    if (state.isRestoring || state.restoreFailed) return;
    state = state.copyWith(revealed: {...state.revealed, artworkId});
  }

  /// A stale local reveal must never grant sensitive or official-mute access.
  bool revealLocal(Artwork artwork) {
    final officialMute = ref.read(officialMuteProvider).value;
    final gate = _resolveGate(
      artwork,
      state,
      restricted: ref.read(effectiveRestrictedModeProvider),
      muted: officialMute?.matches(artwork) ?? artwork.isMuted == true,
    );
    if (gate != ArtworkContentGate.localRule && gate != ArtworkContentGate.ai) {
      return false;
    }
    reveal(artwork.id);
    return true;
  }

  bool confirmSensitive(Artwork artwork, {bool forSession = false}) {
    // Recheck immediately before granting permission: an open prompt cannot
    // override a rule, restricted mode or official mute that changed meanwhile.
    final officialMute = ref.read(officialMuteProvider).value;
    if (_resolveGate(
          artwork,
          state,
          restricted: ref.read(effectiveRestrictedModeProvider),
          muted: officialMute?.matches(artwork) ?? artwork.isMuted == true,
        ) !=
        ArtworkContentGate.sensitive) {
      return false;
    }
    state = state.copyWith(
      revealed: {...state.revealed, artwork.id},
      sensitiveConfirmedForSession:
          state.sensitiveConfirmedForSession || forSession,
    );
    return true;
  }

  bool _current(int generation) => ref.mounted && generation == _generation;
}

final accountContentRepositoryProvider = Provider<AccountContentRepository?>(
  (ref) => null,
);

final accountContentProvider =
    NotifierProvider<AccountContentController, AccountContentState>(
      AccountContentController.new,
    );

final class AccountContentState {
  const AccountContentState({
    this.value,
    this.isLoading = false,
    this.isSaving = false,
    this.failure,
    this.needsVerification = false,
  });
  final AccountContentPreferences? value;
  final bool isLoading;
  final bool isSaving;
  final AppFailure? failure;
  final bool needsVerification;
}

final class AccountContentController extends Notifier<AccountContentState> {
  AccountContentRepository? _repository;
  int _generation = 0;
  CancellationSignal? _request;

  @override
  AccountContentState build() {
    _repository = ref.watch(accountContentRepositoryProvider);
    ref.watch(artworkAccountScopeProvider);
    final userId = ref.watch(currentUserIdProvider);
    final generation = ++_generation;
    _request?.cancel();
    ref.onDispose(() {
      _generation++;
      _request?.cancel();
    });
    if (_repository == null || userId == null) {
      return const AccountContentState();
    }
    scheduleMicrotask(() {
      if (_current(generation)) unawaited(refresh());
    });
    return const AccountContentState(isLoading: true);
  }

  Future<void> refresh() async {
    final repository = _repository;
    if (repository == null ||
        state.isSaving ||
        ref.read(currentUserIdProvider) == null) {
      return;
    }
    final generation = ++_generation;
    _request?.cancel();
    final cancellation = _request = CancellationSignal();
    final previous = state;
    state = AccountContentState(
      value: previous.value,
      isLoading: true,
      needsVerification: previous.needsVerification,
    );
    try {
      final value = await repository.read(cancellation: cancellation);
      if (_current(generation)) state = AccountContentState(value: value);
    } catch (error) {
      if (_current(generation)) {
        state = AccountContentState(
          value: previous.value,
          failure: _failure(error),
          needsVerification: previous.needsVerification,
        );
      }
    }
  }

  Future<void> setShowAi(bool value) => _write(showAi: value);
  Future<void> setRestrictedMode(bool value) => _write(restrictedMode: value);

  Future<void> _write({bool? showAi, bool? restrictedMode}) async {
    final repository = _repository;
    final previous = state.value;
    if (repository == null ||
        previous == null ||
        state.isLoading ||
        state.isSaving ||
        state.needsVerification) {
      return;
    }
    final generation = ++_generation;
    _request?.cancel();
    final cancellation = _request = CancellationSignal();
    state = AccountContentState(value: previous, isSaving: true);
    Object? writeError;
    try {
      if (showAi != null) {
        await repository.setShowAi(showAi, cancellation: cancellation);
      }
      if (restrictedMode != null) {
        await repository.setRestrictedMode(
          restrictedMode,
          cancellation: cancellation,
        );
      }
    } catch (error) {
      writeError = error;
    }
    if (!_current(generation)) return;
    // Read after both success and ambiguous failure. Never replay the write.
    try {
      final confirmed = await repository.read(cancellation: cancellation);
      if (!_current(generation)) return;
      final matches =
          (showAi == null || confirmed.showAi == showAi) &&
          (restrictedMode == null ||
              confirmed.restrictedMode == restrictedMode);
      state = AccountContentState(
        value: confirmed,
        failure: matches
            ? null
            : _failure(
                writeError ?? const AppFailure(AppFailureKind.invalidData),
              ),
      );
    } catch (error) {
      if (_current(generation)) {
        state = AccountContentState(
          value: previous,
          failure: _failure(error),
          needsVerification: true,
        );
      }
    }
  }

  bool _current(int generation) => ref.mounted && generation == _generation;
}

final effectiveRestrictedModeProvider = Provider<bool>(
  (ref) => ref.watch(
    accountContentProvider.select(
      (state) => state.value?.restrictedMode ?? false,
    ),
  ),
);

enum ArtworkContentGate {
  restoring,
  restoreFailed,
  localRule,
  ai,
  sensitive,
  restricted,
  muted,
}

final artworkContentGateProvider = Provider.autoDispose
    .family<ArtworkContentGate?, Artwork>((ref, artwork) {
      final local = ref.watch(contentControlsProvider);
      final restricted = ref.watch(effectiveRestrictedModeProvider);
      final officialMute = ref.watch(
        officialMuteProvider.select((state) => state.value),
      );
      return _resolveGate(
        artwork,
        local,
        restricted: restricted,
        muted: officialMute?.matches(artwork) ?? artwork.isMuted == true,
      );
    });

ArtworkContentGate? _resolveGate(
  Artwork artwork,
  ContentControlsState local, {
  required bool restricted,
  required bool muted,
}) {
  if (local.isRestoring) return ArtworkContentGate.restoring;
  if (local.restoreFailed) return ArtworkContentGate.restoreFailed;
  if (muted) {
    return ArtworkContentGate.muted;
  }
  if (restricted && artwork.isSensitive) {
    return ArtworkContentGate.restricted;
  }
  if (local.revealed.contains(artwork.id)) return null;
  if (local.value.rules.any((rule) => rule.matches(artwork))) {
    return ArtworkContentGate.localRule;
  }
  if (local.value.hideAi && artwork.isAiGenerated) {
    return ArtworkContentGate.ai;
  }
  if ((local.value.reduceSensitive ||
          (local.value.confirmSensitive &&
              !local.sensitiveConfirmedForSession)) &&
      artwork.isSensitive) {
    return ArtworkContentGate.sensitive;
  }
  return null;
}

AppFailure _failure(Object error) =>
    error is AppFailure ? error : const AppFailure(AppFailureKind.unknown);
