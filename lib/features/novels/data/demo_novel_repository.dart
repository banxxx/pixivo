import '../../../core/config/demo_ranking.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/network/cancellation_signal.dart';
import '../../../core/pagination/page_cursor.dart';
import '../../../core/pagination/page_result.dart';
import '../../artworks/data/demo_global_tag_editor.dart';
import '../../artworks/domain/artist.dart';
import '../../artworks/domain/bookmark_detail.dart';
import '../../artworks/domain/bookmark_tag.dart';
import '../../artworks/domain/bookmark_visibility.dart';
import '../domain/novel.dart';
import '../domain/novel_repository.dart';
import 'novel_text_parser.dart';

final class DemoNovelRepository implements NovelRepository {
  DemoNovelRepository({this.sampleTags = false}) {
    if (!sampleTags) return;
    const samples = [
      ['银月', '短篇'],
      ['月光'],
      ['银月', '月光'],
    ];
    for (final (i, tags) in samples.indexed) {
      _saved[_novels[i].id] = BookmarkDetail(
        isBookmarked: true,
        visibility: BookmarkVisibility.public,
        tags: tags,
      );
    }
  }
  final _saved = <String, BookmarkDetail>{};
  late final tagEditor = DemoGlobalTagEditor(_saved);
  bool _watching = false;
  final bool sampleTags;
  late final _novels = [
    for (var i = 0; i < (sampleTags ? 12 : 5); i++)
      Novel(
        id: '${810001 + i}',
        title: const [
          '风从书页间经过',
          '雨停后的车站',
          '沿着河流回家',
          '灯火未眠',
          '留给明天的信',
          '河岸的钟声',
          '纸月亮',
          '静夜来信',
          '春日列车',
          '没有地图的海',
          '藏在书里的街道',
          '终点的灯',
        ][i],
        createdAt: sampleTags ? DateTime.utc(2026, 11, 21 + i) : null,
        bookmarkCount: sampleTags
            ? const [
                24000,
                19200,
                16800,
                14100,
                11000,
                9804,
                8621,
                14012,
                6021,
                5894,
                4302,
                3201,
              ][i]
            : null,
        cover: sampleTags
            ? Uri.parse(
                'asset:///assets/demo/${const ['night', 'silver', 'lace', 'window', 'twins', 'pumpkin'][i % 6]}.webp',
              )
            : null,
        author: const Artist(id: '810100', name: '纸间旅人'),
        caption: '这是一篇为本地阅读器编写的合成小说。故事中的人物和地点均为虚构。',
        tags: ['日常', if (i.isEven) '旅途' else '短篇'],
        textLength: sampleTags
            ? const [
                12000,
                14000,
                11000,
                13000,
                10000,
                12000,
                14000,
                11000,
                15000,
                13000,
                11000,
                12000,
              ][i]
            : 3000 + i * 200,
        isBookmarked: false,
        seriesId: '810200',
        seriesTitle: '沿途的故事',
      ),
  ];
  void _check(CancellationSignal? signal) => signal?.throwIfCancelled();
  Novel _copy(Novel n) => Novel(
    id: n.id,
    title: n.title,
    author: n.author,
    caption: n.caption,
    tags: n.tags,
    textLength: n.textLength,
    cover: n.cover,
    bookmarkCount: n.bookmarkCount,
    seriesId: n.seriesId,
    seriesTitle: n.seriesTitle,
    isBookmarked: _saved[n.id]?.isBookmarked ?? false,
    createdAt: n.createdAt,
  );
  List<Novel> get samples => _novels.map(_copy).toList();
  @override
  Future<PageResult<Novel>> fetch(
    NovelQuery query, {
    PageCursor? cursor,
    CancellationSignal? cancellation,
  }) async {
    _check(cancellation);
    if (cursor != null &&
        (cursor is! _DemoCursor || cursor.identity != query)) {
      throw const AppFailure(AppFailureKind.invalidData);
    }
    var values = samples;
    if (sampleTags && query.kind == NovelFeedKind.ranking) {
      values = demoRanking(values, query.ranking.name, query.date);
    }
    if (query.kind == NovelFeedKind.artist) {
      values = values.where((n) => n.author.id == query.userId).toList();
    }
    // No synthetic follows are registered by this standalone repository.
    if (query.kind == NovelFeedKind.following) values = [];
    if (query.kind == NovelFeedKind.search) {
      final word = query.word.trim();
      if (word.isEmpty || word.length > 1000) {
        throw const AppFailure(AppFailureKind.invalidData);
      }
      values = values
          .where(
            (n) => switch (query.target) {
              NovelSearchTarget.partialMatchForTags => n.tags.any(
                (tag) => tag.contains(word),
              ),
              NovelSearchTarget.exactMatchForTags => n.tags.contains(word),
              NovelSearchTarget.text => _bodyText(n).contains(word),
              NovelSearchTarget.keyword =>
                n.title.contains(word) ||
                    n.caption.contains(word) ||
                    n.tags.any((tag) => tag.contains(word)),
            },
          )
          .toList();
    }
    if (query.kind == NovelFeedKind.bookmarks) {
      values = values
          .where(
            (n) =>
                _saved[n.id]?.isBookmarked == true &&
                _saved[n.id]?.visibility == query.visibility &&
                (query.tag == null || _saved[n.id]!.tags.contains(query.tag)),
          )
          .toList();
    }
    if (sampleTags && query.kind == NovelFeedKind.search) {
      return PageResult(
        items: query.oldestFirst ? values : values.reversed.toList(),
      );
    }
    if (query.oldestFirst) values = values.reversed.toList();
    if (sampleTags && query.kind == NovelFeedKind.ranking) {
      return PageResult(items: values);
    }
    final offset = (cursor as _DemoCursor?)?.offset ?? 0;
    return PageResult(
      items: values.skip(offset).take(3).toList(),
      nextCursor: offset + 3 < values.length
          ? _DemoCursor(offset + 3, query)
          : null,
    );
  }

