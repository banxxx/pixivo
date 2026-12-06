import '../../../core/network/cancellation_signal.dart';
import '../../../core/pagination/page_cursor.dart';
import '../../../core/pagination/page_result.dart';

enum SpotlightCategory { all, manga }

final class SpotlightArticle {
  const SpotlightArticle({
    required this.id,
    required this.title,
    required this.url,
    this.thumbnail,
    this.publishedAt,
    this.category = '',
    this.body,
    this.relatedArtworkIds = const [],
  });
  final String id, title, category;
  final Uri url;
  final Uri? thumbnail;
  final DateTime? publishedAt;
  final String? body;
  final List<String> relatedArtworkIds;
}

Uri? spotlightArticleUri(String value) {
  final uri = Uri.tryParse(value);
  return uri != null &&
          uri.scheme == 'https' &&
          uri.host == 'www.pixivision.net' &&
          uri.port == 443 &&
          uri.userInfo.isEmpty &&
          !uri.hasQuery &&
          !uri.hasFragment &&
          RegExp(r'^/(?:zh|zh-tw|en|ja|ko)/a/[1-9]\d*/?$').hasMatch(uri.path)
      ? uri
      : null;
}

abstract interface class SpotlightRepository {
  Future<PageResult<SpotlightArticle>> fetch(
    SpotlightCategory category, {
    PageCursor? cursor,
    CancellationSignal? cancellation,
  });
}
