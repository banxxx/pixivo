import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../core/errors/app_failure.dart';
import '../../../shared/widgets/page_header.dart';

class ArtistFailureMessage extends StatelessWidget {
  const ArtistFailureMessage({
    required this.error,
    required this.onRetry,
    this.title,
    super.key,
  });

  final Object error;
  final VoidCallback onRetry;
  final String? title;

  @override
  Widget build(BuildContext context) {
    final kind = error is AppFailure ? (error as AppFailure).kind : null;
    if (kind == AppFailureKind.authenticationRequired) {
      return PageMessage(
        title: context.l10n.artistFailureMessageTitle,
        icon: Icons.person_outline,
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
      title: message,
      icon: Icons.person_outline,
      action: TextButton(onPressed: onRetry, child: Text(context.l10n.retry)),
    );
  }
}
