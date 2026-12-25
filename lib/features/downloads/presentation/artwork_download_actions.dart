import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/theme/app_press.dart';
import '../../../core/config/demo_interactions.dart';
import '../application/demo_queue.dart';
import 'demo_queue_page.dart';
import '../../../shared/widgets/app_image_action.dart';
import '../../../shared/widgets/app_glyph.dart';
import '../../../shared/widgets/app_action_feedback.dart';

import '../../artworks/domain/artwork_detail.dart';
import '../../artworks/domain/artwork_page.dart';
import '../../artworks/application/artwork_account_scope.dart';
import '../../artworks/application/artwork_providers.dart';
import '../../auth/application/auth_providers.dart';
import '../../artworks/presentation/widgets/artwork_share_sheet.dart';
import '../application/download_controller.dart';
import '../application/download_action_scope.dart';
import '../domain/download_models.dart';
import 'download_labels.dart';
import 'download_options_sheet.dart';

class ArtworkSaveButton extends ConsumerStatefulWidget {
  const ArtworkSaveButton({
    required this.detail,
    this.currentPage = 0,
    this.overlay = false,
    this.viewerStyle = false,
    this.detailStyle = false,
    super.key,
  });

  final ArtworkDetail detail;
  final int currentPage;
  final bool overlay;
  final bool viewerStyle;
  final bool detailStyle;

  @override
  ConsumerState<ArtworkSaveButton> createState() => _ArtworkSaveButtonState();
}

