import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../core/config/demo_interactions.dart';
import '../../../shared/widgets/app_notice.dart';
import '../../../shared/widgets/app_segmented_control.dart';
import '../domain/app_preferences.dart';
import '../application/app_preferences_provider.dart';
import '../application/image_probe_controller.dart';
import '../application/service_probe_providers.dart';
import 'connection_diagnostics_dialog.dart';
import 'demo_transfer_panel.dart';
import 'network_source_panel.dart';
import 'privacy_settings_components.dart';
import 'settings_sections.dart';
import 'settings_scaffold.dart';
import 'settings_row.dart';

class NetworkSettingsPage extends StatelessWidget {
  const NetworkSettingsPage({super.key});
  @override
  Widget build(BuildContext context) =>
      const SettingsTheme(child: _NetworkSettingsBody());
}

class _NetworkSettingsBody extends ConsumerStatefulWidget {
  const _NetworkSettingsBody();
  @override
  ConsumerState<_NetworkSettingsBody> createState() => _NetworkSettingsState();
}

class _NetworkSettingsState extends ConsumerState<_NetworkSettingsBody>
    with WidgetsBindingObserver {
  _NetworkSaveRetry? _retry;
  int _saveGeneration = 0;
  final _noticeKey = GlobalKey();
  double _noticeHeight = 48;
  late ImageProbeController _probe;
  bool _resumed = true, _routeCurrent = true;

  @override
  void initState() {
    super.initState();
    _probe = ref.read(imageProbeControllerProvider.notifier);
    _resumed =
        WidgetsBinding.instance.lifecycleState == null ||
        WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _resumed = state == AppLifecycleState.resumed;
    if (!_resumed) setState(_invalidateSaveFeedback);
    _probe.setForeground(_resumed && _routeCurrent);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    scheduleMicrotask(() => _probe.setForeground(false));
    super.dispose();
  }

  void _invalidateSaveFeedback() {
    _saveGeneration++;
    _retry = null;
  }

  void _measureNotice() {
    if (!mounted || _retry == null) return;
    final box = _noticeKey.currentContext?.findRenderObject();
    if (box is RenderBox && box.hasSize && box.size.height != _noticeHeight) {
      setState(() => _noticeHeight = box.size.height);
    }
  }

  Future<void> _save(
    AppPreferences Function(AppPreferences) patch, {
    _NetworkSaveRetry? retry,
  }) async {
    if (!mounted || !_resumed || ModalRoute.of(context)?.isCurrent != true) {
      return;
    }
    final state = ref.read(appPreferencesProvider);
    if (state.busy || state.restoreFailed) return;
    final repository = ref.read(appPreferencesRepositoryProvider);
    final controller = ref.read(appPreferencesProvider.notifier);
    if (retry != null &&
        (!identical(retry, _retry) ||
            retry.generation != _saveGeneration ||
            !identical(retry.repository, repository) ||
            !identical(retry.controller, controller))) {
      return;
    }
    final generation = ++_saveGeneration;
    setState(() => _retry = null);
    final ok = await controller.update(patch(state.value));
    if (!mounted ||
        !identical(repository, ref.read(appPreferencesRepositoryProvider)) ||
        !identical(controller, ref.read(appPreferencesProvider.notifier)) ||
        generation != _saveGeneration ||
        !_resumed ||
        ModalRoute.of(context)?.isCurrent != true) {
      return;
    }
    if (!ok) {
      setState(() {
        _retry = _NetworkSaveRetry(patch, generation, repository, controller);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.l10n;
    final current = ModalRoute.isCurrentOf(context) ?? true;
    if (_routeCurrent && !current) _invalidateSaveFeedback();
    _routeCurrent = current;
    ref.listen(appPreferencesRepositoryProvider, (previous, next) {
      if (!identical(previous, next)) setState(_invalidateSaveFeedback);
    });
    ref.listen(appPreferencesProvider, (previous, next) {
      // Reloading the same repository also starts a new feedback scope.
      if (next.restoring || previous?.restoring == true) {
        setState(_invalidateSaveFeedback);
      }
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _probe.setForeground(_resumed && _routeCurrent);
      _measureNotice();
    });
    final state = ref.watch(appPreferencesProvider), p = state.value;
    final retry = _retry;
    final enabled = !state.busy && !state.restoreFailed;
    final colors = Theme.of(context).colorScheme;
    return Stack(
      children: [
        SettingsScaffold(
          title: s.networkSettingsPageTitle,
          subtitle: s.networkOverviewDescription,
          actions: [
            if (ref.watch(serviceProbeProvider) != null)
              TextButton(
                onPressed: () => showConnectionDiagnostics(context),
                child: Text(s.connectionDiagnosticsTitle),
              ),
            const BrowseHomeAction(),
          ],
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const NetworkSourcePanel(),
                  const SizedBox(height: 20),
                  PrivacySettingsGroup(
                    key: const ValueKey('network-browsing-group'),
                    title: s.networkBrowsing,
                    children: [
                      PrivacySettingsRow(
                        key: const ValueKey('network-quality-row'),
                        title: s.networkQuality,
                        subtitle: s.networkQualityScope,
                        glyph: AppGlyph.image,
                        tone: AppIconTone.accent,
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 8, 20, 14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            AppSegmentedControl<ListImageQuality>(
                              key: const ValueKey('network-quality-control'),
                              compact: true,
                              outlinedSelection: true,
                              options: {
                                ListImageQuality.adaptive: s.networkAdaptive,
                                ListImageQuality.medium: s.networkStandard,
                                ListImageQuality.large: s.networkHigh,
                              },
                              value: p.listQuality,
                              onChanged: enabled
                                  ? (v) => _save(
                                      (latest) =>
                                          latest.copyWith(listQuality: v),
                                    )
                                  : null,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              switch (p.listQuality) {
                                ListImageQuality.adaptive =>
                                  s.networkAdaptiveNote,
                                ListImageQuality.medium =>
                                  s.networkStandardNote,
                                ListImageQuality.large => s.networkHighNote,
                              },
                              style: TextStyle(
                                fontSize: 12,
                                height: 17 / 12,
                                color: colors.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      PrivacySettingsRow(
                        key: const ValueKey('cellular-preload-setting'),
                        title: s.networkSettingsPageTitle8,
                        subtitle: s.networkPreloadNote,
                        glyph: AppGlyph.images,
                        tone: AppIconTone.amber,
                        value: p.cellularPreload,
                        onChanged: enabled
                            ? (v) => _save(
                                (latest) => latest.copyWith(cellularPreload: v),
                              )
                            : null,
                      ),
                      Padding(
                        key: const ValueKey('network-autoplay-row'),
                        padding: const EdgeInsets.fromLTRB(20, 14, 20, 8),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Wrap(
                              alignment: WrapAlignment.spaceBetween,
                              spacing: 8,
                              runSpacing: 4,
                              children: [
                                Text(
                                  s.networkSettingsPageTitle9,
                                  style: const TextStyle(
                                    fontSize: 15,
                                    height: 22 / 15,
                                  ),
                                ),
                                Padding(
                                  padding: const EdgeInsets.only(top: 2.5),
                                  child: Text(
                                    s.networkAutoplayNote,
                                    style: TextStyle(
                                      fontSize: 12,
                                      height: 17 / 12,
                                      color: colors.onSurfaceVariant,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            AppSegmentedControl<AnimationAutoplay>(
                              key: const ValueKey('network-autoplay-control'),
                              compact: true,
                              outlinedSelection: true,
                              options: {
                                AnimationAutoplay.never: s.close,
                                AnimationAutoplay.wifi:
                                    s.networkSettingsPageTitle10,
                                AnimationAutoplay.always:
                                    s.networkSettingsPageTitle11,
                              },
                              value: p.autoplay,
                              onChanged: enabled
                                  ? (v) => _save(
                                      (latest) => latest.copyWith(autoplay: v),
                                    )
                                  : null,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  if (ref.watch(demoInteractionsProvider)) ...[
                    const SizedBox(height: 20),
                    const DemoTransferPanel(),
                  ],
                  if (p.motion == MotionPreference.reduce)
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Text(s.networkReducedMotionNote),
                    ),
                  if (state.restoreFailed) const PreferenceStatus(),
                  if (state.busy) const LinearProgressIndicator(),
                  if (retry != null) SizedBox(height: _noticeHeight + 16),
                ],
              ),
            ),
          ],
        ),
        if (retry != null)
          Positioned(
            left: 16,
            right: 16,
            bottom: MediaQuery.paddingOf(context).bottom + 16,
            child: NotificationListener<SizeChangedLayoutNotification>(
              onNotification: (_) {
                WidgetsBinding.instance.addPostFrameCallback(
                  (_) => _measureNotice(),
                );
                return false;
              },
              child: SizeChangedLayoutNotifier(
                child: AppNotice(
                  key: _noticeKey,
                  backgroundColor: colors.brightness == Brightness.dark
                      ? colors.surfaceContainerHighest
                      : null,
                  message: s.appearancePreferenceSaveFailed,
                  action: s.retry,
                  onAction: enabled
                      ? () => _save(retry.patch, retry: retry)
                      : null,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _NetworkSaveRetry {
  const _NetworkSaveRetry(
    this.patch,
    this.generation,
    this.repository,
    this.controller,
  );
  final AppPreferences Function(AppPreferences) patch;
  final int generation;
  final AppPreferencesRepository? repository;
  final AppPreferencesController controller;
}
