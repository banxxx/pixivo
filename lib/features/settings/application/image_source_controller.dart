import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/images/image_source.dart';
import '../../../core/images/image_request_config.dart';
import '../domain/image_source_repository.dart';

final imageSourceBaseRegistryProvider = Provider<ImageSourceRegistry>(
  (_) => ImageSourceRegistry.official(),
);
final imageSourceRegistryProvider = Provider<ImageSourceRegistry>(
  (ref) => ref.watch(imageSourceControllerProvider.select((s) => s.registry)),
);
ImageSourceRegistry _registry(
  ImageSourceRegistry base,
  ImageSourceConfiguration? config,
) => config == null
    ? base
    : ImageSourceRegistry(
        revision: '${base.revision}:${config.revision}',
        sources: [
          ...base.sources.where((s) => s.kind != ImageSourceKind.custom),
          ...config.sources,
        ],
      );
final imageSourceSelectionRepositoryProvider =
    Provider<ImageSourceSelectionRepository?>((_) => null);
final imageSourceScopeProvider = Provider<Object>((_) => 0);
final imageSourceControllerProvider =
    NotifierProvider<ImageSourceController, ImageSourceState>(
      ImageSourceController.new,
    );
final imageRoutePlanProvider = Provider<ImageRoutePlan?>((ref) {
  final selection = ref.watch(
    imageSourceControllerProvider.select((s) => s.selection),
  );
  final ready = ref.watch(imageSourceControllerProvider.select((s) => s.ready));
  final uncertain = ref.watch(
    imageSourceControllerProvider.select((s) => s.uncertain),
  );
  return ready && !uncertain
      ? ImageRoutePlan(ref.watch(imageSourceRegistryProvider), selection)
      : null;
});

final class ImageSourceState {
  ImageSourceState({
    required this.registry,
    this.selection = const ImageSourceSelection(),
    this.configuration,
    this.ready = true,
    this.busy = false,
    this.readFailed = false,
    this.writeFailed = false,
    this.uncertain = false,
    this.result,
    this.retryGeneration = 0,
  });
  final ImageSourceSelection selection;
  final ImageSourceRegistry registry;
  final ImageSourceConfiguration? configuration;
  final bool ready, busy, readFailed, writeFailed;
  final bool uncertain;
  final ImageRouteResult? result;
  final int retryGeneration;
  ImageSourceState copyWith({
    ImageSourceSelection? selection,
    ImageSourceConfiguration? configuration,
    ImageSourceRegistry? registry,
    bool? busy,
    bool? writeFailed,
    bool? uncertain,
    ImageRouteResult? result,
    bool clearResult = false,
    int? retryGeneration,
  }) => ImageSourceState(
    registry: registry ?? this.registry,
    selection: selection ?? this.selection,
    configuration: configuration ?? this.configuration,
    ready: ready,
    busy: busy ?? this.busy,
    readFailed: readFailed,
    writeFailed: writeFailed ?? this.writeFailed,
    uncertain: uncertain ?? this.uncertain,
    result: clearResult ? null : result ?? this.result,
    retryGeneration: retryGeneration ?? this.retryGeneration,
  );
}

final class ImageSourceRemoval {
  const ImageSourceRemoval({
    required this.id,
    required this.revision,
    required this.inUse,
    required this.selection,
    this.replacement,
  });
  final String id;
  final int revision;
  final bool inUse;
  final ImageSource? replacement;
  final ImageSourceSelection selection;
}

class ImageSourceController extends Notifier<ImageSourceState> {
  Future<ImageRequestConfig?> readRequest(ImageSource source) async {
    if (source.requestId == null) return null;
    final repo = ref.read(imageSourceSelectionRepositoryProvider);
    if (repo is! ImageSourceRequestRepository) {
      throw const ImageSourceWriteException(
        ImageSourceWriteFailure.unavailable,
      );
    }
    return repo.readRequest(source);
  }

  int _generation = 0, _resultGeneration = 0;
  ImageSourceSelection? _retry;
  @override
  ImageSourceState build() {
    final repo = ref.watch(imageSourceSelectionRepositoryProvider);
    final generation = ++_generation;
    ref.onDispose(() => _generation++);
    ref.listen(imageSourceScopeProvider, (_, _) => _clearResult());
    ref.listen(imageSourceBaseRegistryProvider, (_, next) {
      _clearResult();
      state = state.copyWith(registry: _registry(next, state.configuration));
    });
    if (repo != null) {
      scheduleMicrotask(() async {
        try {
          final config = repo is ImageSourceConfigurationRepository
              ? await repo.readConfiguration()
              : null;
          final selection = config?.selection ?? await repo.read();
          if (ref.mounted && _generation == generation) {
            state = ImageSourceState(
              registry: _registry(
                ref.read(imageSourceBaseRegistryProvider),
                config,
              ),
              selection: selection,
              configuration: config,
            );
          }
        } catch (_) {
          if (ref.mounted && _generation == generation) {
            state = ImageSourceState(
              registry: ref.read(imageSourceBaseRegistryProvider),
              ready: false,
              readFailed: true,
            );
          }
        }
      });
    }
    return ImageSourceState(
      registry: ref.read(imageSourceBaseRegistryProvider),
      ready: repo == null,
      busy: repo != null,
    );
  }

