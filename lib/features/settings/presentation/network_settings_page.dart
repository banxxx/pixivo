import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/widgets/app_notice.dart';
import '../../../shared/widgets/app_segmented_control.dart';
import '../domain/app_preferences.dart';
import '../application/app_preferences_provider.dart';
import '../application/image_probe_controller.dart';
import 'network_source_panel.dart';
import 'privacy_settings_components.dart';
import 'settings_sections.dart';
import 'settings_scaffold.dart';
import 'settings_row.dart';

class NetworkSettingsPage extends ConsumerStatefulWidget {
  const NetworkSettingsPage({super.key});
  @override
  ConsumerState<NetworkSettingsPage> createState() => _NetworkSettingsState();
}

class _NetworkSettingsState extends ConsumerState<NetworkSettingsPage>
    with WidgetsBindingObserver {
  AppPreferences Function(AppPreferences)? _retry;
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
    _probe.setForeground(_resumed && _routeCurrent);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    scheduleMicrotask(() => _probe.setForeground(false));
    super.dispose();
  }

  Future<void> _save(AppPreferences Function(AppPreferences) patch) async {
    final state = ref.read(appPreferencesProvider);
    if (state.busy || state.restoreFailed) return;
    setState(() => _retry = null);
    final ok = await ref
        .read(appPreferencesProvider.notifier)
        .update(patch(state.value));
    if (mounted && !ok) setState(() => _retry = patch);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.l10n;
    _routeCurrent = ModalRoute.isCurrentOf(context) ?? true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _probe.setForeground(_resumed && _routeCurrent);
    });
    final state = ref.watch(appPreferencesProvider), p = state.value;
    final enabled = !state.busy && !state.restoreFailed;
    final colors = Theme.of(context).colorScheme;
    return Stack(
      children: [
        SettingsScaffold(
          title: s.networkSettingsPageTitle,
          subtitle: s.networkOverviewDescription,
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
                  if (p.motion == MotionPreference.reduce)
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Text(s.networkReducedMotionNote),
                    ),
                  if (state.restoreFailed) const PreferenceStatus(),
                  if (state.busy) const LinearProgressIndicator(),
                  if (_retry != null) const SizedBox(height: 80),
                ],
              ),
            ),
          ],
        ),
        if (_retry != null)
          Positioned(
            left: 16,
            right: 16,
            bottom: MediaQuery.paddingOf(context).bottom + 16,
            child: AppNotice(
              message: s.appearancePreferenceSaveFailed,
              action: s.retry,
              onAction: enabled ? () => _save(_retry!) : null,
            ),
          ),
      ],
    );
  }
}
