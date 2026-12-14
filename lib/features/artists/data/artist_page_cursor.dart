import '../../../core/errors/app_failure.dart';
import '../../../core/pagination/page_cursor.dart';
import '../../../core/pagination/page_parameters.dart';
import '../domain/artist_query.dart';
import 'pixiv_artist_queries.dart';

final class ArtistPageCursor implements PageCursor {
  const ArtistPageCursor._({
    required this.uri,
    required this.query,
    required this.accountScope,
    required this.accountEpoch,
  });

  factory ArtistPageCursor.fromNextUrl(
    Object nextUrl, {
    required ArtistQuery query,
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
        uri.path != endpointForArtists(query).path ||
        accountScope.isEmpty ||
        accountEpoch < 0) {
      throw const AppFailure(AppFailureKind.invalidData);
    }
    checkPageParameters(uri, parametersForArtists(query));
    return ArtistPageCursor._(
      uri: uri,
      query: query,
      accountScope: accountScope,
      accountEpoch: accountEpoch,
    );
  }

  final Uri uri;
  final ArtistQuery query;
  final String accountScope;
  final int accountEpoch;

  void ensureMatches({
    required ArtistQuery query,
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
      other is ArtistPageCursor &&
      uri == other.uri &&
      query == other.query &&
      accountScope == other.accountScope &&
      accountEpoch == other.accountEpoch;

  @override
  int get hashCode => Object.hash(uri, query, accountScope, accountEpoch);

  @override
  String toString() => 'ArtistPageCursor';
}
