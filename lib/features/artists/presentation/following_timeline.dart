import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/widgets/app_image.dart';
import '../../../shared/widgets/app_glyph.dart';
import '../../../shared/widgets/page_header.dart';
import '../../../app/theme/app_theme.dart';
import '../../artworks/domain/artist.dart';
import '../../artworks/domain/artwork.dart';
import '../../artworks/presentation/widgets/artwork_image.dart';
import '../../content_control/application/content_control_providers.dart';
import '../../novels/application/novel_providers.dart';
import '../../novels/domain/novel.dart';
import '../application/artist_browse_state.dart';
import '../application/artist_list_controller.dart';
import '../domain/artist_query.dart';
import 'artist_avatar.dart';
import 'artist_failure_message.dart';
import 'artist_follow_button.dart';

String followingDateLabel(BuildContext context, DateTime? value, DateTime now) {
  if (value == null) return context.l10n.followingDateUnknown;
  final local = value.toLocal(), today = now.toLocal();
  final day = DateTime(local.year, local.month, local.day),
      current = DateTime(today.year, today.month, today.day);
  if (day == current) return context.l10n.followingToday;
  if (day == DateTime(current.year, current.month, current.day - 1)) {
    return context.l10n.followingYesterday;
  }
  return MaterialLocalizations.of(context).formatMediumDate(local);
}

class _FollowingDate extends ConsumerWidget {
  const _FollowingDate({
    required this.value,
    required this.previous,
    required this.first,
  });
  final DateTime? value, previous;
  final bool first;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = ref.watch(followingClockProvider)();
    final label = followingDateLabel(context, value, now);
    if (!first && label == followingDateLabel(context, previous, now)) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 4),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10,
          height: 1.6,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

class FollowingArtworkEntry extends ConsumerWidget {
  const FollowingArtworkEntry({
    required this.artwork,
    this.previous,
    super.key,
  });
  final Artwork artwork;
  final Artwork? previous;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final gated = ref.watch(artworkContentGateProvider(artwork)) != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _FollowingDate(
          value: artwork.createdAt,
          previous: previous?.createdAt,
          first: previous == null,
        ),
        FollowingTimelineTile(
          key: ValueKey('following-work-${artwork.id}'),
          artist: artwork.artist,
          title: gated ? context.l10n.novelWidgetsTitle : artwork.title,
          date: artwork.createdAt,
          glyph: artwork.kind == ArtworkKind.manga
              ? AppGlyph.layoutGrid
              : AppGlyph.commentBrush,
          kind: artwork.kind == ArtworkKind.manga
              ? context.l10n.manga
              : context.l10n.illustrations,
          route: '/artworks/${Uri.encodeComponent(artwork.id)}',
          thumbnail: ArtworkImage(
            artwork: artwork,
            fit: BoxFit.cover,
            compactPlaceholder: true,
          ),
        ),
      ],
    );
  }
}

class FollowingNovelEntry extends ConsumerWidget {
  const FollowingNovelEntry({required this.novel, this.previous, super.key});
  final Novel novel;
  final Novel? previous;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final gated = ref.watch(novelGateProvider(novel)) != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _FollowingDate(
          value: novel.createdAt,
          previous: previous?.createdAt,
          first: previous == null,
        ),
        FollowingTimelineTile(
          key: ValueKey('following-novel-${novel.id}'),
          artist: novel.author,
          title: gated ? context.l10n.novelWidgetsTitle : novel.title,
          date: novel.createdAt,
          glyph: AppGlyph.book,
          kind: context.l10n.novels,
          route: '/novels/${Uri.encodeComponent(novel.id)}',
          thumbnail: gated || novel.cover == null
              ? const Center(child: AppGlyphIcon(AppGlyph.book, size: 16))
              : AppImage(uri: novel.cover, fit: BoxFit.cover),
        ),
      ],
    );
  }
}

