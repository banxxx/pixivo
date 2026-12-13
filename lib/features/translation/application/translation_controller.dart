import 'dart:async';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/demo_interactions.dart';
import '../../../core/network/cancellation_signal.dart';
import '../domain/translation_configuration.dart';

final translationRepositoryProvider = Provider<TranslationRepository?>(
  (ref) => null,
);
final translationGatewayProvider = Provider<TranslationGateway?>((ref) => null);
final translationPreviewProvider = Provider<TranslationPreview?>((ref) {
  if (!ref.watch(demoInteractionsProvider)) return null;
  final service = ref.watch(translationGatewayProvider);
  return service is TranslationPreview &&
          identical(service, ref.watch(translationRepositoryProvider))
      ? service
      : null;
});
final translationTimeoutProvider = Provider<Duration>(
  (ref) => const Duration(seconds: 25),
);
final translationControllerProvider =
    NotifierProvider<TranslationController, TranslationState>(
      TranslationController.new,
    );

final class TranslationState {
  TranslationState({
    TranslationDirectory? directory,
    this.draft,
    this.loading = false,
    this.testing = false,
    this.discovering = false,
    this.saving = false,
    this.dirty = false,
    this.failure,
    this.reply,
    this.discoveryEmpty = false,
    this.mustReload = false,
    this.lastTest,
  }) : directory = directory ?? TranslationDirectory();
  final TranslationDirectory directory;
  final TranslationVendor? draft;
  final bool loading,
      testing,
      discovering,
      saving,
      dirty,
      discoveryEmpty,
      mustReload;
  final TranslationFailure? failure;
  final TranslationTestReply? reply;
  final TranslationTestObservation? lastTest;
  bool get busy => testing || discovering || saving || loading;
  TranslationState copy({
    TranslationDirectory? directory,
    TranslationVendor? draft,
    bool clearDraft = false,
    bool? loading,
    bool? testing,
    bool? discovering,
    bool? saving,
    bool? dirty,
    TranslationFailure? failure,
    bool clearFailure = false,
    TranslationTestReply? reply,
    bool clearReply = false,
    bool? discoveryEmpty,
    bool? mustReload,
    TranslationTestObservation? lastTest,
  }) => TranslationState(
    directory: directory ?? this.directory,
    draft: clearDraft ? null : draft ?? this.draft,
    loading: loading ?? this.loading,
    testing: testing ?? this.testing,
    discovering: discovering ?? this.discovering,
    saving: saving ?? this.saving,
    dirty: dirty ?? this.dirty,
    failure: clearFailure ? null : failure ?? this.failure,
    reply: clearReply ? null : reply ?? this.reply,
    discoveryEmpty: discoveryEmpty ?? this.discoveryEmpty,
    mustReload: mustReload ?? this.mustReload,
    lastTest: lastTest ?? this.lastTest,
  );
}

final class TranslationController extends Notifier<TranslationState> {
  String? _key;
  bool get pendingCredential => _key != null;
  CancellationSignal? _operation;
  bool _loaded = false;
  bool _pendingWrite = false;
  final _sessions =
      <String, ({TranslationVendor vendor, String? key, bool dirty})>{};
  bool get hasDrafts => state.dirty || _sessions.values.any((s) => s.dirty);
  TranslationVendor? get pendingVendor => state.dirty
      ? state.draft
      : _sessions.values.where((s) => s.dirty).map((s) => s.vendor).firstOrNull;
  @override
  TranslationState build() {
    ref.onDispose(() {
      _operation?.cancel();
      _key = null;
      _sessions.clear();
    });
    return TranslationState();
  }

