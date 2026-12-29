import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/widgets/app_glyph.dart';
import '../../../shared/widgets/app_modal.dart';
import '../../../shared/widgets/app_segmented_control.dart';
import '../../../shared/widgets/app_switch.dart';
import '../application/download_action_scope.dart';
import '../application/download_controller.dart';
import '../domain/download_models.dart';
import 'download_style.dart';
import 'download_labels.dart';
import 'download_management_components.dart';
import 'download_scope_guard.dart';

final _openDownloadSettings = Expando<Object>('download-settings-modal');

Future<void> showDownloadSettings(BuildContext context) async {
  final lifecycle = WidgetsBinding.instance.lifecycleState;
  if (!context.mounted ||
      ModalRoute.of(context)?.isCurrent != true ||
      (lifecycle != null && lifecycle != AppLifecycleState.resumed)) {
    return;
  }
  final navigator = Navigator.of(context, rootNavigator: true);
  if (_openDownloadSettings[navigator] != null) return;
  final token = Object();
  _openDownloadSettings[navigator] = token;
  final container = ProviderScope.containerOf(context, listen: false);
  final scope = container.read(downloadActionScopeProvider);
  final controller = container.read(downloadControllerProvider.notifier);
  final generation = controller.generation;
  try {
    await showAppBottomSheet<void>(
      context: context,
      barrierColor: DownloadStyle.scrim(context),
      backgroundColor: Colors.transparent,
      showDragHandle: false,
      builder: (_) => DownloadScopeGuard(
        scope: scope,
        expireOnCover: true,
        isValid: () =>
            context.mounted &&
            identical(
              controller,
              container.read(downloadControllerProvider.notifier),
            ) &&
            generation == controller.generation,
        child: const DownloadSettingsContent(),
      ),
    );
  } finally {
    if (identical(_openDownloadSettings[navigator], token)) {
      _openDownloadSettings[navigator] = null;
    }
  }
}

class DownloadSettingsPage extends StatelessWidget {
  const DownloadSettingsPage({super.key});
  @override
  Widget build(BuildContext context) =>
      const DownloadSettingsContent(showTitle: false);
}

class DownloadSettingsContent extends ConsumerStatefulWidget {
  const DownloadSettingsContent({this.showTitle = true, super.key});
  final bool showTitle;
  @override
  ConsumerState<DownloadSettingsContent> createState() => _SettingsState();
}

