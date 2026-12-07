import '../features/comments/application/comment_view_providers.dart';
import '../features/comments/data/platform_comment_actions.dart';

final commentPlatformOverrides = [
  commentActionsProvider.overrideWith((ref) => PlatformCommentActions()),
];