class FollowingTimelineTile extends StatelessWidget {
  const FollowingTimelineTile({
    required this.artist,
    required this.title,
    required this.date,
    required this.kind,
    required this.glyph,
    required this.route,
    required this.thumbnail,
    super.key,
  });
  final Artist artist;
  final String title, kind, route;
  final AppGlyph glyph;
  final DateTime? date;
  final Widget thumbnail;
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme,
        large = MediaQuery.textScalerOf(context).scale(11) > 16;
    final time = date == null
        ? context.l10n.followingTimeUnknown
        : MaterialLocalizations.of(context)
              .formatTimeOfDay(TimeOfDay.fromDateTime(date!.toLocal()));
    void open() => context.push(route);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 20, 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Tooltip(
            message: context.l10n.artistPageTitle,
            child: InkWell(
              key: ValueKey('following-author-$route'),
              onTap: artist.id == null
                  ? null
                  : () => context.push(
                      '/artists/${Uri.encodeComponent(artist.id!)}',
                    ),
              child: SizedBox(
                width: 48,
                height: 48,
                child: Center(child: ArtistAvatar(artist: artist, size: 40)),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: InkWell(
              onTap: open,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (large) ...[
                      Text(
                        artist.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      Text(
                        time,
                        style: TextStyle(
                          fontSize: 9,
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ] else
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              artist.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12,
                                height: 1.5,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            time,
                            style: TextStyle(
                              fontSize: 9,
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        AppGlyphIcon(
                          glyph,
                          size: 12,
                          color: switch (glyph) {
                            AppGlyph.book =>
                              colors.brightness == Brightness.dark
                                  ? const Color(0xFFFFD57A)
                                  : const Color(0xFF986715),
                            AppGlyph.layoutGrid =>
                              colors.brightness == Brightness.dark
                                  ? const Color(0xFFB69BFF)
                                  : const Color(0xFF7959C7),
                            _ => AppActionColors.of(context).onSoft,
                          },
                        ),
                        const SizedBox(width: 7),
                        Expanded(
                          child: Text(
                            '$kind · $title',
                            maxLines: large ? 3 : 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 10,
                              height: 1.4,
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          InkWell(
            key: ValueKey('following-thumbnail-$route'),
            onTap: open,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: SizedBox(width: 48, height: 48, child: thumbnail),
            ),
          ),
        ],
      ),
    );
  }
}

class FollowingRecommendations extends ConsumerWidget {
  const FollowingRecommendations({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    const query = ArtistQuery.recommended();
    final state = ref.watch(artistListProvider(query)),
        controller = ref.read(artistListProvider(query).notifier),
        l = context.l10n;
    final colors = Theme.of(context).colorScheme;
    return Padding(
      key: const ValueKey('following-recommendations'),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  l.recommendedArtists,
                  style: TextStyle(
                    fontSize: 11,
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ),
              TextButton(
                style: TextButton.styleFrom(
                  padding: EdgeInsets.zero,
                  alignment: Alignment.centerRight,
                  foregroundColor: AppActionColors.of(context).onSoft,
                ),
                onPressed: () => context.push('/artists/recommended'),
                child: Text(
                  l.followingMoreArtists,
                  style: const TextStyle(fontSize: 10),
                ),
              ),
            ],
          ),
          if (state.isInitialLoading)
            const LinearProgressIndicator()
          else if (state.initialError != null)
            ArtistFailureMessage(
              placement: MessagePlacement.section,
              error: state.initialError!,
              onRetry: controller.refresh,
            )
          else if (state.items.isEmpty)
            Text(l.artistListPageTitle4, style: const TextStyle(fontSize: 11))
          else
            LayoutBuilder(
              builder: (context, constraints) {
                final scaled = MediaQuery.textScalerOf(context).scale(10);
                // Reserve an independent 48 px action without squeezing names
                // into the avatar or reducing the author's tap target.
                final width = ((constraints.maxWidth - 16) / 3).clamp(
                  96 + scaled * 4.8,
                  double.infinity,
                );
                return SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (final (index, item)
                          in state.items.take(3).indexed) ...[
                        if (index != 0) const SizedBox(width: 8),
                        Material(
                          color: colors.surfaceContainerLow,
                          borderRadius: BorderRadius.circular(12),
                          clipBehavior: Clip.antiAlias,
                          child: SizedBox(
                            width: width,
                            child: Row(
                              children: [
                                Expanded(
                                  child: InkWell(
                                    key: ValueKey(
                                      'following-recommendation-${item.artist.id}',
                                    ),
                                    onTap: item.artist.id == null
                                        ? null
                                        : () => context.push(
                                            '/artists/${Uri.encodeComponent(item.artist.id!)}',
                                          ),
                                    child: Container(
                                      constraints: const BoxConstraints(
                                        minHeight: 54,
                                      ),
                                      padding: const EdgeInsets.only(
                                        left: 8,
                                        top: 6,
                                        bottom: 6,
                                      ),
                                      child: Row(
                                        children: [
                                          ArtistAvatar(
                                            artist: item.artist,
                                            size: 28,
                                          ),
                                          const SizedBox(width: 6),
                                          Expanded(
                                            child: Column(
                                              mainAxisSize: MainAxisSize.min,
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  item.artist.name.isEmpty
                                                      ? l.unknownArtist
                                                      : item.artist.name,
                                                  maxLines: 2,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: const TextStyle(
                                                    fontSize: 10,
                                                    height: 1.4,
                                                  ),
                                                ),
                                                if (item
                                                        .accountName
                                                        ?.isNotEmpty ==
                                                    true)
                                                  Text(
                                                    '@${item.accountName}',
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: TextStyle(
                                                      fontSize: 9,
                                                      height: 1.4,
                                                      color: colors
                                                          .onSurfaceVariant,
                                                    ),
                                                  ),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                                ArtistFollowButton(
                                  artist: item.artist,
                                  iconOnly: true,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                );
              },
            ),
        ],
      ),
    );
  }
}
