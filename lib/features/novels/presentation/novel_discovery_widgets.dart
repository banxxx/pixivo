import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/widgets/app_image.dart';
import '../application/novel_providers.dart';
import '../domain/novel.dart';

class NovelDiscoveryHeading extends StatelessWidget {
  const NovelDiscoveryHeading({
    required this.title,
    required this.name,
    required this.action,
    required this.onAction,
    this.extra,
    super.key,
  });
  final String title, name, action;
  final VoidCallback onAction;
  final Widget? extra;
  @override
  Widget build(BuildContext context) => Container(
    key: ValueKey(name),
    constraints: const BoxConstraints(minHeight: 48),
    padding: const EdgeInsets.only(left: 16, right: 8),
    child: Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
          ),
        ),
        ?extra,
        TextButton(
          key: ValueKey('$name-action'),
          onPressed: onAction,
          child: Text(action, style: const TextStyle(fontSize: 10)),
        ),
      ],
    ),
  );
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
    final tag = novel.tags.firstOrNull;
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
                    child: AppImage(uri: novel.cover),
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
                const SizedBox(height: 5),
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
                  alignment: Alignment.centerLeft,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 2,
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
  const NovelRecommendationSkeleton({required this.large, super.key});
  final bool large;
  @override
  Widget build(BuildContext context) => Semantics(
    label: context.l10n.novelDiscoveryUpdating,
    child: SizedBox(
      key: const ValueKey('nd-loading'),
      height: large ? 304 : 242,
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
              const SizedBox(height: 10),
              Container(
                height: 12,
                width: 80,
                color: Theme.of(context).colorScheme.surfaceContainerLow,
              ),
              const SizedBox(height: 10),
              Container(
                height: 10,
                width: 45,
                color: Theme.of(context).colorScheme.surfaceContainerLow,
              ),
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
            const Icon(Icons.info_outline, size: 28, color: Color(0xFFA7ADB7)),
            const SizedBox(height: 10),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12),
            ),
            if (detail != null) ...[
              const SizedBox(height: 6),
              Text(
                detail!,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 10),
              ),
            ],
            const SizedBox(height: 10),
            SizedBox(
              width: 160,
              child: OutlinedButton(
                key: ValueKey('$name-retry'),
                onPressed: onAction,
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(160, 48),
                ),
                child: Text(
                  action,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 12),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
