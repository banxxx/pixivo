import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/theme/app_press.dart';
import '../../../shared/widgets/app_surface.dart';
import '../application/official_mute_provider.dart';
import '../application/blocking_scope.dart';
import '../domain/official_mute.dart';
import 'blocking_components.dart' show blockingWarning;
import 'blocking_dialogs.dart';

class ArtistMuteBanner extends ConsumerWidget {
  const ArtistMuteBanner({required this.entry, super.key});
  final OfficialMuteEntry entry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(officialMuteProvider);
    final scope = ref.watch(blockingScopeProvider);
    final l = context.l10n, colors = Theme.of(context).colorScheme;
    final busy = state.isLoading || state.isSaving;
    final verify = state.needsVerification;
    final dark = colors.brightness == Brightness.dark;
    return AppSurface.frosted(
      key: const ValueKey('artist-mute-banner'),
      cornerRadius: 16,
      child: Padding(
        padding: const EdgeInsets.only(left: 12, right: 8),
        child: Row(
          children: [
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        DecoratedBox(
                          decoration: BoxDecoration(
                            color: blockingWarning(context),
                            shape: BoxShape.circle,
                          ),
                          child: const SizedBox.square(dimension: 6),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            l.contentMuteBannerTitle,
                            style: TextStyle(
                              fontSize: 11,
                              height: 16 / 11,
                              color: colors.onSurface,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      l.contentMuteBannerNote,
                      style: TextStyle(
                        fontSize: 9,
                        height: 13 / 9,
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                    if (verify || state.failure != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        verify
                            ? l.blockingManagementPageTitle3
                            : l.blockingManagementPageContent8,
                        style: TextStyle(
                          fontSize: 10,
                          height: 1.4,
                          color: colors.error,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(width: 8),
            TextButton(
              key: ValueKey(
                verify ? 'artist-mute-verify' : 'artist-mute-remove',
              ),
              style: TextButton.styleFrom(
                minimumSize: const Size(48, 48),
                padding: EdgeInsets.zero,
                foregroundColor: dark
                    ? const Color(0xFFFF9AA1)
                    : const Color(0xFFC92A2A),
              ).withoutPressOverlay(),
              onPressed: busy
                  ? null
                  : () {
                      if (!context.mounted ||
                          scope != ref.read(blockingScopeProvider)) {
                        return;
                      }
                      if (verify) {
                        ScaffoldMessenger.of(context).hideCurrentSnackBar();
                        ref.read(officialMuteProvider.notifier).refresh();
                      } else {
                        confirmOfficialMute(context, ref, entry, muted: false);
                      }
                    },
              child: busy
                  ? SizedBox.square(
                      dimension: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        semanticsLabel: state.isSaving
                            ? l.contentMuteSaving
                            : l.reload,
                      ),
                    )
                  : Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: dark
                            ? const Color(0xFF3B232B)
                            : const Color(0xFFFDECEC),
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: Text(
                        verify ? l.reload : l.contentMuteRemove,
                        style: const TextStyle(
                          fontSize: 11,
                          height: 16 / 11,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
