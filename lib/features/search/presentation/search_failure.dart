import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/network/rate_limit.dart';
import '../../../core/network/rate_limit_clock.dart';
import '../../../shared/widgets/app_glyph.dart';
import '../../../shared/widgets/page_header.dart';
import '../../../shared/widgets/rate_limit_state.dart';
import '../../artworks/presentation/widgets/artwork_login_message.dart';

// Anchor a relative delay once for this response, including across list rebuilds.
final _waits = Provider((ref) => Expando<AppFailure>());

AppFailure _anchor(WidgetRef ref, AppFailure failure) {
  if (failure.retryNotBefore != null || failure.retryAfter == null) {
    return failure;
  }
  final waits = ref.read(_waits);
  return waits[failure] ??= RateLimitGate(now: ref.read(rateLimitClockProvider))
      .record(failure);
}

bool searchRetryBlocked(WidgetRef ref, Object? error) {
  if (error is! AppFailure) return false;
  return switch (error.kind) {
    AppFailureKind.authenticationRequired ||
    AppFailureKind.permissionDenied ||
    AppFailureKind.notFound => true,
    AppFailureKind.rateLimited => RateLimitStatus(
      _anchor(ref, error),
      ref.read(rateLimitClockProvider)(),
    ).waiting,
    _ => false,
  };
}

/// Keep failures in their own result or suggestion region.
class SearchFailure extends ConsumerWidget {
  const SearchFailure({
    required this.error,
    required this.onRetry,
    required this.title,
    this.placement = MessagePlacement.page,
    this.retryLabel,
    this.retryKey,
    this.loginTitle,
    super.key,
  });

  final Object error;
  final VoidCallback onRetry;
  final String title;
  final String? loginTitle, retryLabel;
  final Key? retryKey;
  final MessagePlacement placement;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    if (requiresArtworkLogin(error)) {
      return ArtworkLoginMessage(
        placement: placement,
        signedOutTitle: loginTitle ?? l.failureSignIn,
      );
    }
    final failure = error;
    final kind = failure is AppFailure ? failure.kind : null;
    final label =
        l.authorizationRejection(failure) ??
        switch (kind) {
          AppFailureKind.permissionDenied => l.mangaLabelsMangaFailureLabel,
          AppFailureKind.notFound => l.mangaLabelsMangaFailureLabel2,
          AppFailureKind.serviceUnavailable =>
            l.commentLabelsCommentFailureLabel7,
          AppFailureKind.timeout => l.serviceNovelTimeoutTitle,
          _ => title,
        };
    final denied =
        kind == AppFailureKind.permissionDenied ||
        kind == AppFailureKind.notFound;
    Widget message(
      String text,
      AppGlyph glyph, {
      String? button,
      bool waiting = false,
    }) => Semantics(
      liveRegion: true,
      child: PageMessage(
        placement: placement,
        title: text,
        glyph: glyph,
        action: button == null
            ? null
            : TextButton(
                key: retryKey,
                style: waiting
                    ? TextButton.styleFrom(
                        disabledForegroundColor: Theme.of(context)
                            .colorScheme
                            .onSurfaceVariant,
                      )
                    : null,
                onPressed: waiting ? null : onRetry,
                child: Text(button, textAlign: TextAlign.center),
              ),
      ),
    );
    if (failure is AppFailure && failure.kind == AppFailureKind.rateLimited) {
      return RateLimitBuilder(
        failure: _anchor(ref, failure),
        builder: (context, status) => message(
          status.ready ? l.rateLimitReadyTitle : l.rateLimitWaitingTitle,
          AppGlyph.timer,
          button: status.waiting
              ? status.seconds == null
                    ? l.rateLimitLongWait
                    : l.rateLimitSeconds(status.seconds!)
              : l.rateLimitRetry,
          waiting: status.waiting,
        ),
      );
    }
    return message(
      label,
      denied ? AppGlyph.lockKeyhole : AppGlyph.circleAlert,
      button: denied ? null : retryLabel ?? l.retry,
    );
  }
}
