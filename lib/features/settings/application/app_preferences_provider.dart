import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/app_preferences.dart';

final appPreferencesRepositoryProvider = Provider<AppPreferencesRepository?>(
  (ref) => null,
);
final appPreferencesProvider =
    NotifierProvider<AppPreferencesController, AppPreferencesState>(
      AppPreferencesController.new,
    );

enum AppPreferencesError { read, write }

final class AppPreferencesState {
  const AppPreferencesState({
    this.value = const AppPreferences(),
    this.busy = false,
    this.error,
    this.restoreFailed = false,
  });
  final AppPreferences value;
  final bool busy;
  final AppPreferencesError? error;
  final bool restoreFailed;
}

class AppPreferencesController extends Notifier<AppPreferencesState> {
  int _generation = 0;
  @override
  AppPreferencesState build() {
    final repo = ref.watch(appPreferencesRepositoryProvider);
    final generation = ++_generation;
    ref.onDispose(() => _generation++);
    if (repo != null) {
      scheduleMicrotask(() async {
        try {
          final value = await repo.read();
          if (ref.mounted && generation == _generation) {
            state = AppPreferencesState(value: value);
          }
        } catch (_) {
          if (ref.mounted && generation == _generation) {
            state = const AppPreferencesState(
              error: AppPreferencesError.read,
              restoreFailed: true,
            );
          }
        }
      });
    }
    return AppPreferencesState(busy: repo != null);
  }

  Future<bool> update(AppPreferences value) async {
    if (state.busy || state.restoreFailed) return false;
    final old = state.value;
    final generation = _generation;
    state = AppPreferencesState(value: old, busy: true);
    try {
      await ref.read(appPreferencesRepositoryProvider)?.write(value);
      if (!ref.mounted || generation != _generation) return false;
      state = AppPreferencesState(value: value);
      return true;
    } catch (_) {
      if (ref.mounted && generation == _generation) {
        state = AppPreferencesState(
          value: old,
          error: AppPreferencesError.write,
        );
      }
      return false;
    }
  }
}

enum NetworkAccess { unknown, offline, wifi, cellular, other }

final networkAccessProvider = StreamProvider<NetworkAccess>(
  (ref) => Stream.value(NetworkAccess.unknown),
);
final allowImagePreloadProvider = Provider<bool>((ref) {
  final network =
      ref.watch(networkAccessProvider).asData?.value ?? NetworkAccess.unknown;
  final p = ref.watch(appPreferencesProvider).value;
  return network == NetworkAccess.wifi ||
      network == NetworkAccess.other ||
      (network == NetworkAccess.cellular && p.cellularPreload);
});
final allowAnimationAutoplayProvider = Provider<bool>((ref) {
  final p = ref.watch(appPreferencesProvider).value;
  if (p.motion == MotionPreference.reduce) return false;
  return p.autoplay == AnimationAutoplay.always ||
      (p.autoplay == AnimationAutoplay.wifi &&
          ref.watch(networkAccessProvider).asData?.value == NetworkAccess.wifi);
});
