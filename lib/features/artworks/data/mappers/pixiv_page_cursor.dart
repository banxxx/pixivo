import '../../../../core/errors/app_failure.dart';
import '../../../../core/pagination/page_cursor.dart';
import '../../../../core/pagination/page_parameters.dart';
import '../../domain/feed_query.dart';
import '../pixiv_artwork_queries.dart';

/// Data-layer cursor. UI code passes it back through the PageCursor interface.
final class PixivPageCursor implements PageCursor {
  const PixivPageCursor._({
    required this.uri,
    required this.query,
    required this.accountScope,
    required this.accountEpoch,
  });

  factory PixivPageCursor.fromNextUrl(
    Object nextUrl, {
    required FeedQuery query,
    required String accountScope,
    required int accountEpoch,
    Set<String> allowedApiHosts = const {'app-api.pixiv.net'},
  }) {
    final uri = nextUrl is String ? Uri.tryParse(nextUrl) : null;
    if (uri == null ||
        uri.scheme != 'https' ||
        !allowedApiHosts.contains(uri.host) ||
        uri.port != 443 ||
        uri.userInfo.isNotEmpty ||
        uri.hasFragment ||
        uri.path != endpointForFeed(query).path ||
        accountScope.isEmpty ||
        accountEpoch < 0) {
      throw const AppFailure(AppFailureKind.invalidData);
    }
    if (query is BookmarksFeedQuery &&
        query.tag == null &&
        ((uri.queryParametersAll['tag']?.length ?? 0) > 1 ||
            (uri.queryParameters['tag']?.isNotEmpty ?? false))) {
      throw const AppFailure(AppFailureKind.invalidData);
    }
    checkPageParameters(uri, parametersForFeed(query));
    return PixivPageCursor._(
      uri: uri,
      query: query,
      accountScope: accountScope,
      accountEpoch: accountEpoch,
    );
  }

  final Uri uri;
  final FeedQuery query;
  final String accountScope;
  final int accountEpoch;

  void ensureMatches({
    required FeedQuery query,
    required String accountScope,
    required int accountEpoch,
  }) {
    if (this.query != query ||
        this.accountScope != accountScope ||
        this.accountEpoch != accountEpoch) {
      throw const AppFailure(AppFailureKind.invalidData);
    }
  }

  @override
  bool operator ==(Object other) =>
      other is PixivPageCursor &&
      uri == other.uri &&
      query == other.query &&
      accountScope == other.accountScope &&
      accountEpoch == other.accountEpoch;

  @override
  int get hashCode => Object.hash(uri, query, accountScope, accountEpoch);

  @override
  String toString() => 'PixivPageCursor';
}