class _ArtworkSaveButtonState extends ConsumerState<ArtworkSaveButton>
    with WidgetsBindingObserver {
  bool _submitting = false;
  bool _choosing = false;
  bool _resumed = true;
  int _operation = 0;
  DownloadController? _viewController;
  int? _viewGeneration;
  Object? _viewScope;
  VoidCallback? _dismissFeedback;
  final _validity = ValueNotifier<int>(0);

  bool get _active =>
      mounted && _resumed && ModalRoute.of(context)?.isCurrent == true;

  @override
  void initState() {
    super.initState();
    _resumed =
        WidgetsBinding.instance.lifecycleState == null ||
        WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;
    WidgetsBinding.instance.addObserver(this);
  }

  void _clearFeedback() {
    final dismiss = _dismissFeedback;
    _dismissFeedback = null;
    if (dismiss != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => dismiss());
    }
  }

  void _invalidate() {
    _operation++;
    _submitting = false;
    _choosing = false;
    _clearFeedback();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _validity.value++;
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _clearFeedback();
    _validity.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant ArtworkSaveButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.detail, widget.detail) ||
        oldWidget.currentPage != widget.currentPage) {
      _invalidate();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    setState(() {
      _resumed = state == AppLifecycleState.resumed;
      if (!_resumed) _invalidate();
    });
  }

  bool _current(
    Object scope,
    DownloadController controller,
    int generation,
    int operation, {
    bool requirePage = true,
  }) =>
      mounted &&
      _resumed &&
      operation == _operation &&
      scope == ref.read(downloadActionScopeProvider) &&
      identical(controller, ref.read(downloadControllerProvider.notifier)) &&
      generation == controller.generation &&
      (!requirePage || _active);

  void _feedback(SnackBar feedback) {
    final messenger = ScaffoldMessenger.of(context);
    messenger
      ..clearSnackBars()
      ..removeCurrentSnackBar();
    final handle = messenger.showSnackBar(feedback);
    var closed = false;
    unawaited(handle.closed.then((_) => closed = true));
    _dismissFeedback = () {
      if (!closed && messenger.mounted) handle.close();
    };
  }

  Future<void> _save({bool options = false}) async {
    if (!_active || _submitting || _choosing) return;
    final scope = ref.read(downloadActionScopeProvider);
    final manager = ref.read(downloadManagerProvider);
    final operation = ++_operation;
    _clearFeedback();
    final detail = widget.detail;
    final currentPage = widget.currentPage;
    setState(() {
      _choosing = options;
      _submitting = !options;
    });
    final controller = ref.read(downloadControllerProvider.notifier);
    final generation = controller.generation;
    try {
      DownloadOptions? selection;
      if (options) {
        selection = await showDownloadOptions(
          context,
          detail: detail,
          currentPage: currentPage,
          isValid: () => _current(
            scope,
            controller,
            generation,
            operation,
            requirePage: false,
          ),
          validityChanges: _validity,
          initialQuality: ref
              .read(downloadControllerProvider)
              .preferences
              .quality,
        );
        if (!mounted ||
            selection == null ||
            !_current(scope, controller, generation, operation)) {
          return;
        }
      }
      setState(() {
        _choosing = false;
        _submitting = true;
      });
      if (ref.read(demoInteractionsProvider)) {
        final ok = ref
            .read(demoQueueProvider.notifier)
            .enqueue(
              detail,
              selection?.fromPage ?? currentPage,
              selection?.toPage ?? currentPage,
              selection?.quality ?? DownloadQuality.original,
              selection?.format ?? DownloadFormat.original,
            );
        _feedback(
          SnackBar(
            content: Text(
              ok ? context.l10n.sampleQueued : context.l10n.downloadFailed,
            ),
            action: ok
                ? SnackBarAction(
                    label: context.l10n.sampleQueue,
                    onPressed: () {
                      if (_current(scope, controller, generation, operation)) {
                        final job = ref
                            .read(demoQueueProvider)
                            .jobs
                            .where((job) => job.id == detail.artwork.id)
                            .firstOrNull;
                        if (job != null) {
                          openSampleQueue(context, initial: job.tab);
                        }
                      }
                    },
                  )
                : null,
          ),
        );
        return;
      }
      final previousJobs = manager?.state.jobs ?? const <DownloadJob>[];
      final id = selection == null
          ? await controller.saveOriginal(detail, currentPage: currentPage)
          : await controller.enqueue(
              detail,
              quality: selection.quality,
              format: selection.format,
              fromPage: selection.fromPage,
              toPage: selection.toPage,
            );
      if (!mounted || !_current(scope, controller, generation, operation)) {
        return;
      }
      // The manager publishes on an asynchronous stream. Read the captured
      // manager after awaiting the action so its failure cannot lag one event.
      final DownloadState outcome = manager != null
          ? manager.state
          : ref.read(downloadControllerProvider);
      final error = outcome.error;
      final succeeded = error == null && id != null;
      final currentJob = outcome.jobs.where((job) => job.id == id).firstOrNull;
      final alreadyListed =
          currentJob != null &&
          previousJobs.any(
            (job) =>
                job.id == id && job.pages.length == currentJob.pages.length,
          );
      var navigated = false;
      _feedback(
        appActionFeedback(
          message: succeeded
              ? alreadyListed
                    ? context.l10n.actionFeedbackDownloadExisting
                    : context.l10n.actionFeedbackDownloadQueued
              : error == null
              ? context.l10n.artworkDownloadActionsContent2
              : error.kind == DownloadFailureKind.storage
              ? context.l10n.actionFeedbackLocalSaveFailed
              : downloadFailureLabel(error),
          tone: succeeded
              ? AppActionFeedbackTone.success
              : AppActionFeedbackTone.failure,
          action: id == null
              ? null
              : SnackBarAction(
                  label: context.l10n.artworkDownloadActionsLabel,
                  onPressed: () {
                    if (!navigated &&
                        mounted &&
                        _current(scope, controller, generation, operation) &&
                        manager?.state.jobs.any((job) => job.id == id) ==
                            true) {
                      navigated = true;
                      context.push('/downloads');
                    }
                  },
                ),
        ),
      );
    } finally {
      if (mounted && operation == _operation) {
        setState(() {
          _submitting = false;
          _choosing = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final onTop = ModalRoute.isCurrentOf(context) ?? true;
    if (!onTop && !_choosing) _invalidate();
    final scope = ref.watch(downloadActionScopeProvider);
    final state = ref.watch(downloadControllerProvider);
    final controller = ref.read(downloadControllerProvider.notifier);
    final generation = controller.generation;
    if (_viewController != null &&
        (!identical(controller, _viewController) ||
            generation != _viewGeneration ||
            scope != _viewScope)) {
      _invalidate();
    }
    _viewController = controller;
    _viewGeneration = generation;
    _viewScope = scope;
    final operation = _operation;
    final pages = widget.detail.pages;
    final page =
        pages.where((page) => page.index == widget.currentPage).firstOrNull ??
        (widget.currentPage == 0 && pages.isEmpty
            ? ArtworkPage(index: 0, images: widget.detail.artwork.images)
            : null);
    final demo = ref.watch(demoInteractionsProvider);
    final ready =
        _active &&
        (demo ||
            (state.isReady &&
                !state.isBusy &&
                ref.watch(downloadManagerProvider) != null &&
                !state.isLoading)) &&
        !_submitting &&
        !_choosing;
    bool canStart() =>
        _current(scope, controller, generation, operation) &&
        !_submitting &&
        !_choosing &&
        (demo ||
            (ref.read(downloadControllerProvider).isReady &&
                !ref.read(downloadControllerProvider).isBusy));
    void press() {
      if (!canStart()) return;
      if (page?.images.original == null) {
        _feedback(
          SnackBar(content: Text(context.l10n.artworkDownloadActionsContent3)),
        );
        return;
      }
      unawaited(_save());
    }

    void choose() {
      if (canStart()) unawaited(_save(options: true));
    }

    if (widget.viewerStyle) {
      return AppImageAction(
        key: ValueKey('save-original-${widget.detail.artwork.id}'),
        label: context.l10n.viewerDownload,
        tooltip: context.l10n.artworkDownloadActionsTooltip,
        icon: _submitting
            ? const CircularProgressIndicator(strokeWidth: 2)
            : const AppGlyphIcon(
                AppGlyph.downloadOutline,
                size: 20,
                color: Colors.white,
              ),
        onPressed: ready ? press : null,
        onLongPress: ready ? choose : null,
      );
    }
    if (widget.detailStyle) {
      return Semantics(
        button: true,
        label: context.l10n.artworkDownloadActionsTooltip,
        onLongPress: ready ? choose : null,
        child: Padding(
          padding: const EdgeInsets.only(right: 8),
          child: GestureDetector(
            onLongPress: ready ? choose : null,
            child: TextButton(
              key: ValueKey('save-original-${widget.detail.artwork.id}'),
              onPressed: ready ? press : null,
              style: TextButton.styleFrom(
                minimumSize: const Size(52, 28),
                tapTargetSize: MaterialTapTargetSize.padded,
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                backgroundColor: widget.overlay
                    ? const Color(0x88000000)
                    : Theme.of(context).colorScheme.primaryContainer,
                foregroundColor: widget.overlay
                    ? Colors.white
                    : Theme.of(context).colorScheme.onPrimaryContainer,
                disabledForegroundColor: widget.overlay ? Colors.white60 : null,
              ).withoutPressOverlay(),
              child: ExcludeSemantics(
                child: Text(
                  _submitting
                      ? context.l10n.artistFollowButtonBuild
                      : context.l10n.artworkDownloadActionsTooltip,
                  style: const TextStyle(
                    fontSize: 12,
                    height: 17 / 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }
    return IconButton(
      key: ValueKey('save-original-${widget.detail.artwork.id}'),
      tooltip: context.l10n.artworkDownloadActionsTooltip,
      onLongPress: ready ? choose : null,
      onPressed: ready ? press : null,
      style: widget.overlay
          ? IconButton.styleFrom(
              backgroundColor: const Color(0x88000000),
              foregroundColor: Colors.white,
              disabledForegroundColor: Colors.white54,
            ).withoutPressOverlay()
          : null,
      icon: _submitting
          ? const SizedBox.square(
              dimension: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : const Icon(Icons.download_outlined),
    );
  }
}

class ArtworkShareButton extends ConsumerStatefulWidget {
  const ArtworkShareButton({
    required this.detail,
    this.light = false,
    this.viewerStyle = false,
    super.key,
  });
  final ArtworkDetail detail;
  final bool light;
  final bool viewerStyle;

  @override
  ConsumerState<ArtworkShareButton> createState() => _ArtworkShareButtonState();
}

class _ArtworkShareButtonState extends ConsumerState<ArtworkShareButton>
    with WidgetsBindingObserver {
  bool _sharing = false;
  bool _resumed = true;
  int _operation = 0;
  final _validity = ValueNotifier(0);
  Object? _source;
  bool get _active =>
      mounted && _resumed && ModalRoute.of(context)?.isCurrent == true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  void _invalidate() {
    _operation++;
    _sharing = false;
    _validity.value++;
  }

  @override
  void didUpdateWidget(covariant ArtworkShareButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.detail, widget.detail)) _invalidate();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    setState(() {
      _resumed = state == AppLifecycleState.resumed;
      // The active session owns external-share lifecycle exceptions.
      if (!_resumed && !_sharing) _invalidate();
    });
  }

  @override
  void dispose() {
    _invalidate();
    _validity.dispose();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Future<void> _share() async {
    if (!_active || _sharing) return;
    final operation = ++_operation;
    final detail = widget.detail;
    setState(() => _sharing = true);
    try {
      await showArtworkShareSheet(
        context,
        detail,
        isValid: () =>
            mounted &&
            operation == _operation &&
            identical(detail, widget.detail),
        validityChanges: _validity,
      );
    } finally {
      if (mounted && operation == _operation) {
        setState(() => _sharing = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final source = (
      ref.watch(artworkAccountScopeProvider),
      ref.watch(currentUserIdProvider),
      ref.watch(artworkRepositoryProvider),
    );
    if (_source != null && _source != source) _invalidate();
    _source = source;
    final onTop = ModalRoute.isCurrentOf(context) ?? false;
    if (!onTop && !_sharing) _invalidate();
    final operation = _operation;
    void share() {
      if (operation == _operation &&
          source ==
              (
                ref.read(artworkAccountScopeProvider),
                ref.read(currentUserIdProvider),
                ref.read(artworkRepositoryProvider),
              )) {
        unawaited(_share());
      }
    }

    return widget.viewerStyle
        ? AppImageAction(
            key: ValueKey('share-artwork-${widget.detail.artwork.id}'),
            label: context.l10n.share,
            tooltip: _sharing
                ? context.l10n.artworkDownloadActionsLabel2
                : context.l10n.share,
            icon: const AppGlyphIcon(
              AppGlyph.shareOutline,
              size: 20,
              color: Colors.white,
            ),
            onPressed: !_active || _sharing ? null : share,
          )
        : Tooltip(
            message: _sharing
                ? context.l10n.artworkDownloadActionsLabel2
                : context.l10n.share,
            child: TextButton(
              key: ValueKey('share-artwork-${widget.detail.artwork.id}'),
              onPressed: !_active || _sharing ? null : share,
              style: TextButton.styleFrom(
                minimumSize: const Size(48, 48),
                padding: EdgeInsets.zero,
                foregroundColor: widget.light ? Colors.white : null,
              ).withoutPressOverlay(),
              child: const AppGlyphIcon(AppGlyph.shareOutline, size: 17),
            ),
          );
  }
}
