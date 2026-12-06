import '../../artworks/domain/artist.dart';

final class ArtistDetail {
  const ArtistDetail({
    required this.artist,
    this.description = '',
    this.backgroundImageUrl,
    this.illustrationCount,
    this.mangaCount,
    this.followingCount,
    this.myPixivCount,
    this.publicBookmarkCount,
    this.followerCount,
    this.accountName,
  });

  final Artist artist;
  final String description;
  final Uri? backgroundImageUrl;
  final int? illustrationCount;
  final int? mangaCount;
  final int? followingCount;
  final int? myPixivCount;
  final int? publicBookmarkCount;
  final int? followerCount;
  final String? accountName;
}