  @override
  Future<Novel> detail(String id, {CancellationSignal? cancellation}) async {
    _check(cancellation);
    final n = _novels.where((n) => n.id == id).firstOrNull;
    if (n == null) throw const AppFailure(AppFailureKind.notFound);
    return _copy(n);
  }

  static final _prose = List.generate(
    22,
    (i) =>
        '第${i + 1}段。窗外的树影缓缓移动，远处传来列车轻轻驶过的声音。她把一路看见的风景写进本子，想在归来时讲给朋友听。每个平常的日子，都有值得记住的一束光。',
  ).join('\n\n');
  String _body(Novel n) =>
      '[chapter:出发]\n${n.title}\n\n$_prose\n[newpage][chapter:途中]\n[[rb:旅人 > たびびと]]继续向前。\n[pixivimage:810300]\n[uploadedimage:1]\n[[jumpuri:Pixiv 帮助 > https://www.pixiv.help/]]\n[newpage][chapter:归来]\n终于回到了熟悉的街道。\n[jump:1]';

  // Index the same visible text the reader renders, not parser markup or URLs.
  final _textIndex = <String, String>{};
  String _bodyText(Novel n) => _textIndex.putIfAbsent(
    n.id,
    () => NovelTextParser()
        .parse(n.id, _body(n))
        .blocks
        .map((b) => b.text)
        .join('\n'),
  );

  @override
  Future<NovelDocument> document(
    String id, {
    CancellationSignal? cancellation,
  }) async {
    final n = await detail(id, cancellation: cancellation);
    final index = _novels.indexWhere((value) => value.id == id);
    return NovelTextParser().parse(
      id,
      _body(n),
      previous: index == 0
          ? null
          : NovelNeighbor(
              id: _novels[index - 1].id,
              title: _novels[index - 1].title,
              viewable: true,
            ),
      next: index == _novels.length - 1
          ? null
          : NovelNeighbor(
              id: _novels[index + 1].id,
              title: _novels[index + 1].title,
              viewable: true,
            ),
    );
  }

  @override
  Future<NovelSeriesResult> series(
    String id, {
    PageCursor? cursor,
    CancellationSignal? cancellation,
  }) async {
    _check(cancellation);
    if (id != '810200') throw const AppFailure(AppFailureKind.notFound);
    if (cursor != null && (cursor is! _DemoCursor || cursor.identity != id)) {
      throw const AppFailure(AppFailureKind.invalidData);
    }
    final offset = (cursor as _DemoCursor?)?.offset ?? 0;
    return NovelSeriesResult(
      NovelSeries(
        id: id,
        title: '沿途的故事',
        caption: sampleTags ? '十二个虚构的旅途片段，写给在路上的人。' : '五个虚构的旅途片段。',
        count: _novels.length,
        watching: _watching,
        firstNovelId: '810001',
        latestNovelId: _novels.last.id,
      ),
      PageResult(
        items: sampleTags ? samples : samples.skip(offset).take(3).toList(),
        nextCursor: !sampleTags && offset == 0 ? _DemoCursor(3, id) : null,
      ),
    );
  }

  @override
  Future<PageResult<NovelSeries>> watchlist({
    PageCursor? cursor,
    CancellationSignal? cancellation,
  }) async {
    _check(cancellation);
    return PageResult(
      items: _watching ? [(await series('810200')).series] : [],
    );
  }

  @override
  Future<void> setWatching(
    String id,
    bool value, {
    CancellationSignal? cancellation,
  }) async {
    await series(id, cancellation: cancellation);
    _watching = value;
  }

  @override
  Future<BookmarkDetail> bookmarkDetail(
    String id, {
    CancellationSignal? cancellation,
  }) async {
    await detail(id, cancellation: cancellation);
    return _saved[id] ??
        BookmarkDetail(isBookmarked: false, suggestedTags: ['日常', '旅途']);
  }

  @override
  Future<void> bookmark(
    String id,
    bool value, {
    BookmarkVisibility visibility = BookmarkVisibility.public,
    List<String> tags = const [],
    CancellationSignal? cancellation,
  }) async {
    await detail(id, cancellation: cancellation);
    if (tags.length > 10 ||
        tags.any((tag) => tag.isEmpty || RegExp(r'\s').hasMatch(tag))) {
      throw const AppFailure(AppFailureKind.invalidData);
    }
    _saved[id] = BookmarkDetail(
      isBookmarked: value,
      visibility: value ? visibility : null,
      tags: value ? tags.toSet().toList() : [],
    );
  }

  @override
  Future<PageResult<BookmarkTag>> bookmarkTags(
    String userId,
    BookmarkVisibility visibility, {
    PageCursor? cursor,
    CancellationSignal? cancellation,
  }) async {
    _check(cancellation);
    final counts = <String, int>{};
    for (final value in _saved.values.where(
      (value) => value.isBookmarked && value.visibility == visibility,
    )) {
      for (final tag in value.tags) {
        counts[tag] = (counts[tag] ?? 0) + 1;
      }
    }
    return PageResult(
      items: counts.entries
          .map((entry) => BookmarkTag(name: entry.key, count: entry.value))
          .toList(),
    );
  }
}

final class _DemoCursor implements PageCursor {
  const _DemoCursor(this.offset, this.identity);
  final int offset;
  final Object identity;
  @override
  bool operator ==(Object other) =>
      other is _DemoCursor &&
      offset == other.offset &&
      identity == other.identity;
  @override
  int get hashCode => Object.hash(offset, identity);
}