class _SettingsState extends ConsumerState<DownloadSettingsContent>
    with WidgetsBindingObserver {
  _DownloadSettingsRetry? _retry;
  _DownloadSettingsBinding? _view, _operation;
  final _feedbackKey = GlobalKey();
  Object _session = Object();
  bool _saving = false, _resumed = true, _closing = false;

  bool get _active =>
      mounted &&
      _resumed &&
      !_closing &&
      ModalRoute.of(context)?.isCurrent == true;

  @override
  void initState() {
    super.initState();
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    _resumed = lifecycle == null || lifecycle == AppLifecycleState.resumed;
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void _invalidate() {
    _session = Object();
    _operation = null;
    _retry = null;
    _saving = false;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _resumed = state == AppLifecycleState.resumed;
    setState(() {
      if (!_resumed) _invalidate();
    });
  }

  bool _valid(Object session, _DownloadSettingsBinding binding) =>
      _active && identical(session, _session) && binding.matches(ref);

  bool get _enabled {
    if (!_active) return false;
    final state = ref.read(downloadControllerProvider);
    return !_saving &&
        state.isReady &&
        !state.isBusy &&
        !state.isLoading &&
        ref.read(downloadManagerProvider) != null;
  }

  void _close(Object session, _DownloadSettingsBinding binding) {
    if (!_valid(session, binding)) return;
    _closing = true;
    _invalidate();
    if (widget.showTitle) {
      Navigator.pop(context);
    } else if (context.canPop()) {
      context.pop();
    } else {
      context.go('/settings');
    }
  }

  Future<void> _save(
    DownloadPreferences Function(DownloadPreferences) change,
    Object session,
    _DownloadSettingsBinding binding, {
    _DownloadSettingsRetry? retry,
  }) async {
    if (!_enabled ||
        !_valid(session, binding) ||
        (retry != null && !identical(retry, _retry))) {
      return;
    }
    final state = ref.read(downloadControllerProvider);
    setState(() {
      _session = Object();
      _operation = binding;
      _saving = true;
      _retry = null;
    });
    try {
      final saved = await binding.controller.setPreferences(
        change(state.preferences),
      );
      if (!_active ||
          !identical(binding, _operation) ||
          !binding.matches(ref)) {
        return;
      }
      if (!saved) {
        setState(
          () => _retry = _DownloadSettingsRetry(
            change,
            ref.read(downloadControllerProvider).error ??
                const DownloadFailure(DownloadFailureKind.storage),
          ),
        );
        final failure = _retry;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!_active ||
              !identical(failure, _retry) ||
              !binding.matches(ref)) {
            return;
          }
          final target = _feedbackKey.currentContext;
          if (target != null) {
            Scrollable.ensureVisible(
              target,
              alignment: .1,
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOut,
            );
          }
        });
      }
    } finally {
      if (mounted && identical(binding, _operation)) {
        setState(() {
          _operation = null;
          _saving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final current = ModalRoute.isCurrentOf(context) ?? false;
    ref.watch(downloadActionScopeProvider);
    final state = ref.watch(downloadControllerProvider);
    if (!current || (_view != null && !_view!.matches(ref))) _invalidate();
    final binding = _DownloadSettingsBinding(ref);
    _view = binding;
    final session = _session, retry = _retry;
    final error = retry?.error ?? (!state.isReady ? state.error : null);
    final p = state.preferences;
    final s = context.l10n;
    final enabled = _enabled;
    final large =
        MediaQuery.sizeOf(context).width < 360 ||
        MediaQuery.textScalerOf(context).scale(12) > 15;
    final children = <Widget>[
      if (state.isLoading || _saving) const LinearProgressIndicator(),
      if (error != null)
        Column(
          key: _feedbackKey,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              key: const ValueKey('downloads-settings-error'),
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(
                downloadFailureLabel(error),
                style: downloadText(
                  context,
                  11,
                  color: Theme.of(context).colorScheme.error,
                ),
              ),
            ),
            if (retry != null)
              Align(
                alignment: Alignment.centerRight,
                child: DownloadTextAction(
                  key: const ValueKey('downloads-settings-retry'),
                  label: s.retry,
                  onPressed: enabled
                      ? () =>
                            _save(retry.change, session, binding, retry: retry)
                      : null,
                ),
              ),
          ],
        ),
      DownloadInsetPanel(
        key: const ValueKey('downloads-settings-panel'),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
          child: Column(
            children: [
              _row(
                context,
                AppGlyph.wifi,
                s.downloadSettingsPageTitle2,
                s.downloadSettingsPageSubtitle,
                AppSwitch(
                  key: const ValueKey('downloads-wifi-only'),
                  semanticLabel: s.downloadSettingsPageTitle2,
                  value: p.wifiOnly,
                  onChanged: enabled
                      ? (v) => _save(
                          (current) => current.copyWith(wifiOnly: v),
                          session,
                          binding,
                        )
                      : null,
                ),
              ),
              const Divider(height: 1),
              _row(
                context,
                AppGlyph.layersOutline,
                s.downloadSettingsPageChildren,
                s.downloadManageQueueHint,
                SizedBox(
                  width: large ? double.infinity : 204,
                  child: AppSegmentedControl<int>(
                    key: const ValueKey('downloads-concurrent'),
                    compact: true,
                    filledSelection: true,
                    compactMinimumOptionWidth: 48,
                    compactTrackHeight: 28,
                    options: const {1: '1', 2: '2', 3: '3', 4: '4'},
                    value: p.maxConcurrent,
                    onChanged: enabled
                        ? (v) => _save(
                            (current) => current.copyWith(maxConcurrent: v),
                            session,
                            binding,
                          )
                        : null,
                  ),
                ),
                stacked: large,
              ),
              const Divider(height: 1),
              _row(
                context,
                AppGlyph.imageOutline,
                s.downloadSettingsPageChildren2,
                s.downloadManageQualityHint,
                SizedBox(
                  width: large ? double.infinity : 160,
                  child: AppSegmentedControl<DownloadQuality>(
                    key: const ValueKey('downloads-quality'),
                    compact: true,
                    filledSelection: true,
                    compactTrackHeight: 28,
                    compactMinimumOptionWidth: 48,
                    options: {
                      for (final quality in DownloadQuality.values)
                        quality: downloadQualityLabel(quality),
                    },
                    value: p.quality,
                    onChanged: enabled
                        ? (v) => _save(
                            (current) => current.copyWith(quality: v),
                            session,
                            binding,
                          )
                        : null,
                  ),
                ),
                stacked: large,
              ),
            ],
          ),
        ),
      ),
      const SizedBox(height: 12),
      Text(
        s.downloadManageLocalOnly,
        style: downloadText(context, 9, secondary: true),
      ),
      if (!widget.showTitle)
        Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Text(
            s.downloadSettingsPageSubtitle2,
            style: downloadText(context, 11),
          ),
        ),
    ];
    final Widget content;
    if (widget.showTitle) {
      content = DownloadSheetFrame(
        key: const ValueKey('downloads-settings-sheet'),
        title: s.downloadSettingsPageTitle,
        onClose: () => _close(session, binding),
        children: children,
      );
    } else {
      content = Scaffold(
        appBar: AppBar(
          title: Text(s.downloadSettingsPageTitle),
          leading: BackButton(onPressed: () => _close(session, binding)),
        ),
        body: SafeArea(
          top: false,
          child: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: children,
              ),
            ),
          ),
        ),
      );
    }
    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) {
          _closing = true;
          _invalidate();
        }
      },
      child: content,
    );
  }

  Widget _row(
    BuildContext context,
    AppGlyph icon,
    String title,
    String subtitle,
    Widget control, {
    bool stacked = false,
  }) {
    final body = Row(
      children: [
        AppGlyphIcon(
          icon,
          size: 18,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: downloadText(context, 11, weight: FontWeight.w500),
              ),
              const SizedBox(height: 2),
              Text(subtitle, style: downloadText(context, 9, secondary: true)),
            ],
          ),
        ),
        if (!stacked) ...[const SizedBox(width: 10), control],
      ],
    );
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 68),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            body,
            if (stacked) ...[const SizedBox(height: 6), control],
          ],
        ),
      ),
    );
  }
}

class _DownloadSettingsBinding {
  _DownloadSettingsBinding(WidgetRef ref)
    : scope = ref.read(downloadActionScopeProvider),
      controller = ref.read(downloadControllerProvider.notifier),
      generation = ref.read(downloadControllerProvider.notifier).generation;
  final Object scope;
  final DownloadController controller;
  final int generation;
  bool matches(WidgetRef ref) =>
      scope == ref.read(downloadActionScopeProvider) &&
      identical(controller, ref.read(downloadControllerProvider.notifier)) &&
      generation == controller.generation;
}

class _DownloadSettingsRetry {
  const _DownloadSettingsRetry(this.change, this.error);
  final DownloadPreferences Function(DownloadPreferences) change;
  final DownloadFailure error;
}
