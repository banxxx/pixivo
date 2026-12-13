import '../../artworks/domain/artist.dart';

const demoInlineSymbols = [
  '♡',
  '★',
  '♪',
  '☀',
  '☁',
  '✿',
  '☆',
  '♬',
  '♥',
  '☂',
  '☃',
  '❀',
];

final class Comment {
  const Comment({
    required this.id,
    required this.author,
    required this.text,
    this.createdAt,
    this.hasReplies = false,
    this.parentId,
    this.stamp,
  });

  final String id;
  final Artist author;
  final String text;
  final DateTime? createdAt;
  final bool hasReplies;
  final String? parentId;
  final CommentStamp? stamp;

  // Deleted/unavailable records can retain their ID while losing their body.
  bool get isUnavailable => text.isEmpty && stamp == null;
}

final class CommentStamp {
  const CommentStamp({required this.id, this.image});
  final String id;
  final Uri? image;
}

enum CommentResource { artwork, novel }

final class CommentQuery {
  const CommentQuery(
    this.artworkId, {
    this.parentId,
    this.resource = CommentResource.artwork,
  });
  const CommentQuery.novel(this.artworkId, {this.parentId})
    : resource = CommentResource.novel;
  final String artworkId;
  final String? parentId;
  final CommentResource resource;
  String get resourcePath =>
      resource == CommentResource.novel ? 'novels' : 'artworks';
  CommentQuery get root => CommentQuery(artworkId, resource: resource);

  @override
  bool operator ==(Object other) =>
      other is CommentQuery &&
      artworkId == other.artworkId &&
      resource == other.resource &&
      parentId == other.parentId;

  @override
  int get hashCode => Object.hash(artworkId, parentId, resource);

  @override
  String toString() => 'CommentQuery';
}

final class CommentDraft {
  const CommentDraft({this.text = '', this.stampId});
  final String text;
  final String? stampId;

  bool get isValid =>
      (text.trim().isNotEmpty && stampId == null) ||
      (text.trim().isEmpty && stampId != null && stampId!.isNotEmpty);

  bool matches(Comment comment) => stampId != null
      ? comment.stamp?.id == stampId
      : comment.stamp == null && comment.text == text.trim();

  @override
  String toString() => 'CommentDraft';
}
