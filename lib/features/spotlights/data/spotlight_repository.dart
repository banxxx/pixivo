import '../../../core/errors/app_failure.dart';
import '../../../core/network/cancellation_signal.dart';
import '../../../core/network/pixiv_api_client.dart';
import '../../../core/network/pixiv_endpoint.dart';
import '../../../core/pagination/page_cursor.dart';
import '../../../core/pagination/page_result.dart';
import '../domain/spotlight.dart';

final class SpotlightCursor implements PageCursor {
  const SpotlightCursor(this.uri, this.category, this.scope, this.epoch);
  final Uri uri;
  final SpotlightCategory category;
  final String scope;
  final int epoch;
  @override
  bool operator ==(Object other) =>
      other is SpotlightCursor &&
      uri == other.uri &&
      category == other.category &&
      scope == other.scope &&
      epoch == other.epoch;
  @override
  int get hashCode => Object.hash(uri, category, scope, epoch);
}

class RemoteSpotlightRepository implements SpotlightRepository {
  RemoteSpotlightRepository(this.client);
  final PixivApiClient client;
  static const invalid = AppFailure(AppFailureKind.invalidData);
  @override
  Future<PageResult<SpotlightArticle>> fetch(
    SpotlightCategory category, {
    PageCursor? cursor,
    CancellationSignal? cancellation,
  }) async {
    final session = await client.acquireSession(cancellation: cancellation);
    if (cursor != null &&
        (cursor is! SpotlightCursor ||
            cursor.category != category ||
            cursor.scope != session.accountScope ||
            cursor.epoch != session.accountEpoch)) {
      throw invalid;
    }
    final raw = await client.get(
      PixivEndpoint.spotlightArticles,
      session: session,
      query: cursor == null
          ? {'category': category.name, 'filter': 'for_ios'}
          : const {},
      pageUri: (cursor as SpotlightCursor?)?.uri,
      cancellation: cancellation,
    );
    if (raw is! Map || raw['spotlight_articles'] is! List) throw invalid;
    final rows = raw['spotlight_articles'] as List,
        items = <SpotlightArticle>[];
    for (final row in rows) {
      try {
        items.add(parse(row));
      } catch (_) {}
    }
    if (rows.isNotEmpty && items.isEmpty) throw invalid;
    SpotlightCursor? next;
    if (raw['next_url'] != null) {
      final uri = raw['next_url'] is String
          ? Uri.tryParse(raw['next_url'] as String)
          : null;
      if (uri == null ||
          uri.scheme != 'https' ||
          uri.host != client.baseUri.host ||
          uri.port != 443 ||
          uri.userInfo.isNotEmpty ||
          uri.hasFragment ||
          uri.path != PixivEndpoint.spotlightArticles.path ||
          uri.queryParameters['category'] != category.name ||
          uri.queryParametersAll.values.any((v) => v.length != 1) ||
          (uri.queryParameters['filter'] != null &&
              uri.queryParameters['filter'] != 'for_ios')) {
        throw invalid;
      }
      next = SpotlightCursor(
        uri,
        category,
        session.accountScope,
        session.accountEpoch,
      );
    }
    return PageResult(items: items, nextCursor: next);
  }

  static SpotlightArticle parse(Object? raw) {
    if (raw is! Map) throw invalid;
    final id = raw['id'].toString(), title = raw['title'];
    final url = raw['article_url'] is String
        ? spotlightArticleUri(raw['article_url'] as String)
        : null;
    if (!RegExp(r'^[1-9]\d*$').hasMatch(id) ||
        title is! String ||
        title.trim().isEmpty ||
        url == null ||
        url.pathSegments.where((p) => p.isNotEmpty).last != id) {
      throw invalid;
    }
    final thumbnail = raw['thumbnail'] is String
        ? Uri.tryParse(raw['thumbnail'] as String)
        : null;
    final safeImage =
        thumbnail != null &&
            thumbnail.scheme == 'https' &&
            {'i.pximg.net', 's.pximg.net'}.contains(thumbnail.host) &&
            thumbnail.port == 443 &&
            thumbnail.userInfo.isEmpty &&
            !thumbnail.hasFragment
        ? thumbnail
        : null;
    return SpotlightArticle(
      id: id,
      title: title.trim(),
      url: url,
      thumbnail: safeImage,
      publishedAt: raw['publish_date'] is String
          ? DateTime.tryParse(raw['publish_date'] as String)
          : null,
      category: raw['subcategory_label'] is String
          ? raw['subcategory_label'] as String
          : '',
    );
  }
}

class DemoSpotlightRepository implements SpotlightRepository {
  static final articles = [
    SpotlightArticle(
      id: '910001',
      title: '从窗边望向远方',
      thumbnail: Uri.parse('asset:///assets/demo/window.webp'),
      url: Uri.https('www.pixivision.net', '/zh/a/910001'),
      category: '本地演示',
      body:
          '窗框将日常景色分成不同的片段。这里展示用于验证特辑阅读的原创合成文字。\n\n留意画面中的明暗与空间关系，再打开下方示例作品继续浏览。',
      relatedArtworkIds: const ['night'],
    ),
    SpotlightArticle(
      id: '910002',
      title: '纸页之间的小故事',
      thumbnail: Uri.parse('asset:///assets/demo/night.webp'),
      url: Uri.https('www.pixivision.net', '/zh/a/910002'),
      category: '本地演示',
      body: '漫画把一段时间放进连续画格。节奏可以由留白、视线和画面变化共同表达。本文仅供本地流程演示。',
    ),
  ];
  @override
  Future<PageResult<SpotlightArticle>> fetch(
    SpotlightCategory category, {
    PageCursor? cursor,
    CancellationSignal? cancellation,
  }) async {
    cancellation?.throwIfCancelled();
    return PageResult(
      items: category == SpotlightCategory.all ? articles : [articles.last],
    );
  }
}