  void _clearResult() {
    _resultGeneration++;
    state = state.copyWith(clearResult: true);
  }

  void report(ImageRoutePlan plan, Object scope, ImageRouteResult result) {
    if (!ref.mounted ||
        scope != ref.read(imageSourceScopeProvider) ||
        !state.ready ||
        !identical(plan.selection, state.selection) ||
        !identical(plan.registry, state.registry)) {
      return;
    }
    state = state.copyWith(result: result);
  }

  Future<bool> select(String id) async {
    if (state.registry.source(id)?.selectable != true) {
      return false;
    }
    return _save(
      ImageSourceSelection(
        preferredId: id,
        automatic: state.selection.automatic,
        fixedId: state.selection.automatic ? null : id,
      ),
    );
  }

  Future<bool> setAutomatic(bool value) => _save(
    ImageSourceSelection(
      preferredId: state.selection.preferredId,
      automatic: value,
      fixedId: value
          ? null
          : state.result?.actualId ?? state.selection.selectedId,
    ),
  );
  Future<bool> retrySave() =>
      _retry == null ? Future.value(false) : _save(_retry!);
  void reloadImages() {
    if (!state.ready || state.busy) return;
    state = state.copyWith(
      clearResult: true,
      retryGeneration: state.retryGeneration + 1,
    );
  }

  Future<bool> refreshConfiguration() async {
    if (state.busy) return false;
    final previous = state, generation = _generation;
    state = previous.copyWith(busy: true);
    try {
      final repo = ref.read(imageSourceSelectionRepositoryProvider);
      if (repo is! ImageSourceConfigurationRepository) {
        state = previous;
        return false;
      }
      final config = await repo.readConfiguration();
      if (!ref.mounted || generation != _generation) return false;
      state = ImageSourceState(
        registry: _registry(ref.read(imageSourceBaseRegistryProvider), config),
        configuration: config,
        selection: config.selection,
        retryGeneration: previous.retryGeneration,
      );
      _retry = null;
      return true;
    } catch (_) {
      if (ref.mounted && generation == _generation) {
        state = previous.copyWith(busy: false);
      }
      return false;
    }
  }

  Future<bool> _save(ImageSourceSelection next) async {
    if (!state.ready || state.busy || state.uncertain) return false;
    _retry = next;
    try {
      final config = state.configuration;
      await _write(
        next,
        config == null
            ? null
            : ImageSourceConfiguration(
                revision: config.revision + 1,
                selection: next,
                sources: config.sources,
              ),
      );
      _retry = null;
      return true;
    } catch (_) {
      return false;
    }
  }

  ImageSourceConfiguration _editable(int revision) {
    final config = state.configuration;
    if (!state.ready ||
        state.uncertain ||
        state.busy ||
        config == null ||
        ref.read(imageSourceSelectionRepositoryProvider)
            is! ImageSourceConfigurationRepository) {
      throw const ImageSourceWriteException(
        ImageSourceWriteFailure.unavailable,
      );
    }
    if (config.revision != revision) {
      throw const ImageSourceWriteException(ImageSourceWriteFailure.conflict);
    }
    return config;
  }

