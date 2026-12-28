import '../../artworks/domain/artist.dart';

enum CommentFilter { all, author, stamps }

/// Local presentation choices; no remote sort or translation is implied.
final class CommentDisplay {
  const CommentDisplay({
    this.filter = CommentFilter.all,
    this.onlyReplies = false,
    this.expandReplies = true,
    this.autoTranslate,
  });
  final CommentFilter filter;
  final bool onlyReplies, expandReplies;

  /// Null when this discussion has no local foreign-language samples.
  final bool? autoTranslate;

  CommentDisplay get defaults =>
      CommentDisplay(autoTranslate: autoTranslate == null ? null : true);

  CommentDisplay copyWith({
    CommentFilter? filter,
    bool? onlyReplies,
    bool? expandReplies,
    bool? autoTranslate,
  }) => CommentDisplay(
    filter: filter ?? this.filter,
    onlyReplies: onlyReplies ?? this.onlyReplies,
    expandReplies: expandReplies ?? this.expandReplies,
    autoTranslate: this.autoTranslate == null
        ? null
        : autoTranslate ?? this.autoTranslate,
  );
}

final class CommentWorkContext {
  const CommentWorkContext({
    required this.title,
    required this.author,
    this.thumbnail,
    this.createdAt,
    this.commentCount,
    this.textLength,
  });
  final String title;
  final Artist author;
  final Uri? thumbnail;
  final DateTime? createdAt;
  final int? commentCount;
  final int? textLength;
}

abstract interface class CommentActions {
  Future<void> copyText(String text);
}
