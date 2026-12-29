import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/widgets/app_glyph.dart';
import '../../discover/presentation/ranking_colors.dart';
import 'novel_list_cover.dart';
import '../application/novel_providers.dart';
import '../domain/novel.dart';

// The thumbnail opens the novel. The tag has its own 48px hit target.
double novelRecommendationHeight(BuildContext context, bool large) {
  final scale = MediaQuery.textScalerOf(context);
  final title = scale.scale(11) * 16 / 11 * (large ? 2 : 1);
  final author = scale.scale(9) * 14 / 9;
  final tag = (scale.scale(9) * 13 / 9 + 5).clamp(48.0, double.infinity);
  return 150 +
      5 +
      title.ceilToDouble() +
      2 +
      author.ceilToDouble() +
      tag.ceilToDouble();
}

String? novelRecommendationTag(Novel novel) =>
    novel.tags.where((value) => value.trim().isNotEmpty).firstOrNull;

class NovelDiscoveryHeading extends StatelessWidget {
  const NovelDiscoveryHeading({
    required this.above,
    required this.compact,
    required this.title,
    required this.name,
    required this.action,
    required this.onAction,
    this.extra,
    this.updating = false,
    super.key,
  });
  final Widget above;
  final bool compact;
  final String title, name, action;
  final VoidCallback onAction;
  final Widget? extra;
  final bool updating;
  @override
  Widget build(BuildContext context) {
    final heading = Container(
      key: ValueKey(name),
      constraints: const BoxConstraints(minHeight: 48),
      padding: const EdgeInsets.only(left: 16, right: 10),
      child: Row(
        children: [
          Expanded(
            child: IgnorePointer(
              child: Text(
                title,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          ?extra,
          TextButton(
            key: ValueKey('$name-action'),
            onPressed: updating ? null : onAction,
            style: TextButton.styleFrom(
              minimumSize: const Size(48, 48),
              padding: const EdgeInsets.symmetric(horizontal: 6),
              foregroundColor: rankingColors(context).primary,
              disabledForegroundColor: rankingColors(context).rankingMuted,
              textStyle: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(fontSize: 10, fontWeight: FontWeight.w400),
            ),
            child: Semantics(liveRegion: updating, child: Text(action)),
          ),
        ],
      ),
    );
    if (!compact) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [above, heading],
      );
    }

    // Keep the full 48px actions inside the stack. Only the empty space
    // at the right of the preceding content is shared with a button.
    return Stack(
      alignment: AlignmentDirectional.bottomStart,
      children: [
        Padding(padding: const EdgeInsets.only(bottom: 32), child: above),
        heading,
      ],
    );
  }
}

class NovelRecommendationCard extends ConsumerWidget {
  const NovelRecommendationCard({
    required this.novel,
    required this.large,
    super.key,
  });
  final Novel novel;
  final bool large;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ref.watch(novelGateProvider(novel)) != null) {
      return const SizedBox.shrink();
    }
    final l = context.l10n, colors = Theme.of(context).colorScheme;
    final tag = novelRecommendationTag(novel);
    return SizedBox(
      key: ValueKey('nd-card-${novel.id}'),
      width: large ? 160 : 112,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            key: ValueKey('nd-open-${novel.id}'),
            onTap: () {
              if (ref.read(novelGateProvider(novel)) == null) {
                context.push('/novels/${Uri.encodeComponent(novel.id)}');
              }
            },
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: SizedBox(
                    key: ValueKey('nd-cover-${novel.id}'),
                    width: large ? 160 : 112,
                    height: 150,
                    child: NovelListCover(
                      uri: novel.cover,
                      minDecodeWidth: 336,
                    ),
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  novel.title,
                  maxLines: large ? 2 : 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11,
                    height: 16 / 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  novel.author.name.isEmpty
                      ? l.unknownArtist
                      : novel.author.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 9,
                    height: 14 / 9,
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          if (tag != null)
            InkWell(
              key: ValueKey('nd-tag-${novel.id}'),
              onTap: () {
                if (ref.read(novelGateProvider(novel)) == null) {
                  context.push(
                    Uri(
                      path: '/tags',
                      queryParameters: {'name': tag, 'type': 'novel'},
                    ).toString(),
                  );
                }
              },
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
                child: Align(
                  widthFactor: 1,
                  alignment: const Alignment(-1, -.5),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 2.5,
                    ),
                    decoration: BoxDecoration(
                      color: colors.surfaceContainerLow,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      tag,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 9,
                        height: 13 / 9,
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class NovelRecommendationSkeleton extends StatelessWidget {
  const NovelRecommendationSkeleton({
    required this.large,
    required this.height,
    super.key,
  });
  final double height;
  final bool large;
  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: SizedBox(
      key: const ValueKey('nd-loading'),
      height: height,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        scrollDirection: Axis.horizontal,
        itemCount: 3,
        separatorBuilder: (_, _) => const SizedBox(width: 11),
        itemBuilder: (_, _) => SizedBox(
          width: large ? 160 : 112,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                height: 150,
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              for (final shape in [
                (80.0, 12.0, 4.0),
                (45.0, 9.0, 4.0),
                (33.0, 18.0, 9.0),
              ]) ...[
                const SizedBox(height: 8),
                Container(
                  width: shape.$1,
                  height: shape.$2,
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(shape.$3),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    ),
  );
}

class NovelDiscoveryMessage extends StatelessWidget {
  const NovelDiscoveryMessage({
    required this.name,
    required this.title,
    required this.action,
    required this.onAction,
    required this.height,
    this.detail,
    super.key,
  });
  final String name, title, action;
  final String? detail;
  final VoidCallback onAction;
  final double height;
  @override
  Widget build(BuildContext context) => SizedBox(
    key: ValueKey(name),
    height: height,
    child: Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppGlyphIcon(
              AppGlyph.circleAlert,
              size: 28,
              color: rankingColors(context).rankingMuted,
            ),
            const SizedBox(height: 10),
            Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12,
                height: 17 / 12,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            if (detail != null) ...[
              const SizedBox(height: 6),
              Text(
                detail!,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 10,
                  height: 1.4,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ],
            const SizedBox(height: 10),
            SizedBox(
              width: 160,
              child: FilledButton.tonal(
                key: ValueKey('$name-retry'),
                onPressed: onAction,
                style: FilledButton.styleFrom(
                  foregroundColor: Theme.of(context).colorScheme.onSurface,
                  backgroundColor: Theme.of(context)
                      .colorScheme
                      .surfaceContainerLow,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  textStyle: Theme.of(context).textTheme.labelLarge
                      ?.copyWith(fontSize: 14, fontWeight: FontWeight.w600),
                  minimumSize: const Size(160, 48),
                ),
                child: Text(action, textAlign: TextAlign.center),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
