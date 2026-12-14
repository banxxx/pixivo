import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/network/cancellation_signal.dart';
import '../../artworks/application/artwork_account_scope.dart';
import '../../artworks/application/artwork_providers.dart';
import '../../auth/application/auth_providers.dart';
import '../domain/official_mute.dart';

final officialMuteRepositoryProvider = Provider<OfficialMuteRepository?>(
  (ref) => null,
);
final officialMuteProvider =
    NotifierProvider<OfficialMuteController, OfficialMuteState>(
      OfficialMuteController.new,
    );

final class OfficialMuteState {
  const OfficialMuteState({
    this.value,
    this.isLoading = false,
    this.isSaving = false,
    this.failure,
    this.needsVerification = false,
  });
  final OfficialMuteList? value;
  final bool isLoading;
  final bool isSaving;
  final AppFailure? failure;
  final bool needsVerification;

  bool get verified =>
      value != null &&
      !isLoading &&
      !isSaving &&
      failure == null &&
      !needsVerification;
}

final class OfficialMuteController extends Notifier<OfficialMuteState> {
  OfficialMuteRepository? _repository;
  int _generation = 0;
  CancellationSignal? _request;
  @override
  OfficialMuteState build() {
    _repository = ref.watch(officialMuteRepositoryProvider);
    ref.watch(artworkAccountScopeProvider);
    final userId = ref.watch(currentUserIdProvider);
    final generation = ++_generation;
    _request?.cancel();
    ref.onDispose(() {
      _generation++;
      _request?.cancel();
    });
    if (_repository == null || userId == null) return const OfficialMuteState();
    scheduleMicrotask(() {
      if (_current(generation)) unawaited(refresh());
    });
    return const OfficialMuteState(isLoading: true);
  }

  Future<void> refresh() async {
    if (_repository == null ||
        state.isSaving ||
        ref.read(currentUserIdProvider) == null) {
      return;
    }
    final generation = ++_generation;
    _request?.cancel();
    final cancellation = _request = CancellationSignal();
    final previous = state;
    state = OfficialMuteState(
      value: previous.value,
      isLoading: true,
      needsVerification: previous.needsVerification,
    );
    try {
      final value = await _repository!.read(cancellation: cancellation);
      if (_current(generation)) state = OfficialMuteState(value: value);
    } catch (error) {
      if (_current(generation)) {
        state = OfficialMuteState(
          value: previous.value,
          failure: _failure(error),
          needsVerification: previous.needsVerification,
        );
      }
    }
  }

  Future<bool> setMuted(OfficialMuteEntry entry, bool muted) async {
    final repository = _repository;
    final before = state.value;
    if (repository == null ||
        before == null ||
        state.isLoading ||
        state.isSaving ||
        state.needsVerification) {
      return false;
    }
    if (before.contains(entry) == muted) return true;
    if (muted && before.count >= before.limit) {
      state = OfficialMuteState(
        value: before,
        failure: const AppFailure(AppFailureKind.permissionDenied),
      );
      return false;
    }
    final generation = ++_generation;
    _request?.cancel();
    final cancellation = _request = CancellationSignal();
    state = OfficialMuteState(value: before, isSaving: true);
    Object? writeError;
    try {
      await repository.setMuted(entry, muted, cancellation: cancellation);
    } catch (error) {
      writeError = error;
    }
    if (!_current(generation)) return false;
    try {
      final confirmed = await repository.read(cancellation: cancellation);
      if (!_current(generation)) return false;
      final matches = confirmed.contains(entry) == muted;
      if (matches) ref.invalidate(artworkProvider);
      state = OfficialMuteState(
        value: confirmed,
        failure: matches
            ? null
            : _failure(
                writeError ?? const AppFailure(AppFailureKind.invalidData),
              ),
      );
      return matches;
    } catch (error) {
      if (_current(generation)) {
        state = OfficialMuteState(
          value: before,
          needsVerification: true,
          failure: _failure(error),
        );
      }
      return false;
    }
  }

  bool _current(int generation) => ref.mounted && _generation == generation;
}

AppFailure _failure(Object error) =>
    error is AppFailure ? error : const AppFailure(AppFailureKind.unknown);
