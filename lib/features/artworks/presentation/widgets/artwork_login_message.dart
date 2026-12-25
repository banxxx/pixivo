import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../../shared/theme/app_press.dart';
import '../../../../core/errors/app_failure.dart';
import '../../../auth/application/auth_providers.dart';
import '../../../auth/application/auth_state.dart';

bool requiresArtworkLogin(Object? error) =>
    error is AppFailure && error.kind == AppFailureKind.authenticationRequired;

class ArtworkLoginMessage extends ConsumerWidget {
  const ArtworkLoginMessage({this.foregroundColor, super.key});

  final Color? foregroundColor;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final expired = ref.watch(
      authStateProvider.select(
        (state) => state.phase == AuthPhase.requiresLogin,
      ),
    );
    final theme = Theme.of(context);
    return Semantics(
      liveRegion: true,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.person_outline, color: foregroundColor, size: 34),
              const SizedBox(height: 16),
              Text(
                expired
                    ? context.l10n.artworkLoginMessageChildren
                    : context.l10n.artworkLoginMessageChildren2,
                textAlign: TextAlign.center,
                style: theme.textTheme.titleMedium?.copyWith(
                  color: foregroundColor,
                ),
              ),
              const SizedBox(height: 12),
              TextButton(
                onPressed: () => context.push('/settings/account'),
                style: TextButton.styleFrom(
                  foregroundColor: foregroundColor,
                  minimumSize: const Size(120, 48),
                ).withoutPressOverlay(),
                child: Text(
                  expired
                      ? context.l10n.artworkLoginMessageChild
                      : context.l10n.artistFailureMessageChild,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
