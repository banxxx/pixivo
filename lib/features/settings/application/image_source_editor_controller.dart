import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/demo_interactions.dart';
import '../../../core/images/image_source.dart';
import '../../../core/images/image_request_config.dart';
import '../domain/image_source_editor.dart';
import '../domain/image_source_probe.dart';
import '../domain/image_source_repository.dart';
import 'image_probe_controller.dart';
import 'image_source_controller.dart';

final customImageFixturesProvider = Provider<CustomImageFixtures>(
  (_) => CustomImageFixtures(revision: 'unconfigured'),
);
final customImageTestTransportProvider = Provider<CustomImageTestTransport?>(
  (_) => null,
);
final customImageIdProvider = Provider<String Function()>(
  (_) =>
      () => 'custom-${DateTime.now().microsecondsSinceEpoch}',
);
// Public drafts survive navigation within this provider scope, never on disk.
final imageSourceEditorProvider =
    NotifierProvider.family<
      ImageSourceEditorController,
      ImageSourceEditorState,
      String?
    >(ImageSourceEditorController.new);

final class ImageSourceEditorState {
  const ImageSourceEditorState({
    required this.draft,
    required this.expectedRevision,
    this.original,
    this.status = CustomImageTestStatus.idle,
    this.receipt,
    this.saving = false,
    this.failure,
    this.requestReady = true,
    this.requestValid = true,
    this.requestChanged = false,
    this.requestVersion = 0,
    this.httpStatus,
  });
  final ImageSourceDraft draft;
  final ImageSource? original;
  final int expectedRevision;
  final CustomImageTestStatus status;
  final CustomImageTestReceipt? receipt;
  final bool saving;
  final ImageSourceWriteFailure? failure;
  final bool requestReady, requestValid, requestChanged;
  final int requestVersion;
  final int? httpStatus;
  bool get running => status == CustomImageTestStatus.running;
  bool get changed =>
      original == null ||
      requestChanged ||
      draft.publicIdentity !=
          ImageSourceDraft.fromSource(original!).publicIdentity;
  bool get savedConnection =>
      original?.selectable == true &&
      requestReady &&
      requestValid &&
      !requestChanged &&
      original!.mapping.canonical == draft.mapping?.canonical;
  Set<String> get hosts =>
      original?.imageHosts ?? const {'i.pximg.net', 's.pximg.net'};
  ImageSourceEditorState copyWith({
    ImageSourceDraft? draft,
    CustomImageTestStatus? status,
    CustomImageTestReceipt? receipt,
    bool clearReceipt = false,
    bool? saving,
    ImageSourceWriteFailure? failure,
    bool? requestReady,
    bool? requestValid,
    bool? requestChanged,
    int? requestVersion,
    int? httpStatus,
  }) => ImageSourceEditorState(
    draft: draft ?? this.draft,
    original: original,
    expectedRevision: expectedRevision,
    status: status ?? this.status,
    receipt: clearReceipt ? null : receipt ?? this.receipt,
    saving: saving ?? this.saving,
    failure: this.failure == ImageSourceWriteFailure.uncertain
        ? failure ?? this.failure
        : failure,
    requestReady: requestReady ?? this.requestReady,
    requestValid: requestValid ?? this.requestValid,
    requestChanged: requestChanged ?? this.requestChanged,
    requestVersion: requestVersion ?? this.requestVersion,
    httpStatus: status == null ? this.httpStatus : httpStatus,
  );
}

class ImageSourceEditorController extends Notifier<ImageSourceEditorState> {
  ImageSourceEditorController(this.id);
  final String? id;
  bool _foreground = false;
  ImageProbeCancellation? _test;
  Timer? _expiry;
  ImageRequestDraft _requestDraft = ImageRequestDraft();
  ImageRequestConfig? _originalRequest;
  int _requestEpoch = 0;
  Object _session = Object();
  Object get session => _session;