  Future<void> saveCustom(
    ImageSource source, {
    required bool isNew,
    required int expectedRevision,
    ImageRequestConfig? request,
  }) async {
    final config = _editable(expectedRevision);
    final old = config.sources.where((s) => s.id == source.id).firstOrNull;
    if (source.kind != ImageSourceKind.custom ||
        !source.selectable ||
        ref
            .read(imageSourceBaseRegistryProvider)
            .sources
            .any(
              (s) => s.kind != ImageSourceKind.custom && s.id == source.id,
            ) ||
        (isNew ? old != null : old == null)) {
      throw const ImageSourceWriteException(ImageSourceWriteFailure.conflict);
    }
    if (isNew && config.sources.length >= 5) {
      throw const ImageSourceWriteException(ImageSourceWriteFailure.capacity);
    }
    if (config.sources.any(
      (s) =>
          s.id != source.id &&
          s.mapping.canonical == source.mapping.canonical &&
          s.requestId == null &&
          source.requestId == null,
    )) {
      throw const ImageSourceWriteException(ImageSourceWriteFailure.duplicate);
    }
    final selection = isNew
        ? ImageSourceSelection(
            preferredId: source.id,
            automatic: config.selection.automatic,
            fixedId: config.selection.automatic ? null : source.id,
          )
        : config.selection;
    await _write(
      selection,
      ImageSourceConfiguration(
        revision: config.revision + 1,
        selection: selection,
        sources: [
          for (final entry in config.sources)
            if (entry.id == source.id) source else entry,
          if (isNew) source,
        ],
      ),
      requests: request == null || source.requestId == null
          ? const {}
          : {source.requestId!: request},
    );
  }

  ImageSourceRemoval removal(String id) {
    final config = state.configuration;
    if (config == null || !config.sources.any((s) => s.id == id)) {
      throw const ImageSourceWriteException(ImageSourceWriteFailure.conflict);
    }
    final selection = config.selection;
    final inUse =
        selection.preferredId == id ||
        selection.selectedId == id ||
        state.result?.actualId == id;
    final candidates = state.registry.sources
        .where((s) => s.id != id && s.backup)
        .toList();
    // Preserve registration order for equal preference.
    final replacement = inUse
        ? [
            ...candidates.where((s) => s.kind == ImageSourceKind.builtIn),
            ...candidates.where((s) => s.kind == ImageSourceKind.official),
            ...candidates.where((s) => s.kind == ImageSourceKind.custom),
          ].firstOrNull
        : null;
    if (inUse && replacement == null) {
      throw const ImageSourceWriteException(
        ImageSourceWriteFailure.unavailable,
      );
    }
    return ImageSourceRemoval(
      id: id,
      revision: config.revision,
      inUse: inUse,
      replacement: replacement,
      selection: inUse
          ? ImageSourceSelection(
              preferredId: replacement!.id,
              automatic: selection.automatic,
              fixedId: selection.automatic ? null : replacement.id,
            )
          : selection,
    );
  }

  Future<void> removeCustom(ImageSourceRemoval plan) async {
    final config = _editable(plan.revision), current = removal(plan.id);
    if (current.inUse != plan.inUse ||
        current.replacement?.id != plan.replacement?.id) {
      throw const ImageSourceWriteException(ImageSourceWriteFailure.conflict);
    }
    await _write(
      plan.selection,
      ImageSourceConfiguration(
        revision: config.revision + 1,
        selection: plan.selection,
        sources: config.sources.where((s) => s.id != plan.id).toList(),
      ),
    );
  }

  Future<void> _write(
    ImageSourceSelection next,
    ImageSourceConfiguration? config, {
    Map<String, ImageRequestConfig> requests = const {},
  }) async {
    final previous = state,
        generation = _generation,
        resultGeneration = _resultGeneration;
    state = previous.copyWith(busy: true, writeFailed: false);
    try {
      final repo = ref.read(imageSourceSelectionRepositoryProvider);
      if (config != null && repo is ImageSourceConfigurationRepository) {
        if (repo is ImageSourceRequestRepository) {
          await repo.commitWithRequests(
            config,
            expectedRevision: previous.configuration!.revision,
            requests: requests,
          );
        } else {
          if (requests.isNotEmpty ||
              config.sources.any((s) => s.requestId != null)) {
            throw const ImageSourceWriteException(
              ImageSourceWriteFailure.unavailable,
            );
          }
          await repo.commit(
            config,
            expectedRevision: previous.configuration!.revision,
          );
        }
      } else {
        await repo?.write(next);
      }
      if (!ref.mounted || generation != _generation) {
        throw const ImageSourceWriteException(ImageSourceWriteFailure.conflict);
      }
      state = previous.copyWith(
        selection: next,
        registry: _registry(ref.read(imageSourceBaseRegistryProvider), config),
        configuration: config,
        busy: false,
        writeFailed: false,
        clearResult: true,
      );
    } catch (error) {
      if (ref.mounted && generation == _generation) {
        state = previous.copyWith(
          busy: false,
          writeFailed: true,
          uncertain:
              error is ImageSourceWriteException &&
              error.kind == ImageSourceWriteFailure.uncertain,
          result: state.result,
          clearResult: resultGeneration != _resultGeneration,
        );
      }
      throw error is ImageSourceWriteException
          ? error
          : const ImageSourceWriteException(ImageSourceWriteFailure.storage);
    }
  }
}
