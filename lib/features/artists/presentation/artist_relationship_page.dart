import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/widgets/app_glyph.dart';
import '../../../shared/widgets/page_header.dart';
import '../../artworks/domain/bookmark_visibility.dart';
import '../../auth/application/auth_providers.dart';
import '../../search/presentation/search_artist_results.dart';
import '../application/artist_browse_state.dart';
import '../application/artist_list_controller.dart';
import '../application/artist_providers.dart';
import '../domain/artist_query.dart';
import 'artist_browse_chrome.dart';
import 'artist_list_page.dart';

enum _Relation { following, followers, friends }

class ArtistRelationshipPage extends ConsumerWidget {
  const ArtistRelationshipPage({required this.initialQuery, super.key});
  final ArtistQuery initialQuery;
  @override
  Widget build(BuildContext context, WidgetRef ref) => ArtistBrowseTheme(
    child: _RelationsBody(
      key: ValueKey((initialQuery, ref.watch(artistInteractionScopeProvider))),
      initialQuery: initialQuery,
    ),
  );
}

class _RelationsBody extends ConsumerStatefulWidget {
  const _RelationsBody({required this.initialQuery, super.key});
  final ArtistQuery initialQuery;
  @override
  ConsumerState<_RelationsBody> createState() => _RelationsBodyState();
}

class _RelationsBodyState extends ConsumerState<_RelationsBody> {
  late final String _id = switch (widget.initialQuery) {
    FollowingArtistsQuery(:final userId) => userId,
    FollowersQuery(:final userId) => userId,
    MyPixivQuery(:final userId) => userId,
    _ => throw ArgumentError('Relation query required'),
  };
  late _Relation _section = switch (widget.initialQuery) {
    FollowersQuery() => _Relation.followers,
    MyPixivQuery() => _Relation.friends,
    _ => _Relation.following,
  };
  late BookmarkVisibility _visibility =
      widget.initialQuery is FollowingArtistsQuery
      ? (widget.initialQuery as FollowingArtistsQuery).visibility
      : BookmarkVisibility.public;
  bool _mutualOnly = false;
  final _text = TextEditingController();
  String _filter = '';
  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n, colors = Theme.of(context).colorScheme;
    final query = switch (_section) {
      _Relation.following => ArtistQuery.following(
        userId: _id,
        visibility: _visibility,
      ),
      _Relation.followers => ArtistQuery.followers(_id),
      _Relation.friends => ArtistQuery.myPixiv(_id),
    };
    final own = _id == ref.watch(currentUserIdProvider);
    final mutual =
        _section == _Relation.friends ||
            (_section == _Relation.following &&
                _visibility == BookmarkVisibility.private)
        ? null
        : ref.watch(demoMutualProvider(_id));
    final unauthorized =
        _section == _Relation.following &&
        _visibility == BookmarkVisibility.private &&
        !own;
    final detail = ref.watch(artistDetailProvider(_id)).asData?.value;
    final source = unauthorized ? null : ref.watch(artistListProvider(query));
    String label(_Relation value) => switch (value) {
      _Relation.following => l.artistFollowButtonBuild6,
      _Relation.followers => l.followers,
      _Relation.friends => l.friends,
    };
    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ArtistBrowseHeader(
              key: const ValueKey('artist-relations-header'),
              title: l.artistRelations,
            ),
            ArtistSectionTabs<_Relation>(
              key: const ValueKey('artist-relations-tabs'),
              values: _Relation.values,
              selected: _section,
              label: label,
              count: (section) => switch (section) {
                _Relation.following
                    when _visibility == BookmarkVisibility.public =>
                  detail?.followingCount,
                _Relation.friends => detail?.myPixivCount,
                _ => null,
              },
              keyFor: (v) => 'artist-relation-${v.name}',
              onChanged: (value) => setState(() => _section = value),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
              child: TextField(
                style: TextStyle(
                  fontSize: 12,
                  height: 1.5,
                  color: colors.onSurface,
                ),
                key: const ValueKey('artist-relation-search'),
                controller: _text,
                onChanged: (value) => setState(() => _filter = value),
                decoration: InputDecoration(
                  hintText: l.artistSearchRelations,
                  isDense: true,
                  hintStyle: TextStyle(
                    fontSize: 10,
                    height: 1.4,
                    color: colors.onSurfaceVariant,
                  ),
                  prefixIconConstraints: const BoxConstraints(
                    minWidth: 36,
                    minHeight: 40,
                  ),
                  prefixIcon: SizedBox(
                    width: 36,
                    child: Center(
                      widthFactor: 1,
                      heightFactor: 1,
                      child: AppGlyphIcon(
                        AppGlyph.search,
                        size: 14,
                        color: colors.outline,
                      ),
                    ),
                  ),
                  suffixIcon: _text.text.isEmpty
                      ? null
                      : IconButton(
                          tooltip: l.clear,
                          onPressed: () {
                            _text.clear();
                            setState(() => _filter = '');
                          },
                          icon: const AppGlyphIcon(AppGlyph.close, size: 14),
                        ),
                  filled: true,
                  fillColor: colors.surfaceContainerHighest,
                  border: OutlineInputBorder(
                    borderSide: BorderSide.none,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 11,
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  Icon(Icons.sort, size: 13, color: colors.onSurfaceVariant),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      l.artistRelationSource,
                      style: TextStyle(
                        fontSize: 10,
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ),
                  if (mutual != null)
                    TextButton(
                      key: const ValueKey('artist-mutual-demo'),
                      onPressed: () =>
                          setState(() => _mutualOnly = !_mutualOnly),
                      child: Text(
                        '${_mutualOnly ? "✓ " : ""}${l.sampleMutual} ${mutual.length}',
                        style: const TextStyle(fontSize: 11),
                      ),
                    ),
                  if (own && _section == _Relation.following)
                    ArtistVisibilityButton(
                      key: const ValueKey('artist-relation-visibility'),
                      value: _visibility,
                      onChanged: (value) => setState(() => _visibility = value),
                    )
                  else if (mutual == null)
                    Tooltip(
                      message: l.artistMutualUnavailable,
                      triggerMode: TooltipTriggerMode.longPress,
                      child: Container(
                        margin: const EdgeInsets.symmetric(vertical: 13),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: ShapeDecoration(
                          color: colors.surfaceContainerLow,
                          shape: const StadiumBorder(),
                        ),
                        child: Text(
                          l.artistMutual,
                          style: TextStyle(
                            fontSize: 9,
                            height: 1.4,
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Expanded(
              child: ArtistListView(
                query: query,
                localFilter: _filter,
                showDividers: false,
                restrictIds: _mutualOnly ? mutual : null,
                itemBuilder: (_, item) => SearchArtistRow(preview: item),
                emptyBuilder: (hasMore) {
                  final filtered =
                      _filter.trim().isNotEmpty ||
                      (_mutualOnly && mutual != null) ||
                      hasMore;
                  return PageMessage(
                    placement: MessagePlacement.section,
                    glyph: filtered
                        ? AppGlyph.slidersHorizontal
                        : AppGlyph.userRound,
                    title: filtered
                        ? l.artistNoLoadedMatches
                        : l.artistListPageTitle4,
                  );
                },
                footer: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    l.artistRelationsSummary(
                      (source?.items.length ?? 0).toString(),
                      (_section == _Relation.following
                                  ? detail?.followingCount
                                  : _section == _Relation.followers
                                  ? detail?.followerCount
                                  : detail?.myPixivCount)
                              ?.toString() ??
                          '—',
                    ),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 10,
                      color: colors.onSurfaceVariant,
                    ),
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