  bool _currentOperation(
    Object session,
    ImageSourceSelectionRepository? repository,
    ImageSourceController routing,
  ) =>
      ref.mounted &&
      identical(repository, ref.read(imageSourceSelectionRepositoryProvider)) &&
      identical(routing, ref.read(imageSourceControllerProvider.notifier)) &&
      identical(session, _session);
  // Deliberately outside provider state, restored only while this route is open.
  ImageRequestDraft get requestDraft => _requestDraft;
  Map<String, ImageRequestIssue> get requestIssues =>
      _requestDraft.issues(state.draft.mapping);
  Future<void> initializeRequest() async {
    if (state.requestReady || state.original?.requestId == null) return;
    final epoch = ++_requestEpoch;
    try {
      final request = await ref
          .read(imageSourceControllerProvider.notifier)
          .readRequest(state.original!);
      if (!ref.mounted || epoch != _requestEpoch) return;
      if (request == null) throw const FormatException();
      _originalRequest = request;
      _requestDraft = request.draft;
      state = state.copyWith(
        requestReady: true,
        requestValid: requestIssues.isEmpty,
        requestVersion: state.requestVersion + 1,
      );
    } catch (_) {
      if (ref.mounted && epoch == _requestEpoch) {
        state = state.copyWith(failure: ImageSourceWriteFailure.storage);
      }
    }
  }

  void updateRequest(ImageRequestDraft next) {
    if (!ref.mounted || state.saving || state.running || !state.requestReady) {
      return;
    }
    invalidateTest();
    _requestDraft =
        next.boundOrigin == null && state.draft.mapping?.origin != null
        ? next.copyWith(boundOrigin: state.draft.mapping!.origin!.origin)
        : next;
    final valid = requestIssues.isEmpty;
    final compiled = valid && state.draft.mapping != null
        ? _requestDraft.compile(state.draft.mapping!)
        : null;
    final changed = _originalRequest == null
        ? _requestDraft.protected
        : compiled == null || !_originalRequest!.sameAs(compiled);
    state = state.copyWith(
      requestValid: valid,
      requestChanged: changed,
      requestVersion: state.requestVersion + 1,
    );
  }

  void rebindRequest() {
    final origin = state.draft.mapping?.origin?.origin;
    if (origin != null) {
      updateRequest(_requestDraft.copyWith(boundOrigin: origin));
    }
  }

  void releaseSensitive() {
    _requestEpoch++;
    final hadDraft = _requestDraft.hasDraft;
    _requestDraft = ImageRequestDraft();
    _originalRequest = null;
    if (!ref.mounted) return;
    setForeground(false);
    if (hadDraft || state.original?.requestId != null) {
      invalidateTest();
      state = state.copyWith(
        requestReady: state.original?.requestId == null,
        requestValid: state.original?.requestId == null,
        requestChanged: false,
        requestVersion: state.requestVersion + 1,
      );
    }
  }

  @override
  ImageSourceEditorState build() {
    ref.watch(imageSourceSelectionRepositoryProvider);
    ref.watch(imageSourceScopeProvider);
    ref.watch(imageSourceControllerProvider.select((value) => value.ready));
    _session = Object();
    _requestEpoch++;
    _requestDraft = ImageRequestDraft();
    _originalRequest = null;
    _test?.cancel();
    _test = null;
    _expiry?.cancel();
    final current = ref.read(imageSourceControllerProvider);
    final original = id == null
        ? null
        : ref.read(imageSourceRegistryProvider).source(id!);
    ref.onDispose(() {
      _session = Object();
      _requestEpoch++;
      _requestDraft = ImageRequestDraft();
      _originalRequest = null;
      _test?.cancel();
      _expiry?.cancel();
    });
    ref.listen(imageProbeNetworkProvider, (previous, next) {
      if (previous?.asData?.value != next.asData?.value) invalidateTest();
    });
    ref.listen(customImageFixturesProvider, (_, _) => invalidateTest());
    return ImageSourceEditorState(
      draft: _initialDraft(
        original,
        current,
        ref.watch(demoInteractionsProvider),
      ),
      original: original,
      expectedRevision: current.configuration?.revision ?? -1,
      requestReady: original?.requestId == null,
      requestValid: original?.requestId == null,
    );
  }

  ImageSourceDraft _initialDraft(
    ImageSource? source,
    ImageSourceState current,
    bool demo,
  ) {
    final initial = source == null
        ? const ImageSourceDraft()
        : ImageSourceDraft.fromSource(source);
    if (!demo) return initial;
    final sample =
        'https://custom${current.configuration?.revision ?? 0}.example.invalid';
    return initial.copyWith(
      baseAddress: initial.baseAddress.isEmpty ? sample : initial.baseAddress,
      template: initial.template.isEmpty ? '$sample/{path}' : initial.template,
    );
  }

