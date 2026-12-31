import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../core/errors/app_failure.dart';
import '../../../shared/widgets/app_glyph.dart';
import '../../../shared/widgets/page_header.dart';
import 'comment_labels.dart';

/// Keep the work header, filters and composer outside the scrollable status.
class ArtworkCommentStatus extends StatelessWidget {
  const ArtworkCommentStatus({
    required this.error,
    required this.reply,
    required this.hasCount,
    required this.canWrite,
    required this.onRefresh,
    super.key,
  });

  final AppFailure? error;
  final bool reply, hasCount, canWrite;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final failure = error;
    final title = reply
        ? l.commentPreviewEmpty
        : hasCount
        ? l.artworkCommentsUnavailable
        : l.ncEmptyTitle;
    Widget body(double height) => failure != null
        ? ArtworkCommentFailure(
            error: failure,
            reply: reply,
            onRetry: onRefresh,
            placement: height < 300
                ? MessagePlacement.section
                : MessagePlacement.page,
          )
        : PageMessage(
            glyph: AppGlyph.commentMessage,
            title: title,
            message: !reply && canWrite && !hasCount
                ? l.artworkCommentsEmptyHint
                : null,
          );
    return RefreshIndicator(
      onRefresh: onRefresh,
      child: LayoutBuilder(
        builder: (context, box) => SingleChildScrollView(
          key: const ValueKey('comments-list'),
          physics: const AlwaysScrollableScrollPhysics(),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: box.maxHeight),
            child: body(box.maxHeight),
          ),
        ),
      ),
    );
  }
}

class ArtworkCommentFailure extends StatelessWidget {
  const ArtworkCommentFailure({
    required this.error,
    required this.reply,
    required this.onRetry,
    this.placement = MessagePlacement.page,
    super.key,
  });
  final AppFailure error;
  final bool reply;
  final VoidCallback onRetry;
  final MessagePlacement placement;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final page =
        placement == MessagePlacement.page ||
        placement == MessagePlacement.section;
    final login = error.kind == AppFailureKind.authenticationRequired;
    final denied =
        error.kind == AppFailureKind.permissionDenied ||
        error.kind == AppFailureKind.notFound;
    final detail = commentFailureLabel(error);
    final append = placement == MessagePlacement.footer;
    return Semantics(
      liveRegion: true,
      child: PageMessage(
        placement: placement,
        glyph: login
            ? AppGlyph.loginOutline
            : denied
            ? AppGlyph.lockKeyhole
            : page
            ? AppGlyph.commentMessage
            : AppGlyph.circleAlert,
        title: page ? (reply ? l.artworkReplyFailure : l.ncErrorTitle) : detail,
        message: page ? detail : null,
        action: denied
            ? null
            : TextButton(
                key: append ? const ValueKey('comment-load-more') : null,
                onPressed: login
                    ? () => context.push('/settings/account')
                    : onRetry,
                child: Text(
                  login
                      ? l.commentsPageChild10
                      : append
                      ? (reply ? l.retryLoadMore : l.commentsPageChild3)
                      : l.commentsPageChild,
                  key: append
                      ? const ValueKey('comment-load-more-label')
                      : null,
                  semanticsLabel: append && !login ? l.retryLoadMore : null,
                  textAlign: TextAlign.center,
                ),
              ),
      ),
    );
  }
}
