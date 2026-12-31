import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../../shared/widgets/app_glyph.dart';
import '../../../../shared/widgets/page_header.dart';
import '../../../../core/errors/app_failure.dart';
import '../../../auth/application/auth_providers.dart';
import '../../../auth/application/auth_state.dart';

bool requiresArtworkLogin(Object? error) =>
    error is AppFailure && error.kind == AppFailureKind.authenticationRequired;

class ArtworkLoginMessage extends ConsumerWidget {
  const ArtworkLoginMessage({
    this.foregroundColor,
    this.signedOutTitle,
    this.placement = MessagePlacement.page,
    super.key,
  });

  final Color? foregroundColor;
  final String? signedOutTitle;
  final MessagePlacement placement;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final expired = ref.watch(
      authStateProvider.select(
        (state) => state.phase == AuthPhase.requiresLogin,
      ),
    );
    final l = context.l10n;
    return Semantics(
      liveRegion: true,
      child: PageMessage(
        placement: placement,
        foregroundColor: foregroundColor,
        glyph: expired ? AppGlyph.lockKeyhole : AppGlyph.loginOutline,
        title: expired
            ? l.artworkLoginMessageChildren
            : signedOutTitle ?? l.artworkLoginMessageChildren2,
        action: TextButton(
          onPressed: () => context.push('/settings/account'),
          child: Text(
            expired ? l.artworkLoginMessageChild : l.artistFailureMessageChild,
          ),
        ),
      ),
    );
  }
}