  ProbeNetwork get _network =>
      ref.read(imageProbeNetworkProvider).asData?.value ?? const ProbeNetwork();
  bool get configured =>
      ref.read(customImageTestTransportProvider) != null &&
      ref.read(customImageFixturesProvider).covers(state.hosts);
  bool get offline => _network.offline;
  bool get canTest =>
      _foreground &&
      !state.running &&
      !state.saving &&
      state.draft.mapping != null &&
      state.requestReady &&
      state.requestValid &&
      !_network.offline &&
      configured;
  bool get verified =>
      state.savedConnection ||
      (state.receipt?.valid(
            draft: state.draft,
            fixtures: ref.read(customImageFixturesProvider),
            currentNetwork: _network,
            now: ref.read(imageProbeClockProvider)(),
          ) ??
          false);
  bool get canSave =>
      !state.running &&
      !state.saving &&
      state.changed &&
      state.failure != ImageSourceWriteFailure.uncertain &&
      !ref.read(imageSourceControllerProvider).uncertain &&
      state.requestReady &&
      state.requestValid &&
      state.draft.mapping != null &&
      verified &&
      state.expectedRevision >= 0 &&
      ref.read(imageSourceControllerProvider).ready &&
      !ref.read(imageSourceControllerProvider).busy;
  void setForeground(bool value) {
    if (!ref.mounted || value == _foreground) return;
    _foreground = value;
    if (!value) cancel();
    if (state.receipt != null && !verified) invalidateTest();
    state = state.copyWith(failure: state.failure);
  }

  void update(ImageSourceDraft draft) {
    if (state.saving) return;
    final different =
        draft.mapping?.canonical != state.draft.mapping?.canonical;
    if (different) invalidateTest();
    state = state.copyWith(draft: draft);
    state = state.copyWith(requestValid: requestIssues.isEmpty);
  }

  void cancel() {
    _test?.cancel();
    _test = null;
    if (ref.mounted && state.running) {
      state = state.copyWith(
        status: CustomImageTestStatus.cancelled,
        clearReceipt: true,
      );
    }
  }

  void invalidateTest() {
    cancel();
    _expiry?.cancel();
    if (ref.mounted) {
      state = state.copyWith(
        status: state.receipt != null
            ? CustomImageTestStatus.stale
            : CustomImageTestStatus.idle,
        clearReceipt: true,
      );
    }
  }

  Future<void> test() async {
    if (!canTest) return;
    _expiry?.cancel();
    final cancellation = _test = ImageProbeCancellation();
    final draft = state.draft,
        network = _network,
        fixtures = ref.read(customImageFixturesProvider);
    final source = ImageSource(
      id: 'draft',
      label: draft.label,
      kind: ImageSourceKind.custom,
      mapping: draft.mapping!,
      revision: 'draft',
      verifiedRevision: 'draft',
      imageHosts: state.hosts,
      requestId: _requestDraft.protected ? 'draft-request' : null,
    );
    state = state.copyWith(
      status: CustomImageTestStatus.running,
      clearReceipt: true,
    );
    CustomImageTestResult result;
    try {
      result =
          await Future.any([
            ref
                .read(customImageTestTransportProvider)!
                .test(
                  source,
                  fixtures,
                  cancellation,
                  request: _requestDraft.compile(draft.mapping!),
                ),
            cancellation.whenCancelled.then(
              (_) =>
                  const CustomImageTestResult(CustomImageTestStatus.cancelled),
            ),
          ]).timeout(
            CustomImageTestTransport.timeout,
            onTimeout: () {
              cancellation.cancel();
              return const CustomImageTestResult(CustomImageTestStatus.timeout);
            },
          );
    } catch (_) {
      result = const CustomImageTestResult(CustomImageTestStatus.unavailable);
    }
    if (!ref.mounted || !identical(_test, cancellation) || !_foreground) return;
    _test = null;
    // Timeout cancels the transport but still displays its distinct result.
    if (cancellation.isCancelled &&
        result.status != CustomImageTestStatus.timeout) {
      return;
    }
    if (draft.mapping!.canonical != state.draft.mapping?.canonical ||
        network != _network ||
        fixtures.revision != ref.read(customImageFixturesProvider).revision) {
      return;
    }
    final passed = result.status == CustomImageTestStatus.passed;
    state = state.copyWith(
      status: result.status,
      httpStatus: result.httpStatus,
      receipt: passed
          ? CustomImageTestReceipt(
              mapping: draft.mapping!.canonical,
              hosts: state.hosts,
              fixtureRevision: fixtures.revision,
              network: network,
              completedAt: ref.read(imageProbeClockProvider)(),
            )
          : null,
    );
    if (passed) _expiry = Timer(const Duration(minutes: 10), invalidateTest);
  }

