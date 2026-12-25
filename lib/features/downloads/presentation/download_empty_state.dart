import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/theme/app_press.dart';
import '../../../shared/widgets/app_glyph.dart';
import 'download_management_components.dart';
import 'download_settings_page.dart';

class DownloadEmptyState extends StatelessWidget {
  const DownloadEmptyState({super.key});
  @override
  Widget build(BuildContext context) {
    final s = context.l10n, colors = Theme.of(context).colorScheme;
    return Padding(
      key: const ValueKey('downloads-empty'),
      padding: const EdgeInsets.fromLTRB(32, 82, 32, 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: colors.surfaceContainerLow,
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                AppGlyphIcon(
                  AppGlyph.folder,
                  size: 28,
                  color: colors.onSurfaceVariant,
                ),
                Positioned(
                  right: 0,
                  bottom: 0,
                  child: CircleAvatar(
                    radius: 12,
                    backgroundColor: colors.primary,
                    child: AppGlyphIcon(
                      AppGlyph.download,
                      size: 14,
                      color: colors.onPrimary,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Text(
            s.downloadEmptyTitle,
            style: downloadText(context, 17, weight: FontWeight.w500),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: 300,
            child: Text(
              s.downloadEmptyBody,
              style: downloadText(context, 12, secondary: true),
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: 200,
            child: FilledButton.icon(
              key: const ValueKey('downloads-empty-discover'),
              style: FilledButton.styleFrom(
                minimumSize: const Size(48, 48),
                textStyle: downloadText(context, 12),
              ),
              onPressed: () => context.go('/discover'),
              icon: const AppGlyphIcon(AppGlyph.compass, size: 16),
              label: Text(s.downloadEmptyDiscover),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: 200,
            child: FilledButton.tonalIcon(
              key: const ValueKey('downloads-empty-settings'),
              style: FilledButton.styleFrom(
                minimumSize: const Size(48, 48),
                textStyle: downloadText(context, 11),
                backgroundColor: colors.brightness == Brightness.light
                    ? const Color(0xFFF6F7F9)
                    : colors.surfaceContainerLow,
                foregroundColor: colors.onSurface,
              ).withoutPressOverlay(),
              onPressed: () => showDownloadSettings(context),
              icon: const AppGlyphIcon(AppGlyph.sliders, size: 16),
              label: Text(s.downloadSettingsPageTitle),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            s.downloadManageLocalOnly,
            style: downloadText(context, 9, secondary: true),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
