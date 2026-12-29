import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../app/theme/app_theme.dart';
import '../../../shared/widgets/app_surface.dart';
import '../../../shared/theme/app_press.dart';
import '../../../shared/widgets/app_frosted_modal_surface.dart';
import '../../../shared/widgets/app_modal.dart';
import '../../artworks/domain/artist.dart';
import '../application/blocking_scope.dart';
import '../application/demo_blocks.dart';
import 'blocking_components.dart';

Future<bool> confirmDemoBlock(
  BuildContext context,
  WidgetRef ref,
  Artist artist, {
  required bool block,
}) async {
  final entries = ref.read(demoBlocksProvider);
  if (entries == null || entries.containsKey(artist.id) == block) return false;
  final scope = ref.read(blockingScopeProvider), l = context.l10n;
  final name = artist.name.trim().isEmpty ? l.unknownArtist : artist.name;
  final title = block ? l.blockDemoConfirm : l.blockDemoUndo;
  final actions = AppActionColors.of(context);
  final accepted = await showAppDialog<bool>(
    context: context,
    barrierColor: blockingScrim(context),
    builder: (context) => BlockingScopeGuard(
      expectedScope: scope,
      child: Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: SizedBox(
          width: 340,
          child: AppFrostedModalSurface(
            elevatedFrost: true,
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                spacing: 16,
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: const Color(0x30f6c453),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Icon(
                      block ? Icons.block : Icons.lock_open_rounded,
                      size: 23,
                      color: Theme.of(context).brightness == Brightness.light
                          ? const Color(0xff805704)
                          : const Color(0xfff6c453),
                    ),
                  ),
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 20,
                      height: 1.45,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    block
                        ? l.blockDemoAddDetail(name)
                        : l.blockDemoUndoDetail(name),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13,
                      height: 21 / 13,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                  OverflowBar(
                    alignment: MainAxisAlignment.center,
                    spacing: 12,
                    overflowSpacing: 8,
                    overflowAlignment: OverflowBarAlignment.center,
                    children: [
                      FilledButton.tonal(
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(120, 48),
                          foregroundColor: Theme.of(context)
                              .colorScheme
                              .onSurface,
                          backgroundColor: Theme.of(context)
                              .colorScheme
                              .surfaceContainerLow,
                        ),
                        onPressed: () => Navigator.pop(context, false),
                        child: Text(l.cancel),
                      ),
                      FilledButton(
                        key: const ValueKey('block-confirm'),
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(120, 48),
                          backgroundColor: block
                              ? blockingWarning(context)
                              : actions.fill,
                          foregroundColor: block
                              ? Colors.white
                              : actions.onFill,
                        ).withoutPressOverlay(),
                        onPressed: () => Navigator.pop(context, true),
                        child: Text(title),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
  if (!context.mounted ||
      accepted != true ||
      ModalRoute.isCurrentOf(context) != true ||
      !identical(entries, ref.read(demoBlocksProvider))) {
    return false;
  }
  return ref
      .read(demoBlocksProvider.notifier)
      .change(artist, block: block, scope: scope);
}

class ArtistBlockBanner extends ConsumerWidget {
  const ArtistBlockBanner({required this.artist, this.work = false, super.key});
  final Artist artist;
  final bool work;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = Theme.of(context).colorScheme, l = context.l10n;
    final actions = AppActionColors.of(context);
    return AppSurface.frosted(
      cornerRadius: 16,
      child: Container(
        key: ValueKey(work ? 'block-work-banner' : 'block-artist-banner'),
        constraints: const BoxConstraints(minHeight: 48),
        padding: const EdgeInsets.only(left: 12, right: 9),
        child: Row(
          children: [
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 6,
                          height: 6,
                          decoration: const BoxDecoration(
                            color: Color(0xfff6c453),
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            l.blockDemoTitle,
                            style: TextStyle(
                              color: c.onSurface,
                              fontSize: 11,
                              height: 16 / 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      work ? l.blockDemoWorkHint : l.blockDemoArtistHint,
                      style: TextStyle(
                        color: c.onSurfaceVariant,
                        fontSize: 9,
                        height: 13 / 9,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 5),
            TextButton(
              key: const ValueKey('block-banner-remove'),
              style: TextButton.styleFrom(
                padding: EdgeInsets.zero,
                minimumSize: const Size(48, 48),
              ),
              onPressed: () =>
                  confirmDemoBlock(context, ref, artist, block: false),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: actions.soft,
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Text(
                  l.contentMuteRemove,
                  style: TextStyle(
                    fontSize: 11,
                    height: 16 / 11,
                    fontWeight: FontWeight.w500,
                    color: actions.onSoft,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
