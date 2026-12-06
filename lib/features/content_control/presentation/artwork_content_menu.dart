import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../artworks/application/artwork_account_scope.dart';
import '../../artworks/domain/artwork.dart';
import '../application/content_control_providers.dart';
import '../application/official_content_actions_provider.dart';
import '../domain/content_controls.dart';

class ArtworkContentMenu extends ConsumerWidget {
  const ArtworkContentMenu({required this.artwork, super.key});
  final Artwork artwork;
  @override
  Widget build(BuildContext context, WidgetRef ref) => PopupMenuButton<String>(
    tooltip: context.l10n.artworkContentMenuTooltip,
    icon: const Icon(Icons.more_horiz),
    onSelected: (value) => _select(context, ref, value),
    itemBuilder: (_) => [
      PopupMenuItem(
        value: 'artwork',
        child: Text(context.l10n.artworkContentMenuChild),
      ),
      if (artwork.artist.id != null)
        PopupMenuItem(
          value: 'artist',
          child: Text(context.l10n.artworkContentMenuChild2),
        ),
      if (artwork.tags.isNotEmpty)
        PopupMenuItem(
          value: 'tag',
          child: Text(context.l10n.artworkContentMenuChild3),
        ),
      PopupMenuItem(
        value: 'report',
        enabled: RegExp(r'^[1-9]\d*$').hasMatch(artwork.id),
        child: Text(context.l10n.artworkContentMenuChild4),
      ),
    ],
  );

  Future<void> _select(
    BuildContext context,
    WidgetRef ref,
    String value,
  ) async {
    final container = ProviderScope.containerOf(context, listen: false);
    final scope = ref.read(artworkAccountScopeProvider);
    if (value == 'report') {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(context.l10n.artworkContentMenuTitle),
          content: Text(context.l10n.artworkContentMenuContent),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(context.l10n.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(context.l10n.artworkContentMenuChild5),
            ),
          ],
        ),
      );
      if (!context.mounted ||
          confirmed != true ||
          scope != ref.read(artworkAccountScopeProvider)) {
        return;
      }
      try {
        final opened = await ref
            .read(officialContentActionsProvider)
            .openArtworkForReport(artwork.id);
        if (context.mounted && scope == ref.read(artworkAccountScopeProvider)) {
          _message(
            context,
            opened
                ? context.l10n.artworkContentMenuSelect
                : context.l10n.artworkContentMenuSelect2,
          );
        }
      } catch (_) {
        if (context.mounted && scope == ref.read(artworkAccountScopeProvider)) {
          _message(context, context.l10n.artworkContentMenuSelect3);
        }
      }
      return;
    }
    HiddenContentRule? rule;
    if (value == 'artwork') {
      rule = HiddenContentRule(
        kind: HiddenContentKind.artwork,
        value: artwork.id,
        label: artwork.title,
      );
    }
    if (value == 'artist' && artwork.artist.id != null) {
      rule = HiddenContentRule(
        kind: HiddenContentKind.artist,
        value: artwork.artist.id!,
        label: artwork.artist.name,
      );
    }
    if (value == 'tag') {
      final tag = await showModalBottomSheet<String>(
        context: context,
        isScrollControlled: true,
        builder: (context) => SafeArea(
          child: SizedBox(
            height: MediaQuery.sizeOf(context).height * .5,
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Text(
                  context.l10n.artworkContentMenuChildren,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                for (final tag in artwork.tags)
                  ListTile(
                    title: Text(tag.name),
                    onTap: () => Navigator.pop(context, tag.name),
                  ),
              ],
            ),
          ),
        ),
      );
      if (tag != null) {
        rule = HiddenContentRule(kind: HiddenContentKind.tag, value: tag);
      }
    }
    if (!context.mounted ||
        rule == null ||
        scope != ref.read(artworkAccountScopeProvider)) {
      return;
    }
    final savedRule = rule;
    final saved = await ref
        .read(contentControlsProvider.notifier)
        .addRule(savedRule);
    if (!context.mounted || scope != ref.read(artworkAccountScopeProvider)) {
      return;
    }
    final messenger = ScaffoldMessenger.of(context);
    messenger.removeCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          saved
              ? context.l10n.artworkContentMenuContent2
              : context.l10n.artworkContentMenuContent3,
        ),
        action: saved
            ? SnackBarAction(
                label: context.l10n.artworkContentMenuLabel,
                onPressed: () async {
                  if (scope == container.read(artworkAccountScopeProvider)) {
                    await container
                        .read(contentControlsProvider.notifier)
                        .removeRule(savedRule);
                  }
                },
              )
            : null,
      ),
    );
  }
}

void _message(BuildContext context, String message) =>
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
