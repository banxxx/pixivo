import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/widgets/app_glyph.dart';
import '../../downloads/presentation/download_labels.dart';
import '../../history/application/history_controller.dart';
import '../application/cache_cleanup_controller.dart';
import '../application/storage_usage_provider.dart';
import 'system_dialog_components.dart';

class CacheCleanupDialog extends ConsumerWidget {
  const CacheCleanupDialog({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = context.l10n, colors = Theme.of(context).colorScheme;
    final state = ref.watch(cacheCleanupProvider);
    final controller = ref.read(cacheCleanupProvider.notifier);
    final session = controller.session;
    void apply(void Function() action) {
      if (context.mounted &&
          ModalRoute.of(context)?.isCurrent == true &&
          identical(controller, ref.read(cacheCleanupProvider.notifier)) &&
          identical(session, controller.session) &&
          identical(state, ref.read(cacheCleanupProvider))) {
        action();
      }
    }

    final history = ref.watch(historyControllerProvider);
    final usage = ref.watch(imageCacheUsageProvider);
    final bytes = usage.asData?.value;
    final scopeExpired = state.error == CacheCleanupError.expired;
    final message = switch (state.error) {
      CacheCleanupError.cache => s.storageSettingsPageClear2,
      CacheCleanupError.history => s.cacheHistoryFailed,
      CacheCleanupError.expired => s.cacheScopeExpired,
      null =>
        state.complete
            ? (state.includeHistory
                  ? s.cacheAllDone
                  : s.storageSettingsPageClear)
            : state.busy
            ? s.cacheWorking
            : null,
    };
    return PopScope(
      canPop: !state.busy,
      child: SystemDialogFrame(
        name: 'cache-dialog',
        elevatedFrost: true,
        width: 340,
        height: 330,
        padding: 24,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              key: const ValueKey('cache-icon'),
              width: 52,
              height: 52,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: colors.primaryContainer,
                borderRadius: BorderRadius.circular(16),
              ),
              child: AppGlyphIcon(
                AppGlyph.trashOutline,
                size: 24,
                color: colors.brightness == Brightness.dark
                    ? colors.onPrimaryContainer
                    : colors.primary,
              ),
            ),
            const SizedBox(height: 14),
            SystemDialogTitle(s.cacheDialogTitle),
            const SizedBox(height: 14),
            if (!state.cacheDone && !scopeExpired)
              Text(
                state.includeHistory
                    ? s.cacheBodyWithHistory(
                        bytes == null
                            ? s.cacheSizeUnknown
                            : downloadBytes(bytes),
                      )
                    : s.cacheDialogBody(
                        bytes == null
                            ? s.cacheSizeUnknown
                            : downloadBytes(bytes),
                      ),
                key: const ValueKey('cache-body'),
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12,
                  height: 19 / 12,
                  color: colors.onSurfaceVariant,
                ),
              ),
            const SizedBox(height: 2),
            // 24px visual row, 48px native checkbox hit area, using adjacent gaps.
            Semantics(
              label: s.cacheIncludeHistory,
              checked: state.includeHistory,
              enabled: !state.started && !scopeExpired,
              child: InkWell(
                key: const ValueKey('cache-history-option'),
                onTap: state.started || scopeExpired
                    ? null
                    : () => apply(
                        () => controller.includeHistory(!state.includeHistory),
                      ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 48),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      ExcludeSemantics(
                        child: Checkbox(
                          value: state.includeHistory,
                          activeColor: colors.primary,
                          checkColor: colors.onPrimary,
                          side: BorderSide(
                            color: colors.brightness == Brightness.light
                                ? const Color(0xFFB8BEC8)
                                : colors.outline,
                            width: 1,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(5),
                          ),
                          onChanged: state.started || scopeExpired
                              ? null
                              : (value) => apply(
                                  () => controller.includeHistory(value!),
                                ),
                        ),
                      ),
                      Flexible(
                        child: ExcludeSemantics(
                          child: Text(
                            s.cacheIncludeHistory,
                            style: TextStyle(
                              fontSize: 12,
                              height: 17 / 12,
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 2),
            if (message != null) ...[
              Semantics(
                liveRegion: true,
                child: Text(
                  message,
                  key: const ValueKey('cache-status'),
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 12, height: 1.5),
                ),
              ),
              const SizedBox(height: 12),
            ],
            SystemDialogActions(
              name: 'cache',
              height: 48,
              secondaryColor: colors.brightness == Brightness.dark
                  ? colors.surfaceContainerLow
                  : null,
              cancelLabel: state.complete || scopeExpired ? s.close : s.cancel,
              confirmLabel: state.error != null && !scopeExpired
                  ? s.retry
                  : s.cacheConfirm,
              onCancel: state.busy
                  ? null
                  : () => apply(() => Navigator.pop(context)),
              onConfirm:
                  state.busy ||
                      state.complete ||
                      scopeExpired ||
                      (state.includeHistory &&
                          (history.isLoading || history.isSaving))
                  ? null
                  : () => apply(controller.clear),
            ),
          ],
        ),
      ),
    );
  }
}
