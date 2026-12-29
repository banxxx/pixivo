import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../app/theme/app_theme.dart';
import '../../../shared/widgets/app_frosted_modal_surface.dart';
import '../../../shared/widgets/app_glyph.dart';
import '../../../shared/widgets/app_modal.dart';
import '../application/blocking_scope.dart';
import '../application/official_mute_provider.dart';
import '../domain/official_mute.dart';
import 'blocking_components.dart';

Future<bool> confirmOfficialMute(
  BuildContext context,
  WidgetRef ref,
  OfficialMuteEntry entry, {
  bool muted = true,
}) async {
  final scope = ref.read(blockingScopeProvider);
  final snapshot = ref.read(officialMuteProvider).value;
  if (snapshot == null) return false;
  final confirmed = await showAppDialog<bool>(
    context: context,
    barrierColor: blockingScrim(context),
    builder: (context) => BlockingScopeGuard(
      child: AlertDialog(
        scrollable: true,
        backgroundColor: Theme.of(context).brightness == Brightness.dark
            ? AppColors.commentDarkRaisedSurface
            : Colors.white,
        titleTextStyle: Theme.of(context).textTheme.titleLarge
            ?.copyWith(fontSize: 20, fontWeight: FontWeight.w600),
        contentTextStyle: Theme.of(context).textTheme.bodyMedium?.copyWith(
          fontSize: 13,
          height: 1.6,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
        title: Text(
          muted
              ? context.l10n.blockingManagementPageTitle5
              : context.l10n.blockingManagementPageTitle6,
        ),
        content: Text(
          context.l10n.blockingManagementPageContent5(
            entry.kind == OfficialMuteKind.artist
                ? context.l10n.blockingManagementPageContent2
                : context.l10n.tags,
            entry.label,
            muted
                ? context.l10n.blockingManagementPageContent3
                : context.l10n.blockingManagementPageContent4,
            snapshot.count.toString(),
            snapshot.limit.toString(),
          ),
        ),
        actions: [
          TextButton(
            style: TextButton.styleFrom(
              foregroundColor: AppActionColors.of(context).onSoft,
            ),
            onPressed: () => Navigator.pop(context, false),
            child: Text(context.l10n.cancel),
          ),
          FilledButton(
            key: const ValueKey('blocking-confirm-mute'),
            style: FilledButton.styleFrom(
              backgroundColor: AppActionColors.of(context).fill,
              foregroundColor: AppActionColors.of(context).onFill,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: Text(
              muted
                  ? context.l10n.blockingManagementPageChild7
                  : context.l10n.blockingManagementPageChild8,
            ),
          ),
        ],
      ),
    ),
  );
  if (!context.mounted ||
      confirmed != true ||
      scope != ref.read(blockingScopeProvider)) {
    return false;
  }
  final success = await ref
      .read(officialMuteProvider.notifier)
      .setMuted(entry, muted);
  if (context.mounted && scope == ref.read(blockingScopeProvider)) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          success
              ? (muted
                    ? context.l10n.blockingManagementPageContent6
                    : context.l10n.blockingManagementPageContent7)
              : (ref.read(officialMuteProvider).needsVerification
                    ? context.l10n.blockingManagementPageTitle3
                    : context.l10n.blockingManagementPageContent8),
        ),
      ),
    );
  }
  return success;
}

