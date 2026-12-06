import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/widgets/app_glyph.dart';
import '../../../shared/widgets/app_modal.dart';
import '../../../shared/widgets/app_notice.dart';
import '../../../shared/widgets/app_segmented_control.dart';
import '../../../shared/widgets/app_surface.dart';
import '../../artworks/application/artwork_account_scope.dart';
import '../../downloads/application/download_controller.dart';
import '../../downloads/domain/download_models.dart';
import '../../downloads/presentation/download_labels.dart';
import '../application/storage_usage_provider.dart';
import 'privacy_settings_components.dart';
import 'settings_row.dart';
import 'settings_scaffold.dart';
import 'storage_cache_sheet.dart';
import 'cache_cleanup_dialog.dart';
import 'storage_usage_card.dart';

class StorageSettingsPage extends ConsumerStatefulWidget {
  const StorageSettingsPage({super.key});
  @override
  ConsumerState<StorageSettingsPage> createState() => _StorageState();
}

class _StorageState extends ConsumerState<StorageSettingsPage> {
  DownloadPreferences Function(DownloadPreferences)? _retry;
  bool _working = false;
  String? _message;

  Future<void> _save(
    DownloadPreferences Function(DownloadPreferences) change,
  ) async {
    final state = ref.read(downloadControllerProvider);
    final scope = ref.read(artworkAccountScopeProvider);
    final manager = ref.read(downloadManagerProvider);
    if (!state.isReady ||
        state.isLoading ||
        state.isBusy ||
        _working ||
        manager == null) {
      return;
    }
    setState(() {
      _retry = null;
      _message = null;
    });
    final saved = await ref
        .read(downloadControllerProvider.notifier)
        .setPreferences(change(state.preferences));
    if (!mounted ||
        scope != ref.read(artworkAccountScopeProvider) ||
        !identical(manager, ref.read(downloadManagerProvider))) {
      return;
    }
    if (!saved) {
      setState(() => _retry = change);
    }
  }

  Future<void> _refresh() async {
    final scope = ref.read(artworkAccountScopeProvider);
    setState(() => _working = true);
    ref.invalidate(imageCacheUsageProvider);
    await ref.read(downloadControllerProvider.notifier).refresh();
    if (mounted && scope == ref.read(artworkAccountScopeProvider)) {
      setState(() => _working = false);
    }
  }

  Future<void> _cache() async {
    await showAppDialog<void>(
      context: context,
      useSafeArea: false,
      barrierDismissible: false,
      builder: (_) => const CacheCleanupDialog(),
    );
    if (mounted) ref.invalidate(imageCacheUsageProvider);
  }

