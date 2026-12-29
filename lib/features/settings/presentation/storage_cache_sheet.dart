import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/theme/collection_style.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_frosted_modal_surface.dart';
import '../../../shared/widgets/app_glyph.dart';
import '../../../shared/widgets/app_modal.dart';
import '../../../shared/widgets/app_sheet_close_button.dart';
import '../../artworks/application/artwork_account_scope.dart';
import '../../history/application/history_controller.dart';
import '../../history/presentation/history_settings_page.dart';
import '../../history/presentation/storage_cleanup_issue.dart';
import 'system_dialog_components.dart';

/// Separate metadata cleanup; image cache confirmation is the R2 dialog.
class StorageCacheSheet extends ConsumerStatefulWidget {
  const StorageCacheSheet({super.key});
  @override
  ConsumerState<StorageCacheSheet> createState() => _CacheState();
}

class _CacheState extends ConsumerState<StorageCacheSheet>
    with WidgetsBindingObserver {
  bool _busy = false;
  String? _message;
  Object? _operation;
  Object _session = Object();
  bool _resumed = true;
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

  void _invalidate() {
    if (!mounted) return;
    setState(() {
      _operation = null;
      _session = Object();
      _busy = false;
      _message = null;
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _resumed = state == AppLifecycleState.resumed;
    if (!_resumed) _invalidate();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _operation = null;
    super.dispose();
  }

  Future<void> _clear() async {
    if (!_active || _operation != null) return;
    final scope = ref.read(artworkAccountScopeProvider);
    final repository = ref.read(historyRepositoryProvider);
    final controller = ref.read(historyControllerProvider.notifier);
    final generation = controller.generation;
    final history = ref.read(historyControllerProvider);
    if (history.isLoading || history.isSaving) return;
    final operation = Object();
    setState(() {
      _session = Object();
      _operation = operation;
      _message = null;
    });
    bool current() =>
        mounted &&
        _resumed &&
        identical(_operation, operation) &&
        scope == ref.read(artworkAccountScopeProvider) &&
        identical(repository, ref.read(historyRepositoryProvider)) &&
        identical(controller, ref.read(historyControllerProvider.notifier)) &&
        generation == controller.generation;
    final s = context.l10n;
    final accepted = await showAppDialog<bool>(
      context: context,
      // The sheet already supplies the scrim. Keep this barrier interactive.
      barrierColor: Colors.transparent,
      builder: (dialogContext) => Consumer(
        builder: (context, dialogRef, _) {
          dialogRef.watch(artworkAccountScopeProvider);
          dialogRef.watch(historyRepositoryProvider);
          final history = dialogRef.watch(historyControllerProvider);
          final valid = current() && !history.isLoading && !history.isSaving;
          void close(bool accepted) {
            if (!dialogContext.mounted ||
                ModalRoute.of(dialogContext)?.isCurrent != true) {
              return;
            }
            final now = dialogRef.read(historyControllerProvider);
            if (!accepted ||
                (valid && current() && !now.isLoading && !now.isSaving)) {
              Navigator.pop(dialogContext, accepted);
            }
          }

          final theme = Theme.of(context);
          return AlertDialog(
            backgroundColor: Colors.transparent,
            elevation: 0,
            insetPadding: const EdgeInsets.symmetric(
              horizontal: 25,
              vertical: 24,
            ),
            constraints: const BoxConstraints(maxWidth: 340),
            contentPadding: EdgeInsets.zero,
            content: AppFrostedModalSurface(
              elevatedFrost: true,
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 36,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const _CleanupIcon(size: 48),
                    const SizedBox(height: 16),
                    SystemDialogTitle(s.historySettingsPageTitle10),
                    const SizedBox(height: 16),
                    Text(
                      valid
                          ? s.historySettingsPageMessage3
                          : s.cacheScopeExpired,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13,
                        height: 21 / 13,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 20),
                    CollectionDialogActions(
                      cancel: FilledButtonTheme(
                        data: FilledButtonThemeData(
                          style: CollectionStyle.button(
                            context,
                            secondary: true,
                            size: 14,
                          ),
                        ),
                        child: AppButton(
                          onPressed: () => close(false),
                          child: Text(s.cancel),
                        ),
                      ),
                      confirm: Theme(
                        data: theme.copyWith(
                          colorScheme: theme.colorScheme.copyWith(
                            error: CollectionStyle.danger(context),
                            onError: Colors.white,
                          ),
                          filledButtonTheme: FilledButtonThemeData(
                            style: CollectionStyle.button(
                              context,
                              destructive: true,
                              size: 14,
                            ),
                          ),
                        ),
                        child: AppButton(
                          key: const ValueKey('snapshot-confirm'),
                          variant: AppButtonVariant.danger,
                          onPressed: valid ? () => close(true) : null,
                          child: Text(s.clear),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
    if (!current()) return;
    if (accepted != true || !_active) {
      _invalidate();
      return;
    }
    setState(() {
      _busy = true;
      _message = null;
    });
    String? result;
    try {
      final success = await controller.clearSnapshotsWithResult();
      if (!current()) return;
      result = success
          ? s.historySettingsPageContent
          : s.storageSettingsPageClear2;
    } catch (_) {
      result = s.storageSettingsPageClear2;
    }
    if (!current()) return;
    setState(() {
      _operation = null;
      _session = Object();
      _busy = false;
      _message = result;
    });
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(artworkAccountScopeProvider, (_, _) => _invalidate());
    ref.listen(historyRepositoryProvider, (_, _) => _invalidate());
    final s = context.l10n;
    final history = ref.watch(historyControllerProvider);
    final controller = ref.read(historyControllerProvider.notifier);
    final generation = controller.generation;
    final operation = _operation;
    final session = _session;
    ref.listen(historyControllerProvider, (_, _) {
      final next = ref.read(historyControllerProvider.notifier);
      if (!identical(controller, next) || generation != next.generation) {
        _invalidate();
      }
    });
    final colors = Theme.of(context).colorScheme;
    final enabled =
        _operation == null && !history.isLoading && !history.isSaving;
    return Offstage(
      offstage: ModalRoute.isCurrentOf(context) == false,
      child: AppFrostedModalSurface(
        sheet: true,
        elevatedFrost: true,
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              20,
              10,
              20,
              20 + MediaQuery.viewInsetsOf(context).bottom,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: colors.onSurface.withValues(alpha: .10),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: Semantics(
                        header: true,
                        child: Text(
                          s.historySettingsPageTitle,
                          style: const TextStyle(
                            fontSize: 22,
                            height: 32 / 22,
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                      ),
                    ),
                    AppSheetCloseButton(
                      tooltip: MaterialLocalizations.of(context)
                          .closeButtonTooltip,
                      elevatedFrost: true,
                      onPressed: _busy
                          ? null
                          : () {
                              if (_active) Navigator.pop(context);
                            },
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                const StorageCleanupIssue(),
                const HistoryOperationStatus(),
                if (_busy) const LinearProgressIndicator(),
                if (_message != null)
                  Semantics(liveRegion: true, child: Text(_message!)),
                ListTile(
                  key: const ValueKey('clear-snapshots'),
                  enabled: enabled,
                  contentPadding: EdgeInsets.zero,
                  horizontalTitleGap: 12,
                  title: Text(s.historySettingsPageTitle9),
                  titleTextStyle: Theme.of(context).textTheme.bodyLarge!
                      .copyWith(
                        color: enabled
                            ? CollectionStyle.warning(context)
                            : colors.onSurfaceVariant,
                        fontSize: 15,
                        height: 22 / 15,
                      ),
                  subtitle: Text(s.historySettingsPageSubtitle3),
                  subtitleTextStyle: Theme.of(context).textTheme.bodySmall!
                      .copyWith(
                        color: colors.onSurfaceVariant,
                        fontSize: 12,
                        height: 18 / 12,
                      ),
                  leading: const _CleanupIcon(size: 36),
                  onTap: !enabled
                      ? null
                      : () {
                          if (_active &&
                              identical(operation, _operation) &&
                              identical(session, _session) &&
                              identical(
                                controller,
                                ref.read(historyControllerProvider.notifier),
                              ) &&
                              generation == controller.generation) {
                            _clear();
                          }
                        },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CleanupIcon extends StatelessWidget {
  const _CleanupIcon({required this.size});
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: CollectionStyle.warningSurface(context),
      borderRadius: BorderRadius.circular(size / 3),
    ),
    child: AppGlyphIcon(
      AppGlyph.trash,
      size: size == 48 ? 23 : 18,
      color: CollectionStyle.warning(context),
    ),
  );
}
