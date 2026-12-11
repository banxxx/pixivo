import '../../artworks/domain/artist.dart';
import '../../artworks/domain/bookmark_visibility.dart';

final class Novel {
  Novel({
    required this.id,
    required this.title,
    this.author = const Artist(),
    this.caption = '',
    this.cover,
    List<String> tags = const [],
    this.seriesId,
    this.seriesTitle,
    this.textLength,
    this.bookmarkCount,
    this.isBookmarked,
    this.visible = true,
    this.isMuted = false,
    this.xRestrict = 0,
    this.aiType = 0,
    DateTime? createdAt,
  }) : tags = List.unmodifiable(tags),
       createdAt = createdAt?.toUtc();
  final String id, title, caption;
  final Artist author;
  final Uri? cover;
  final List<String> tags;
  final String? seriesId, seriesTitle;
  final int? textLength, bookmarkCount;
  final bool? isBookmarked;
  final bool visible, isMuted;
  final int xRestrict, aiType;
  final DateTime? createdAt;
}

enum NovelFeedKind {
  recommended,
  search,
  ranking,
  bookmarks,
  artist,
  following,
}

enum NovelSearchTarget { partialMatchForTags, exactMatchForTags, text, keyword }

enum NovelRanking { day, week, month, weekRookie }

String novelRankingRouteValue(NovelRanking ranking) => switch (ranking) {
  NovelRanking.day => 'day',
  NovelRanking.week => 'week',
  NovelRanking.month => 'month',
  NovelRanking.weekRookie => 'week_rookie',
};

NovelRanking novelRankingFromRouteValue(String? value) => switch (value) {
  'week' => NovelRanking.week,
  'month' => NovelRanking.month,
  'week_rookie' => NovelRanking.weekRookie,
  _ => NovelRanking.day,
};

final class NovelQuery {
  const NovelQuery({
    this.kind = NovelFeedKind.recommended,
    this.word = '',
    this.target = NovelSearchTarget.partialMatchForTags,
    this.oldestFirst = false,
    this.ranking = NovelRanking.day,
    this.date,
    this.visibility = BookmarkVisibility.public,
    this.tag,
    this.userId,
  });
  final NovelFeedKind kind;
  final String word;
  final NovelSearchTarget target;
  final bool oldestFirst;
  final NovelRanking ranking;
  final String? date, tag, userId;
  final BookmarkVisibility visibility;
  @override
  bool operator ==(Object other) =>
      other is NovelQuery &&
      kind == other.kind &&
      word == other.word &&
      target == other.target &&
      oldestFirst == other.oldestFirst &&
      ranking == other.ranking &&
      date == other.date &&
      visibility == other.visibility &&
      tag == other.tag &&
      userId == other.userId;
  @override
  int get hashCode => Object.hash(
    kind,
    word,
    target,
    oldestFirst,
    ranking,
    date,
    visibility,
    tag,
    userId,
  );
  @override
  String toString() => 'NovelQuery';
}

final class NovelSeries {
  const NovelSeries({
    required this.id,
    required this.title,
    this.caption = '',
    this.count,
    this.watching,
    this.latestNovelId,
    this.firstNovelId,
    this.masked = false,
  });
  final String id, title, caption;
  final int? count;
  final bool? watching;
  final String? latestNovelId, firstNovelId;
  final bool masked;
}

enum NovelBlockKind {
  text,
  heading,
  pageBreak,
  link,
  ruby,
  artwork,
  missingImage,
  jump,
}

/// Offsets are UTF-16 positions in the original body, independent of typography.
final class NovelBlock {
  const NovelBlock({
    required this.kind,
    required this.text,
    required this.offset,
    this.uri,
    this.targetId,
    this.targetPage,
  });
  final NovelBlockKind kind;
  final String text;
  final int offset;
  final Uri? uri;
  final String? targetId;
  final int? targetPage;
}

final class NovelNeighbor {
  const NovelNeighbor({
    required this.id,
    required this.title,
    required this.viewable,
  });
  final String id, title;
  final bool viewable;
}

final class NovelDocument {
  NovelDocument({
    required this.id,
    required List<NovelBlock> blocks,
    required this.length,
    required this.fingerprint,
    this.previous,
    this.next,
  }) : blocks = List.unmodifiable(blocks);
  final String id, fingerprint;
  final List<NovelBlock> blocks;
  final int length;
  final NovelNeighbor? previous, next;
  int blockAt(int offset) {
    var low = 0, high = blocks.length;
    while (low < high) {
      final middle = (low + high) ~/ 2;
      if (blocks[middle].offset <= offset) {
        low = middle + 1;
      } else {
        high = middle;
      }
    }
    return (low - 1).clamp(0, blocks.length - 1);
  }
}
