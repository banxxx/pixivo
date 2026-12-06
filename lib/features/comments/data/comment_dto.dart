import '../../../core/errors/app_failure.dart';
import '../../artworks/domain/artist.dart';
import '../domain/comment.dart';

/// Transport fields stay here; unknown optional fields never become UI text.
final class CommentDto {
  CommentDto._(this.value);
  factory CommentDto.fromJson(Map<String, dynamic> value) {
    if (commentId(value['id']) == null) {
      throw const AppFailure(AppFailureKind.invalidData);
    }
    return CommentDto._(value);
  }
  final Map<String, dynamic> value;

  Comment toDomain({required Set<String> imageHosts}) {
    final user = value['user'];
    final author = user is Map<String, dynamic> ? user : <String, dynamic>{};
    final profile = author['profile_image_urls'];
    final parent = value['parent_comment'];
    final rawStamp = value['stamp'];
    final stampId = rawStamp is Map<String, dynamic>
        ? commentId(rawStamp['stamp_id'])
        : null;
    final rawDate = value['date'];
    return Comment(
      id: commentId(value['id'])!,
      author: Artist(
        id: commentId(author['id']),
        name: author['name'] is String ? author['name'] as String : '',
        avatarUrl: commentImage(
          profile is Map ? profile['medium'] : null,
          imageHosts,
        ),
      ),
      text: value['comment'] is String ? value['comment'] as String : '',
      createdAt:
          rawDate is String && RegExp(r'(Z|[+-]\d{2}:\d{2})$').hasMatch(rawDate)
          ? DateTime.tryParse(rawDate)?.toUtc()
          : null,
      hasReplies: value['has_replies'] == true,
      parentId: parent is Map ? commentId(parent['id']) : null,
      stamp: stampId == null
          ? null
          : CommentStamp(
              id: stampId,
              image: commentImage(rawStamp['stamp_url'], imageHosts),
            ),
    );
  }
}

String? commentId(Object? value) {
  if (value is int && value > 0) return value.toString();
  if (value is String && RegExp(r'^[1-9]\d*$').hasMatch(value)) return value;
  return null;
}

Uri? commentImage(Object? value, Set<String> hosts) {
  final uri = value is String ? Uri.tryParse(value) : null;
  if (uri == null ||
      uri.scheme != 'https' ||
      uri.port != 443 ||
      !hosts.contains(uri.host) ||
      uri.userInfo.isNotEmpty ||
      uri.hasFragment ||
      uri.path.isEmpty) {
    return null;
  }
  return uri;
}