Future<void> showBlockingDifferences(
  BuildContext context, {
  bool demo = false,
}) => showAppDialog<void>(
  context: context,
  builder: (context) => BlockingScopeGuard(
    child: Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
      backgroundColor: Colors.transparent,
      elevation: 0,
      child: SizedBox(
        width: 326,
        child: AppFrostedModalSurface(
          key: const ValueKey('blocking-differences-dialog'),
          elevatedFrost: true,
          child: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 9, 20, 18),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          context.l10n.blockingDifferencesTitle,
                          style: const TextStyle(
                            fontSize: 20,
                            height: 29 / 20,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      IconButton(
                        key: const ValueKey('blocking-help-close'),
                        tooltip: context.l10n.cancel,
                        onPressed: () => Navigator.pop(context),
                        icon: AppGlyphIcon(
                          AppGlyph.close,
                          size: 16,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                  Text(
                    context.l10n.blockingDifferencesSubtitle,
                    style: TextStyle(
                      fontSize: 11,
                      height: 16 / 11,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 14),
                  for (final section in BlockingSection.values) ...[
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Container(
                            width: 7,
                            height: 7,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: switch (section) {
                                BlockingSection.mute => blockingWarning(
                                  context,
                                ),
                                BlockingSection.block => const Color(
                                  0xFFF6C453,
                                ),
                                BlockingSection.local => Theme.of(
                                  context,
                                ).colorScheme.outline,
                              },
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                blockingSectionLabel(context, section),
                                style: const TextStyle(
                                  fontSize: 13,
                                  height: 19 / 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                switch (section) {
                                  BlockingSection.mute =>
                                    context.l10n.blockingMuteEffect,
                                  BlockingSection.block =>
                                    demo
                                        ? context.l10n.blockDemoHint
                                        : context.l10n.blockingBlockExplanation,
                                  BlockingSection.local =>
                                    context.l10n.blockingLocalDescription,
                                },
                                style: TextStyle(
                                  fontSize: 11,
                                  height: 16 / 11,
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                  ],
                  const Divider(height: 18),
                  Text(
                    context.l10n.blockingQuotaExplanation,
                    style: TextStyle(
                      fontSize: 10,
                      height: 14 / 10,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 14),
                  FilledButton(
                    key: const ValueKey('blocking-help-done'),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppActionColors.of(context).fill,
                      foregroundColor: AppActionColors.of(context).onFill,
                      textStyle: Theme.of(context).textTheme.labelLarge
                          ?.copyWith(fontSize: 13, fontWeight: FontWeight.w600),
                    ),
                    onPressed: () => Navigator.pop(context),
                    child: Text(context.l10n.hiddenRulesPageChild2),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  ),
);

Future<void> showBlockingPremium(BuildContext context) => showAppDialog<void>(
  context: context,
  builder: (_) => const BlockingScopeGuard(child: _PremiumDialog()),
);

class _PremiumDialog extends ConsumerStatefulWidget {
  const _PremiumDialog();
  @override
  ConsumerState<_PremiumDialog> createState() => _PremiumDialogState();
}

class _PremiumDialogState extends ConsumerState<_PremiumDialog> {
  bool _busy = false, _failed = false;
  Future<void> _open() async {
    if (_busy) return;
    final scope = ref.read(blockingScopeProvider),
        actions = ref.read(blockingLinksProvider);
    if (actions == null) {
      setState(() => _failed = true);
      return;
    }
    setState(() {
      _busy = true;
      _failed = false;
    });
    bool opened;
    try {
      opened = await actions.openPremiumInformation().timeout(
        const Duration(seconds: 30),
        onTimeout: () => false,
      );
    } catch (_) {
      opened = false;
    }
    if (!mounted || scope != ref.read(blockingScopeProvider)) return;
    if (opened) {
      Navigator.pop(context);
    } else {
      setState(() {
        _busy = false;
        _failed = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    scrollable: true,
    backgroundColor: Theme.of(context).brightness == Brightness.dark
        ? AppColors.commentDarkRaisedSurface
        : Colors.white,
    titleTextStyle: Theme.of(context).textTheme.titleLarge
        ?.copyWith(fontSize: 20, fontWeight: FontWeight.w600),
    title: Text(context.l10n.blockingPremiumTitle),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(context.l10n.blockingPremiumDescription),
        if (_busy) const LinearProgressIndicator(),
        if (_failed) Text(context.l10n.blockingPremiumFailed),
      ],
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: Text(context.l10n.cancel),
      ),
      TextButton(
        key: const ValueKey('blocking-premium-open'),
        onPressed: _busy ? null : _open,
        child: Text(
          _failed ? context.l10n.retry : context.l10n.blockingPremiumOpen,
        ),
      ),
    ],
  );
}
