import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../core/errors/app_failure.dart';
import '../../core/network/rate_limit.dart';
import '../../core/network/rate_limit_clock.dart';
import 'app_glyph.dart';
import 'page_header.dart';
import 'rate_limit_state.dart';

/// An initial read may be retried, require sign-in, or have no recovery.
/// Readers with a dedicated status design keep their own layout.
typedef ReadingIssue = ({
  AppGlyph glyph,
  String message,
  String? label,
  VoidCallback? action,
});

// Preserve a relative delay across scrolling, refresh gestures and rebuilds.
final _deadlines = Provider((ref) => Expando<AppFailure>());

AppFailure _anchored(WidgetRef ref, AppFailure failure) {
  if (failure.retryNotBefore != null || failure.retryAfter == null) {
    return failure;
  }
  final waits = ref.read(_deadlines);
  return waits[failure] ??= RateLimitGate(now: ref.read(rateLimitClockProvider))
      .record(failure);
}

bool readingRetryBlocked(WidgetRef ref, Object? error) {
  if (error is! AppFailure) return false;
  return switch (error.kind) {
    AppFailureKind.permissionDenied ||
    AppFailureKind.notFound ||
    AppFailureKind.authenticationRequired => true,
    AppFailureKind.rateLimited => RateLimitStatus(
      _anchored(ref, error),
      ref.read(rateLimitClockProvider)(),
    ).waiting,
    _ => false,
  };
}

void readingLogin(BuildContext context, String next) {
  context.push(Uri(path: '/login', queryParameters: {'next': next}).toString());
}

class ReadingRecovery extends ConsumerWidget {
  const ReadingRecovery({
    required this.error,
    this.title,
    this.placement = MessagePlacement.page,
    this.actionKey,
    this.retryLabel,
    required this.onRetry,
    this.onLogin,
    this.builder,
    super.key,
  });
  final Object? error;
  final String? title, retryLabel;
  final MessagePlacement placement;
  final Key? actionKey;
  final VoidCallback onRetry;
  final VoidCallback? onLogin;
  final Widget Function(ReadingIssue)? builder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final failure = error is AppFailure ? error as AppFailure : null;
    Widget render(ReadingIssue issue) =>
        builder?.call(issue) ??
        PageMessage(
          glyph: issue.glyph,
          placement: placement,
          title: title ?? issue.message,
          message: title == null ? null : issue.message,
          action: issue.label == null
              ? null
              : TextButton(
                  key: actionKey,
                  style: issue.action == null
                      ? TextButton.styleFrom(
                          disabledForegroundColor: Theme.of(context)
                              .colorScheme
                              .onSurfaceVariant,
                        )
                      : null,
                  onPressed: issue.action,
                  child: Text(issue.label!, textAlign: TextAlign.center),
                ),
        );
    if (failure != null && failure.kind == AppFailureKind.rateLimited) {
      return RateLimitBuilder(
        failure: _anchored(ref, failure),
        builder: (_, status) => render((
          glyph: AppGlyph.timer,
          message: status.ready ? l.rateLimitReadyTitle : l.failureRateLimited,
          label: !status.waiting
              ? l.rateLimitReload
              : status.seconds == null
              ? l.rateLimitLongWait
              : l.rateLimitSeconds(status.seconds!),
          action: status.waiting ? null : onRetry,
        )),
      );
    }
    final kind = failure?.kind;
    final (glyph, message) = switch (kind) {
      AppFailureKind.authenticationRequired => (
        AppGlyph.loginOutline,
        l.failureSignIn,
      ),
      AppFailureKind.permissionDenied => (
        AppGlyph.lockKeyhole,
        l.mangaLabelsMangaFailureLabel,
      ),
      AppFailureKind.notFound => (
        AppGlyph.eyeOffOutline,
        l.mangaLabelsMangaFailureLabel2,
      ),
      AppFailureKind.network => (
        AppGlyph.wifiOff,
        l.commentLabelsCommentFailureLabel5,
      ),
      AppFailureKind.timeout => (AppGlyph.clock3, l.accountPageFailureMessage7),
      AppFailureKind.serviceUnavailable => (
        AppGlyph.cloudOff,
        l.accountPageFailureMessage11,
      ),
      AppFailureKind.invalidData => (
        AppGlyph.circleAlert,
        l.mangaLabelsMangaFailureLabel3,
      ),
      _ => (AppGlyph.circleAlert, l.failureOperation),
    };
    final unavailable =
        kind == AppFailureKind.permissionDenied ||
        kind == AppFailureKind.notFound;
    final login = kind == AppFailureKind.authenticationRequired;
    return render((
      glyph: glyph,
      message: l.authorizationRejection(failure) ?? message,
      label: unavailable
          ? null
          : login
          ? l.ugoiraPlayerPageChild6
          : retryLabel ?? l.rateLimitReload,
      action: unavailable
          ? null
          : login
          ? () {
              if (!context.mounted ||
                  ModalRoute.of(context)?.isCurrent != true) {
                return;
              }
              if (onLogin != null) {
                onLogin!();
              } else {
                context.push('/settings/account');
              }
            }
          : onRetry,
    ));
  }
}
