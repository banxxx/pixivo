import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/widgets/app_glyph.dart';
import '../../../shared/widgets/connection_empty_state.dart';
import 'download_management_components.dart';

class DownloadOfflineNotice extends StatelessWidget {
  const DownloadOfflineNotice({super.key});
  @override
  Widget build(BuildContext context) => ConstrainedBox(
    key: const ValueKey('downloads-offline-notice'),
    constraints: const BoxConstraints(minHeight: 31),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      child: Row(
        children: [
          AppGlyphIcon(
            AppGlyph.infoOutline,
            size: 14,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              context.l10n.downloadOfflineNotice,
              style: downloadText(context, 10, secondary: true),
            ),
          ),
        ],
      ),
    ),
  );
}

class DownloadOfflineEmpty extends StatelessWidget {
  const DownloadOfflineEmpty({required this.onBack, super.key});
  final VoidCallback onBack;
  @override
  Widget build(BuildContext context) => ConnectionEmptyState(
    key: const ValueKey('downloads-offline-empty'),
    keyPrefix: 'downloads-offline',
    icon: const AppGlyphIcon(AppGlyph.downloadOutline, size: 28),
    title: context.l10n.downloadOfflineEmptyTitle,
    message: context.l10n.downloadOfflineEmptyBody,
    primaryLabel: context.l10n.downloadOfflineHome,
    secondaryLabel: context.l10n.downloadOfflineBack,
    // Opening system settings/turning on connectivity has no installed
    // platform contract. Return to the real home retry action instead.
    onPrimary: () => context.go('/home'),
    onSecondary: onBack,
  );
}
