import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../core/errors/app_failure.dart';
import '../../../shared/widgets/app_glyph.dart';
import '../../../shared/widgets/page_header.dart';

class ArtistFailureMessage extends StatelessWidget {
  const ArtistFailureMessage({
    required this.error,
    required this.onRetry,
    this.title,
    this.retryLabel,
    this.placement = MessagePlacement.page,
    super.key,
  });

  final Object error;
  final VoidCallback onRetry;
  final String? title;
  final String? retryLabel;
  final MessagePlacement placement;

  @override
  Widget build(BuildContext context) {
    final kind = error is AppFailure ? (error as AppFailure).kind : null;
    if (kind == AppFailureKind.authenticationRequired) {
      return PageMessage(
        title: context.l10n.artistFailureMessageTitle,
        placement: placement,
        glyph: AppGlyph.loginOutline,
        action: TextButton(
          onPressed: () => context.push('/settings/account'),
          child: Text(context.l10n.artistFailureMessageChild),
        ),
      );
    }
    final message = switch (kind) {
      AppFailureKind.notFound => context.l10n.artistFailureMessageBuild,
      AppFailureKind.permissionDenied =>
        context.l10n.artistFailureMessageBuild2,
      AppFailureKind.rateLimited => context.l10n.artistFailureMessageBuild3,
      _ => title ?? context.l10n.artistLoadFailed,
    };
    return PageMessage(
      title: context.l10n.authorizationRejection(error) ?? message,
      placement: placement,
      glyph: kind == AppFailureKind.permissionDenied
          ? AppGlyph.lockKeyhole
          : AppGlyph.circleAlert,
      action: TextButton(
        onPressed: onRetry,
        child: Text(retryLabel ?? context.l10n.retry),
      ),
    );
  }
}
