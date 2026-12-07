import '../../../core/errors/app_failure.dart';
import '../../../core/pagination/page_result.dart';
import '../../artworks/data/dto/artwork_dto.dart';
import '../../artworks/data/mappers/artwork_mapper.dart';
import '../../artworks/domain/artist.dart';
import '../../artworks/domain/artwork.dart';
import '../domain/artist_detail.dart';
import '../domain/artist_link_actions.dart';
import '../domain/artist_preview.dart';
import '../domain/artist_query.dart';
import 'artist_page_cursor.dart';

final class ArtistMapper {
  ArtistMapper({
    Set<String> allowedImageHosts = const {'i.pximg.net'},
    Set<String> allowedApiHosts = const {'app-api.pixiv.net'},
    ArtworkMapper? artworkMapper,
  }) : _allowedImageHosts = Set.unmodifiable(allowedImageHosts),
       _allowedApiHosts = Set.unmodifiable(allowedApiHosts),
       _artworkMapper =
           artworkMapper ??
           ArtworkMapper(
             allowedImageHosts: allowedImageHosts,
             allowedApiHosts: allowedApiHosts,
           );

  final Set<String> _allowedImageHosts;
  final Set<String> _allowedApiHosts;
  final ArtworkMapper _artworkMapper;

  ArtistDetail mapDetailResponse(Object? response) {
    final envelope = _envelope(response);
    final user = envelope['user'];
    if (user is! Map<String, dynamic>) {
      throw const AppFailure(AppFailureKind.invalidData);
    }
    final rawProfile = envelope['profile'];
    final profile = rawProfile is Map<String, dynamic>
        ? rawProfile
        : const <String, dynamic>{};
    return ArtistDetail(
      artist: _artist(user),
      description: user['comment'] is String ? user['comment'] as String : '',
      backgroundImageUrl: _imageUri(profile['background_image_url']),
      illustrationCount: _count(profile['total_illusts']),
      mangaCount: _count(profile['total_manga']),
      novelCount: _count(profile['total_novels']),
      webpage: _publicLink(profile['webpage']),
      socialUrl: _publicLink(profile['twitter_url']),
      region: _publicField(profile, envelope['profile_publicity'], 'region'),
      job: _publicField(profile, envelope['profile_publicity'], 'job'),
      birthday: _publicField(
        profile,
        envelope['profile_publicity'],
        'birth_day',
      ),
      followingCount: _count(profile['total_follow_users']),
      myPixivCount: _count(profile['total_mypixiv_users']),
      publicBookmarkCount: _count(profile['total_illust_bookmarks_public']),
      followerCount: _count(profile['total_follower']),
      accountName:
          user['account'] is String &&
              (user['account'] as String).trim().isNotEmpty
          ? (user['account'] as String).trim()
          : null,
    );
  }

  PageResult<ArtistPreview> mapListResponse(
    Object? response, {
    required ArtistQuery query,
    required String accountScope,
    required int accountEpoch,
  }) {
    final envelope = _envelope(response);
    final rawItems = envelope['user_previews'];
    if (rawItems is! List) {
      throw const AppFailure(AppFailureKind.invalidData);
    }
    final items = <String, ArtistPreview>{};
    for (final item in rawItems) {
      if (item is! Map<String, dynamic>) continue;
      final user = item['user'];
      if (user is! Map<String, dynamic>) continue;
      try {
        final artist = _artist(user);
        items.putIfAbsent(
          artist.id!,
          () => ArtistPreview(
            artist: artist,
            accountName:
                user['account'] is String &&
                    (user['account'] as String).trim().isNotEmpty
                ? (user['account'] as String).trim()
                : null,
            artworks: _previewArtworks(item['illusts']),
          ),
        );
      } on AppFailure catch (failure) {
        if (failure.kind != AppFailureKind.invalidData) rethrow;
      }
    }
    if (rawItems.isNotEmpty && items.isEmpty) {
      throw const AppFailure(AppFailureKind.invalidData);
    }
    final nextUrl = envelope['next_url'];
    return PageResult(
      items: items.values.toList(),
      nextCursor: nextUrl == null
          ? null
          : ArtistPageCursor.fromNextUrl(
              nextUrl,
              query: query,
              accountScope: accountScope,
              accountEpoch: accountEpoch,
              allowedApiHosts: _allowedApiHosts,
            ),
    );
  }

  String? _publicText(Object? value) =>
      value is String && value.trim().isNotEmpty ? value.trim() : null;
  Uri? _publicLink(Object? value) {
    final uri = value is String ? Uri.tryParse(value.trim()) : null;
    return uri != null && isPublicArtistLink(uri) ? uri : null;
  }

  String? _publicField(
    Map<String, dynamic> profile,
    Object? publicity,
    String key,
  ) {
    if (publicity is! Map || publicity[key] != 'public') return null;
    return _publicText(profile[key]);
  }

  Artist _artist(Map<String, dynamic> value) {
    final dto = ArtistDto.fromJson(value);
    if (dto.id == null) {
      throw const AppFailure(AppFailureKind.invalidData);
    }
    return Artist(
      id: dto.id,
      name: dto.name,
      avatarUrl: _imageUri(dto.profileImageUrls?.medium),
      isFollowed: dto.isFollowed,
    );
  }

  List<Artwork> _previewArtworks(Object? value) {
    if (value is! List) return const [];
    final result = <String, Artwork>{};
    for (final item in value) {
      if (item is! Map<String, dynamic>) continue;
      try {
        final artwork = _artworkMapper.mapArtwork(item);
        result.putIfAbsent(artwork.id, () => artwork);
      } on AppFailure catch (failure) {
        if (failure.kind != AppFailureKind.invalidData &&
            failure.kind != AppFailureKind.permissionDenied) {
          rethrow;
        }
      }
    }
    return result.values.toList();
  }

  Uri? _imageUri(Object? value) {
    final uri = value is String ? Uri.tryParse(value) : null;
    if (uri == null ||
        uri.scheme != 'https' ||
        !_allowedImageHosts.contains(uri.host) ||
        uri.port != 443 ||
        uri.userInfo.isNotEmpty ||
        uri.hasFragment ||
        uri.path.isEmpty) {
      return null;
    }
    return uri;
  }
}

Map<String, dynamic> _envelope(Object? response) {
  if (response is! Map<String, dynamic>) {
    throw const AppFailure(AppFailureKind.invalidData);
  }
  final error = response['error'];
  if (error != null && error != false) {
    throw const AppFailure(AppFailureKind.unknown);
  }
  return response;
}

int? _count(Object? value) => value is int && value >= 0 ? value : null;