  Future<void> _cleanDownloads() async {
    final state = ref.read(downloadControllerProvider);
    if (!state.isReady || state.isLoading || state.isBusy || _working) return;
    final scope = ref.read(artworkAccountScopeProvider);
    final manager = ref.read(downloadManagerProvider);
    final ids = state.jobs.map((j) => j.id).toSet();
    if (ids.isEmpty || manager == null) return;
    final s = context.l10n;
    final confirmed = await showAppConfirmation(
      context: context,
      title: s.storageCleanConfirm(ids.length),
      message: s.storageCleanMessage,
      confirmLabel: s.clear,
      cancelLabel: s.cancel,
      destructive: true,
    );
    if (!mounted ||
        confirmed != true ||
        scope != ref.read(artworkAccountScopeProvider) ||
        !identical(manager, ref.read(downloadManagerProvider))) {
      return;
    }
    setState(() {
      _working = true;
      _message = null;
      _retry = null;
    });
    final result = await ref
        .read(downloadControllerProvider.notifier)
        .deleteJobs(ids);
    if (!mounted || scope != ref.read(artworkAccountScopeProvider)) return;
    setState(() {
      _working = false;
      _message =
          result.failures.isEmpty &&
              result.succeeded.containsAll(ids) &&
              ref.read(downloadControllerProvider).error == null
          ? s.storageCleanDone
          : s.storageCleanFailed;
    });
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(artworkAccountScopeProvider, (_, _) {
      if (mounted) {
        setState(() {
          _retry = null;
          _message = null;
          _working = false;
        });
      }
    });
    final s = context.l10n;
    final state = ref.watch(downloadControllerProvider);
    final cache = ref.watch(imageCacheUsageProvider);
    final manager = ref.watch(downloadManagerProvider);
    final colors = Theme.of(context).colorScheme;
    final p = state.preferences;
    final enabled =
        manager != null &&
        state.isReady &&
        !state.isLoading &&
        !state.isBusy &&
        !_working;
    final used = manager != null && state.usageKnown
        ? state.usage.usedBytes
        : null;
    final cacheBytes = cache.asData?.value;
    String bytes(int? value) => value == null ? '—' : downloadBytes(value);
    final large =
        MediaQuery.textScalerOf(context).scale(12) > 15 ||
        MediaQuery.sizeOf(context).width < 360;
    final controls = AppSegmentedControl<int>(
      key: const ValueKey('storage-concurrent-control'),
      compact: true,
      compactMinimumOptionWidth: large ? 48 : 30,
      options: const {1: '1', 2: '2', 3: '3', 4: '4'},
      value: p.maxConcurrent,
      onChanged: enabled
          ? (v) => _save((p) => p.copyWith(maxConcurrent: v))
          : null,
    );
    Widget label(String text) => SizedBox(
      height: 20,
      child: Align(
        alignment: Alignment.centerLeft,
        child: Text(
          text,
          style: TextStyle(
            fontSize: 13,
            height: 19 / 13,
            letterSpacing: .4,
            color: colors.onSurfaceVariant,
          ),
        ),
      ),
    );
    return Stack(
      children: [
        SettingsScaffold(
          title: s.storageDesignTitle,
          subtitle: s.storageDesignSubtitle,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 1, 20, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  StorageUsageCard(
                    key: const ValueKey('storage-usage-card'),
                    downloadBytesUsed: used,
                    cacheBytes: cacheBytes,
                    availableBytes: state.usageKnown
                        ? state.usage.availableBytes
                        : null,
                  ),
                  if (cache.hasError ||
                      (manager != null &&
                          !state.isLoading &&
                          !state.usageKnown))
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(s.storageUsageUnavailable),
                      trailing: TextButton(
                        onPressed: _working || state.isBusy ? null : _refresh,
                        child: Text(s.retry),
                      ),
                    ),
                  if (state.isLoading || _working)
                    const LinearProgressIndicator(),
                  if (manager == null || (!state.isReady && !state.isLoading))
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        manager == null
                            ? s.storageUnavailable
                            : s.settingsReadFailed,
                      ),
                      trailing: manager == null
                          ? null
                          : TextButton(
                              onPressed: _working ? null : _refresh,
                              child: Text(s.reload),
                            ),
                    ),
                  const SizedBox(height: 10),
                  label(s.storageSettingsPageTitle2),
                  const SizedBox(height: 10),
                  AppSurface.frosted(
                    child: Column(
                      children: [
                        PrivacySettingsRow(
                          key: const ValueKey('storage-quality-row'),
                          title: s.storageQuality,
                          subtitle: s.storageQualityNew,
                          glyph: AppGlyph.image,
                          tone: AppIconTone.amber,
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(20, 8, 20, 14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              AppSegmentedControl<DownloadQuality>(
                                key: const ValueKey('storage-quality'),
                                compact: true,
                                options: {
                                  for (final q in DownloadQuality.values)
                                    q: downloadQualityLabel(q),
                                },
                                value: p.quality,
                                onChanged: enabled
                                    ? (v) =>
                                          _save((p) => p.copyWith(quality: v))
                                    : null,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                s.storageQualityHelp,
                                style: TextStyle(
                                  fontSize: 12,
                                  height: 17 / 12,
                                  color: colors.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 1),
                        PrivacySettingsRow(
                          key: const ValueKey('downloads-wifi-only'),
                          title: s.downloadSettingsPageTitle2,
                          subtitle: s.storageWifiHelp,
                          glyph: AppGlyph.wifi,
                          tone: AppIconTone.green,
                          value: p.wifiOnly,
                          onChanged: enabled
                              ? (v) => _save((p) => p.copyWith(wifiOnly: v))
                              : null,
                        ),
                        const SizedBox(height: 1),
                        if (large) ...[
                          PrivacySettingsRow(
                            title: s.downloadSettingsPageChildren,
                            subtitle: s.storageConcurrentHelp,
                            glyph: AppGlyph.layers,
                            tone: AppIconTone.green,
                          ),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                            child: controls,
                          ),
                        ] else
                          SizedBox(
                            height: 68,
                            child: PrivacySettingsRow(
                              key: const ValueKey('storage-concurrent-row'),
                              title: s.downloadSettingsPageChildren,
                              subtitle: s.storageConcurrentHelp,
                              glyph: AppGlyph.layers,
                              tone: AppIconTone.green,
                              trailing: SizedBox(width: 132, child: controls),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  label(s.storageGroup),
                  const SizedBox(height: 10),
                  AppSurface.frosted(
                    child: Column(
                      children: [
                        _StorageLink(
                          key: const ValueKey('storage-location'),
                          title: s.downloadSettingsPageTitle3,
                          subtitle: s.storageLocation,
                          glyph: AppGlyph.folder,
                          tone: AppIconTone.sky,
                        ),
                        _StorageLink(
                          key: const ValueKey('storage-downloads'),
                          title: s.storageManage,
                          subtitle: s.storageManageHelp,
                          glyph: AppGlyph.download,
                          tone: AppIconTone.green,
                          value: bytes(used),
                          onTap: () => context.push('/downloads'),
                        ),
                        const SizedBox(height: 1),
                        _StorageLink(
                          key: const ValueKey('storage-cache'),
                          title: s.storageCacheManage,
                          subtitle: s.storageCacheHelp,
                          glyph: AppGlyph.database,
                          tone: AppIconTone.amber,
                          value: bytes(cacheBytes),
                          onTap: _cache,
                        ),
                        const SizedBox(height: 1),
                        _StorageLink(
                          key: const ValueKey('storage-clean-downloads'),
                          title: s.storageClean,
                          subtitle: s.storageCleanHelp,
                          glyph: AppGlyph.trash,
                          tone: AppIconTone.amber,
                          danger: true,
                          chevron: true,
                          value: bytes(used),
                          onTap: enabled && state.jobs.isNotEmpty
                              ? _cleanDownloads
                              : null,
                        ),
                      ],
                    ),
                  ),
                  if (_message != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Semantics(
                        liveRegion: true,
                        child: Text(_message!),
                      ),
                    ),
                  if (_retry != null) const SizedBox(height: 72),
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Text(
                      s.storageUsageScope,
                      style: TextStyle(
                        fontSize: 11,
                        height: 16 / 11,
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      onPressed: _working || state.isBusy || state.isLoading
                          ? null
                          : _refresh,
                      icon: const Icon(Icons.refresh, size: 16),
                      label: Text(s.storageRefresh),
                    ),
                  ),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton(
                      onPressed: () => showAppBottomSheet<void>(
                        context: context,
                        builder: (_) => const StorageCacheSheet(),
                      ),
                      child: Text(s.historySettingsPageTitle9),
                    ),
                  ),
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
              key: const ValueKey('storage-save-error'),
              message: s.interactionSaveFailed,
              action: s.retry,
              onAction: enabled ? () => _save(_retry!) : null,
            ),
          ),
      ],
    );
  }
}

class _StorageLink extends StatelessWidget {
  const _StorageLink({
    required this.title,
    required this.subtitle,
    required this.glyph,
    required this.tone,
    this.value,
    this.danger = false,
    this.chevron = false,
    this.onTap,
    super.key,
  });
  final String title, subtitle;
  final AppGlyph glyph;
  final AppIconTone tone;
  final String? value;
  final bool danger, chevron;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final large =
        MediaQuery.textScalerOf(context).scale(12) > 15 ||
        MediaQuery.sizeOf(context).width < 360;
    final emphasis = danger ? colors.error : colors.onSurface;
    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 64),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
          child: Row(
            children: [
              SettingsIcon(glyph: glyph, tone: tone),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 15,
                        height: 22 / 15,
                        color: emphasis,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 12,
                        height: 17 / 12,
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                    if (large && value != null)
                      Text(
                        value!,
                        style: TextStyle(
                          fontSize: 13,
                          color: danger
                              ? colors.error
                              : colors.onSurfaceVariant,
                        ),
                      ),
                  ],
                ),
              ),
              if (!large && value != null) ...[
                const SizedBox(width: 12),
                Text(
                  value!,
                  style: TextStyle(
                    fontSize: 13,
                    height: 19 / 13,
                    color: danger ? colors.error : colors.onSurfaceVariant,
                  ),
                ),
              ],
              if (onTap != null || chevron) ...[
                const SizedBox(width: 12),
                AppGlyphIcon(
                  AppGlyph.chevronRight,
                  size: 18,
                  color: danger
                      ? colors.error
                      : colors.brightness == Brightness.light
                      ? const Color(0xFFA7ADB7)
                      : colors.outline,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
