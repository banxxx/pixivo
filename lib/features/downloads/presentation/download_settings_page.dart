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
import 'download_labels.dart';
import 'download_management_components.dart';
import 'download_scope_guard.dart';

Future<void> showDownloadSettings(BuildContext context) {
  final scope = ProviderScope.containerOf(
    context,
    listen: false,
  ).read(downloadActionScopeProvider);
  return showAppBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    showDragHandle: false,
    builder: (_) => DownloadScopeGuard(
      scope: scope,
      child: const DownloadSettingsContent(),
    ),
  );
}

class DownloadSettingsPage extends StatelessWidget {
  const DownloadSettingsPage({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(context.l10n.downloadSettingsPageTitle),
      leading: BackButton(
        onPressed: () {
          if (context.canPop()) {
            context.pop();
          } else {
            context.go('/settings');
          }
        },
      ),
    ),
    body: const SafeArea(
      top: false,
      child: SingleChildScrollView(
        child: DownloadSettingsContent(showTitle: false),
      ),
    ),
  );
}

class DownloadSettingsContent extends ConsumerStatefulWidget {
  const DownloadSettingsContent({this.showTitle = true, super.key});
  final bool showTitle;
  @override
  ConsumerState<DownloadSettingsContent> createState() => _SettingsState();
}

class _SettingsState extends ConsumerState<DownloadSettingsContent> {
  DownloadPreferences Function(DownloadPreferences)? _retry;
  bool _saving = false;
  int _generation = 0;
  Future<void> _save(
    DownloadPreferences Function(DownloadPreferences) change,
  ) async {
    final state = ref.read(downloadControllerProvider);
    if (_saving || !state.isReady || state.isBusy || state.isLoading) return;
    final scope = ref.read(downloadActionScopeProvider);
    final generation = ++_generation;
    setState(() {
      _saving = true;
      _retry = null;
    });
    final saved = await ref
        .read(downloadControllerProvider.notifier)
        .setPreferences(change(state.preferences));
    if (!mounted ||
        generation != _generation ||
        scope != ref.read(downloadActionScopeProvider)) {
      return;
    }
    setState(() {
      _saving = false;
      if (!saved) _retry = change;
    });
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(downloadActionScopeProvider, (_, _) {
      _generation++;
      setState(() {
        _retry = null;
        _saving = false;
      });
    });
    final state = ref.watch(downloadControllerProvider);
    final p = state.preferences;
    final s = context.l10n;
    final enabled =
        state.isReady && !state.isLoading && !state.isBusy && !_saving;
    final large =
        MediaQuery.sizeOf(context).width < 360 ||
        MediaQuery.textScalerOf(context).scale(12) > 15;
    final children = <Widget>[
      if (state.isLoading || _saving) const LinearProgressIndicator(),
      if (state.error case final error?)
        Padding(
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
      if (_retry != null)
        Align(
          alignment: Alignment.centerRight,
          child: DownloadTextAction(
            key: const ValueKey('downloads-settings-retry'),
            label: s.retry,
            onPressed: enabled ? () => _save(_retry!) : null,
          ),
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
                      ? (v) => _save((current) => current.copyWith(wifiOnly: v))
                      : null,
                ),
              ),
              const Divider(height: 1),
              _row(
                context,
                AppGlyph.layers,
                s.downloadSettingsPageChildren,
                s.downloadManageQueueHint,
                SizedBox(
                  width: large ? double.infinity : 142,
                  child: AppSegmentedControl<int>(
                    key: const ValueKey('downloads-concurrent'),
                    compact: true,
                    compactMinimumOptionWidth: 32,
                    compactTrackHeight: 28,
                    options: const {1: '1', 2: '2', 3: '3', 4: '4'},
                    value: p.maxConcurrent,
                    onChanged: enabled
                        ? (v) => _save(
                            (current) => current.copyWith(maxConcurrent: v),
                          )
                        : null,
                  ),
                ),
                stacked: large,
              ),
              const Divider(height: 1),
              _row(
                context,
                AppGlyph.image,
                s.downloadSettingsPageChildren2,
                s.downloadManageQualityHint,
                SizedBox(
                  width: large ? double.infinity : 160,
                  child: AppSegmentedControl<DownloadQuality>(
                    key: const ValueKey('downloads-quality'),
                    compact: true,
                    compactTrackHeight: 28,
                    compactMinimumOptionWidth: 48,
                    options: {
                      for (final quality in DownloadQuality.values)
                        quality: downloadQualityLabel(quality),
                    },
                    value: p.quality,
                    onChanged: enabled
                        ? (v) =>
                              _save((current) => current.copyWith(quality: v))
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
    if (widget.showTitle) {
      return DownloadSheetFrame(
        key: const ValueKey('downloads-settings-sheet'),
        title: s.downloadSettingsPageTitle,
        children: children,
      );
    }
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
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
        AppGlyphIcon(icon, size: 18),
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