  Future<bool> save() async {
    if (!canSave) {
      if (state.receipt != null && !verified) invalidateTest();
      return false;
    }
    final draft = state.draft, original = state.original;
    final session = _session;
    final repository = ref.read(imageSourceSelectionRepositoryProvider);
    final routing = ref.read(imageSourceControllerProvider.notifier);
    final sourceId = original?.id ?? ref.read(customImageIdProvider)();
    final revision = state.savedConnection
        ? original!.revision
        : 'tested-${ref.read(imageProbeClockProvider)().microsecondsSinceEpoch}';
    final source = ImageSource(
      id: sourceId,
      label: draft.label,
      kind: ImageSourceKind.custom,
      mapping: draft.mapping!,
      revision: revision,
      verifiedRevision: revision,
      imageHosts: state.hosts,
      allowBackup: draft.allowBackup,
      requestId: _requestDraft.protected
          ? (!state.requestChanged && original?.requestId != null
                ? original!.requestId
                : '$sourceId-request-$revision-${state.requestVersion}')
          : null,
    );
    state = state.copyWith(saving: true);
    try {
      await routing.saveCustom(
        source,
        isNew: original == null,
        expectedRevision: state.expectedRevision,
        request: _requestDraft.protected
            ? _requestDraft.compile(draft.mapping!)
            : null,
      );
      if (!_currentOperation(session, repository, routing)) return false;
      final committed = ref.read(imageSourceControllerProvider);
      _originalRequest = _requestDraft.protected
          ? _requestDraft.compile(draft.mapping!)
          : null;
      state = ImageSourceEditorState(
        draft: ImageSourceDraft.fromSource(source),
        original: source,
        expectedRevision: committed.configuration!.revision,
        requestVersion: state.requestVersion,
      );
      return true;
    } on ImageSourceWriteException catch (error) {
      if (_currentOperation(session, repository, routing)) {
        state = state.copyWith(saving: false, failure: error.kind);
      }
      return false;
    }
  }

  ImageSourceRemoval? removal() {
    try {
      return id == null
          ? null
          : ref.read(imageSourceControllerProvider.notifier).removal(id!);
    } on ImageSourceWriteException catch (error) {
      state = state.copyWith(failure: error.kind);
      return null;
    }
  }

  Future<bool> reload() async {
    if (state.saving) return false;
    final session = _session;
    final repository = ref.read(imageSourceSelectionRepositoryProvider);
    final routing = ref.read(imageSourceControllerProvider.notifier);
    cancel();
    _expiry?.cancel();
    state = state.copyWith(saving: true);
    final ok = await routing.refreshConfiguration();
    if (!_currentOperation(session, repository, routing)) return false;
    final current = ref.read(imageSourceControllerProvider);
    final source = id == null ? null : current.registry.source(id!);
    if (!ok || id != null && source == null) {
      state = state.copyWith(
        saving: false,
        failure: ImageSourceWriteFailure.unavailable,
      );
      return false;
    }
    _session = Object();
    _requestEpoch++;
    _requestDraft = ImageRequestDraft();
    _originalRequest = null;
    state = ImageSourceEditorState(
      draft: _initialDraft(source, current, ref.read(demoInteractionsProvider)),
      expectedRevision: current.configuration!.revision,
      original: source,
      requestReady: source?.requestId == null,
      requestValid: source?.requestId == null,
    );
    await initializeRequest();
    return true;
  }

  Future<bool> remove(ImageSourceRemoval plan) async {
    if (state.saving || state.running) return false;
    final session = _session;
    final repository = ref.read(imageSourceSelectionRepositoryProvider);
    final routing = ref.read(imageSourceControllerProvider.notifier);
    state = state.copyWith(saving: true);
    try {
      await routing.removeCustom(plan);
      if (!_currentOperation(session, repository, routing)) return false;
      state = state.copyWith(saving: false);
      return true;
    } on ImageSourceWriteException catch (error) {
      if (_currentOperation(session, repository, routing)) {
        state = state.copyWith(saving: false, failure: error.kind);
      }
      return false;
    }
  }
}
