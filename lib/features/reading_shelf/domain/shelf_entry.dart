import '../../manga/domain/manga_reading.dart';
import '../../manga/domain/manga_repository.dart';
import '../../novels/domain/novel.dart';
import '../../novels/domain/novel_reading.dart';

enum ShelfTab { local, manga, novels }

enum ShelfKind { mangaLocal, novelLocal, mangaWatch, novelWatch }

enum ShelfOrder { source, updated, read }

typedef ShelfKey = ({ShelfKind kind, String id});

class ShelfFilter {
  const ShelfFilter({this.unreadOnly = false, this.order = ShelfOrder.source});
  final bool unreadOnly;
  final ShelfOrder order;
}

class ShelfEntry {
  const ShelfEntry({
    required this.key,
    this.mangaProgress,
    this.novelProgress,
    this.mangaWatch,
    this.novelSeries,
  });
  final ShelfKey key;
  final MangaReadingProgress? mangaProgress;
  final NovelProgress? novelProgress;
  final MangaWatchEntry? mangaWatch;
  final NovelSeries? novelSeries;
  bool get local =>
      key.kind == ShelfKind.mangaLocal || key.kind == ShelfKind.novelLocal;
  String get title =>
      mangaWatch?.title ??
      novelSeries?.title ??
      mangaProgress?.artwork.title ??
      novelProgress!.novel.title;
  DateTime? get readAt => mangaProgress?.updatedAt ?? novelProgress?.updatedAt;
  DateTime? get updatedAt => mangaWatch?.updatedAt;
  bool? get unread {
    final latest = mangaWatch?.latestArtworkId ?? novelSeries?.latestNovelId;
    final last = mangaProgress?.artwork.id ?? novelProgress?.novel.id;
    if (latest == null || last == null) return null;
    return latest != last ||
        !(mangaProgress?.completed ?? novelProgress!.completed);
  }

  ShelfEntry withProgress({
    MangaReadingProgress? manga,
    NovelProgress? novel,
  }) => ShelfEntry(
    key: key,
    mangaWatch: mangaWatch,
    novelSeries: novelSeries,
    mangaProgress: manga,
    novelProgress: novel,
  );
}
