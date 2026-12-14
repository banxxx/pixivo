import '../../../../core/errors/app_failure.dart';
import '../../../../core/network/pixiv_endpoint.dart';
import '../../../../core/pagination/page_cursor.dart';
import '../../../../core/pagination/page_parameters.dart';
import '../../domain/bookmark_tags_query.dart';

final class BookmarkTagsCursor implements PageCursor {
  const BookmarkTagsCursor._({
    required this.uri,
    required this.query,
    required this.accountScope,
    required this.accountEpoch,
  });

  factory BookmarkTagsCursor.fromNextUrl(
    Object nextUrl, {
    required BookmarkTagsQuery query,
    required String accountScope,
    required int accountEpoch,
    required Set<String> allowedApiHosts,
  }) {
    final uri = nextUrl is String ? Uri.tryParse(nextUrl) : null;
    if (uri == null ||
        uri.scheme != 'https' ||
        !allowedApiHosts.contains(uri.host) ||
        uri.port != 443 ||
        uri.userInfo.isNotEmpty ||
        uri.hasFragment ||
        uri.path != PixivEndpoint.bookmarkTags.path ||
        accountScope.isEmpty ||
        accountEpoch < 0) {
      throw const AppFailure(AppFailureKind.invalidData);
    }
    checkPageParameters(uri, {
      'user_id': query.userId,
      'restrict': query.visibility.name,
    });
    return BookmarkTagsCursor._(
      uri: uri,
      query: query,
      accountScope: accountScope,
      accountEpoch: accountEpoch,
    );
  }

  final Uri uri;
  final BookmarkTagsQuery query;
  final String accountScope;
  final int accountEpoch;

  void ensureMatches({
    required BookmarkTagsQuery query,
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
      other is BookmarkTagsCursor &&
      uri == other.uri &&
      query == other.query &&
      accountScope == other.accountScope &&
      accountEpoch == other.accountEpoch;

  @override
  int get hashCode => Object.hash(uri, query, accountScope, accountEpoch);

  @override
  String toString() => 'BookmarkTagsCursor';
}