  String _id() {
    final random = Random.secure();
    return List.generate(
      16,
      (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ).join();
  }

  Future<void> load({bool reset = false}) async {
    if (_pendingWrite ||
        state.busy ||
        ((_loaded || state.mustReload) && !reset)) {
      return;
    }
    if (reset) discardSession();
    state = state.copy(loading: true, clearFailure: true);
    try {
      final directory =
          await ref
              .read(translationRepositoryProvider)
              ?.read()
              .timeout(ref.read(translationTimeoutProvider)) ??
          TranslationDirectory();
      if (!ref.mounted) return;
      _loaded = true;
      state = state.copy(
        directory: directory,
        loading: false,
        mustReload: false,
      );
    } catch (_) {
      if (ref.mounted) {
        state = state.copy(
          loading: false,
          failure: TranslationFailure.storage,
          mustReload: true,
        );
      }
    }
  }

  void _remember() {
    if (state.draft case final v?) {
      _sessions[v.id] = (vendor: v, key: _key, dirty: state.dirty);
    }
  }

  void openVendor(TranslationVendor vendor, {bool snapshot = false}) {
    if (state.saving || state.loading) return;
    cancel();
    _remember();
    final session = snapshot ? null : _sessions[vendor.id];
    _key = session?.key;
    state = state.copy(
      draft: session?.vendor ?? vendor,
      dirty: session?.dirty ?? false,
      clearReply: true,
      clearFailure: true,
      discoveryEmpty: false,
    );
  }

  void create(String name, String baseUrl, TranslationProtocol protocol) {
    final id = _id();
    openVendor(
      ref.read(translationPreviewProvider)?.template(id, name, protocol, 1) ??
          TranslationVendor(
            id: id,
            name: name,
            baseUrl: baseUrl,
            protocol: protocol,
          ),
    );
    state = state.copy(dirty: true);
  }

  void change({
    String? name,
    String? baseUrl,
    TranslationProtocol? protocol,
    bool? requiresKey,
  }) {
    if (state.saving ||
        state.loading ||
        state.mustReload ||
        state.draft == null) {
      return;
    }
    final v = state.draft!;
    final preview = ref.read(translationPreviewProvider);
    if (preview != null) {
      if (protocol != null && protocol != v.protocol) {
        cancel();
        state = state.copy(
          draft: preview.template(
            v.id,
            name ?? v.name,
            protocol,
            v.version + 1,
          ),
          dirty: true,
          clearFailure: true,
          clearReply: true,
          discoveryEmpty: false,
        );
        return;
      }
      requiresKey = false;
      baseUrl = null;
    }
    final requestChanged =
        (baseUrl != null && baseUrl != v.baseUrl) ||
        (protocol != null && protocol != v.protocol) ||
        (requiresKey != null && requiresKey != v.requiresKey);
    if (!requestChanged && (name == null || name == v.name)) return;
    if (requestChanged) {
      cancel();
      _key = null;
    }
    state = state.copy(
      draft: v.copyWith(
        name: name,
        baseUrl: baseUrl,
        protocol: protocol,
        requiresKey: requiresKey,
        version: requestChanged ? v.version + 1 : v.version,
        clearCredential: requestChanged,
        testedModels: requestChanged ? const [] : v.testedModels,
      ),
      dirty: true,
      clearReply: requestChanged,
      clearFailure: true,
    );
  }

  void replaceKey(String key) {
    if (ref.read(translationPreviewProvider) != null) return;
    if (state.saving ||
        state.loading ||
        state.mustReload ||
        state.draft == null) {
      return;
    }
    cancel();
    _key = key.isEmpty ? null : key;
    final v = state.draft!;
    state = state.copy(
      draft: v.copyWith(
        version: v.version + 1,
        credentialRef: key.isEmpty ? null : _id(),
        clearCredential: key.isEmpty,
        testedModels: const [],
      ),
      dirty: true,
      clearReply: true,
      clearFailure: true,
    );
  }

  bool addModel(String id, String name, {bool select = true}) {
    final v = state.draft;
    if (state.busy || state.mustReload || v == null) return false;
    if (!TranslationModel.validId(id) ||
        name.length > 100 ||
        v.models.any((m) => m.id == id)) {
      state = state.copy(failure: TranslationFailure.invalid);
      return false;
    }
    state = state.copy(
      draft: v.copyWith(
        models: [
          ...v.models,
          TranslationModel(id, name: name),
        ],
        selectedModel: select ? id : v.selectedModel,
      ),
      dirty: true,
      clearReply: true,
      clearFailure: true,
    );
    return true;
  }

  void selectModel(String id) {
    final v = state.draft;
    if (state.saving ||
        state.mustReload ||
        v == null ||
        !v.models.any((m) => m.id == id)) {
      return;
    }
    cancel();
    state = state.copy(
      draft: v.copyWith(selectedModel: id),
      dirty: true,
      clearReply: true,
      clearFailure: true,
    );
  }

  bool _current(CancellationSignal signal) =>
      ref.mounted && identical(signal, _operation) && !signal.isCancelled;
  void cancel() {
    _operation?.cancel();
    _operation = null;
    if (ref.mounted) state = state.copy(testing: false, discovering: false);
  }

  Future<String?> _credential(TranslationVendor vendor) async {
    if (!vendor.requiresKey) return null;
    if (_key != null) return _key;
    if (vendor.credentialRef == null) {
      throw const TranslationException(TranslationFailure.invalid);
    }
    final key = await ref
        .read(translationRepositoryProvider)
        ?.credential(vendor.credentialRef!);
    if (key == null || key.isEmpty) {
      throw const TranslationException(TranslationFailure.invalid);
    }
    return key;
  }

  Future<void> _run({required bool discover}) async {
    final v = state.draft;
    if (state.busy || state.mustReload || v == null) return;
    final preview = ref.read(translationPreviewProvider);
    if (preview == null && !v.supported) {
      state = state.copy(failure: TranslationFailure.unsupported);
      return;
    }
    if (!(preview?.accepts(v) ?? v.valid) || (!discover && !v.modelValid)) {
      state = state.copy(failure: TranslationFailure.invalid);
      return;
    }
    final gateway = ref.read(translationGatewayProvider);
    if (gateway == null) {
      state = state.copy(failure: TranslationFailure.unsupported);
      return;
    }
    final signal = CancellationSignal();
    _operation = signal;
    state = state.copy(
      testing: !discover,
      discovering: discover,
      clearFailure: true,
      clearReply: !discover,
      discoveryEmpty: false,
    );
    Future<void> work() async {
      final key = await _credential(v);
      signal.throwIfCancelled();
      if (discover) {
        final models = await gateway.discover(v, key, signal);
        if (!_current(signal)) return;
        final merged = {
          for (final m in v.models) m.id: m,
          for (final m in models) m.id: m,
        };
        state = state.copy(
          draft: v.copyWith(models: merged.values),
          dirty: state.dirty || models.isNotEmpty,
          discoveryEmpty: models.isEmpty,
        );
      } else {
        final reply = await gateway.test(v, key, signal);
        if (!_current(signal)) return;
        if (reply.text.trim().isEmpty ||
            (key != null && reply.text.contains(key))) {
          throw const TranslationException(TranslationFailure.emptyReply);
        }
        state = state.copy(
          draft: v.copyWith(testedModels: {...v.testedModels, v.selectedModel}),
          reply: reply,
          lastTest: TranslationTestObservation(
            v.id,
            v.version,
            v.selectedModel,
            null,
          ),
          dirty: true,
        );
      }
    }

    try {
      await work().timeout(ref.read(translationTimeoutProvider));
    } catch (error) {
      if (_current(signal)) {
        final failure = error is TranslationException
            ? error.failure
            : error is TimeoutException
            ? TranslationFailure.timeout
            : TranslationFailure.network;
        state = state.copy(
          failure: failure,
          draft: discover
              ? null
              : state.draft!.copyWith(
                  testedModels: state.draft!.testedModels.where(
                    (id) => id != v.selectedModel,
                  ),
                ),
          lastTest: discover
              ? null
              : TranslationTestObservation(
                  v.id,
                  v.version,
                  v.selectedModel,
                  failure,
                ),
        );
      }
    } finally {
      if (_current(signal)) {
        signal.cancel();
        _operation = null;
        state = state.copy(testing: false, discovering: false);
      }
    }
  }

  Future<void> discover() => _run(discover: true);
  Future<void> test() => _run(discover: false);
  Future<bool> save({bool activate = false}) async {
    final v = state.draft;
    if (state.busy || state.mustReload || v == null) return false;
    if (!(ref.read(translationPreviewProvider)?.accepts(v) ?? v.valid) ||
        !v.modelValid ||
        (activate && !v.tested) ||
        (v.requiresKey && v.credentialRef == null)) {
      state = state.copy(failure: TranslationFailure.invalid);
      return false;
    }
    final repository = ref.read(translationRepositoryProvider);
    if (repository == null) {
      state = state.copy(failure: TranslationFailure.storage);
      return false;
    }
    state = state.copy(saving: true, clearFailure: true);
    try {
      final next = TranslationDirectory(
        vendors: [
          for (final old in state.directory.vendors) old.id == v.id ? v : old,
          if (state.directory.vendor(v.id) == null) v,
        ],
        active: activate ? v : state.directory.active,
      );
      _pendingWrite = true;
      final write = repository.save(
        next,
        expectedRevision: state.directory.revision,
        credentials: {
          if (_key != null && v.credentialRef != null) v.credentialRef!: _key!,
        },
      );
      final directory = await write
          .whenComplete(() => _pendingWrite = false)
          .timeout(ref.read(translationTimeoutProvider));
      if (!ref.mounted) return false;
      _key = null;
      _sessions.remove(v.id);
      state = state.copy(
        directory: directory,
        draft: v,
        dirty: false,
        saving: false,
      );
      return true;
    } catch (error) {
      if (ref.mounted) {
        final failure = error is TranslationException
            ? error.failure
            : error is TimeoutException
            ? TranslationFailure.unknown
            : TranslationFailure.storage;
        state = state.copy(
          saving: false,
          failure: failure,
          mustReload:
              failure == TranslationFailure.unknown ||
              failure == TranslationFailure.conflict,
        );
      }
      return false;
    }
  }

  void discardSession() {
    if (!ref.mounted) {
      _key = null;
      _sessions.clear();
      return;
    }
    if (state.saving) return;
    cancel();
    _key = null;
    _sessions.clear();
    state = state.copy(
      clearDraft: true,
      dirty: false,
      clearReply: true,
      clearFailure: true,
    );
  }

  void releaseSession() {
    _key = null;
    _sessions.clear();
    if (ref.mounted && !state.saving) discardSession();
  }

  void closeSnapshot() {
    cancel();
    _key = null;
    state = state.copy(clearDraft: true, dirty: false, clearReply: true);
  }
}
