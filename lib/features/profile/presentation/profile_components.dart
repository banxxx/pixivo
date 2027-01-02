import 'dart:ui' show ImageFilter;

import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/theme/app_icon_palette.dart';
import '../../../shared/theme/app_layout.dart';
import '../../../shared/theme/app_surfaces.dart';
import '../../../shared/widgets/app_glyph.dart';
import '../../../shared/widgets/app_surface.dart';
import '../../../shared/widgets/app_surface_shadow.dart';
import '../../artists/domain/artist_detail.dart';
import '../../artists/presentation/artist_avatar.dart';
import '../../artworks/domain/artist.dart';
import '../../auth/presentation/account_theme.dart';

AppSurfaceShadow profilePanelShadow(
  BuildContext context, {
  bool emphasized = false,
}) {
  final radius = BorderRadius.circular(AppLayout.of(context).panelRadius);
  if (Theme.of(context).brightness == Brightness.dark) {
    return AppSurfaceShadow.panel(
      context,
      borderRadius: radius,
      emphasized: emphasized,
    );
  }
  final surfaces = AppSurfaces.of(context);
  // Q1 重点卡片 #29313D08 / 独立卡片 #29313D06，偏移与模糊对齐画布。
  final color = emphasized ? surfaces.heroShadow : surfaces.panelShadow;
  return AppSurfaceShadow(
    color: color.withValues(alpha: emphasized ? 8 / 255 : 6 / 255),
    borderRadius: radius,
    dy: emphasized ? 9 : 7,
    blur: emphasized ? 26 : 22,
    dither: true,
  );
}

/// Shared Q1/Q4 geometry. Identity and statistics always come from a repository.
class ProfileIdentity extends StatelessWidget {
  const ProfileIdentity({
    this.detail,
    this.fallbackName,
    this.onEdit,
    super.key,
  });
  final ArtistDetail? detail;
  final String? fallbackName;
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) {
    final artist = detail?.artist ?? const Artist();
    final name = artist.name.trim().isNotEmpty
        ? artist.name
        : fallbackName ?? context.l10n.signedIn;
    final account = detail?.accountName;
    final colors = Theme.of(context).colorScheme;
    final raised = colors.brightness == Brightness.dark
        ? AccountTheme.raised
        : colors.surface;
    final identity = Row(
      children: [
        DecoratedBox(
          position: DecorationPosition.foreground,
          decoration: const AppSurfaceShadow(
            borderRadius: BorderRadius.all(Radius.circular(29)),
            // Q1 头像阴影在画布上非常淡，保持同样的低对比度。
            color: Color(0x0D1F2023),
            dy: 4,
            blur: 12,
          ),
          child: ClipOval(
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 9, sigmaY: 9),
              child: ColoredBox(
                color: raised.withAlpha(0xD9),
                child: Padding(
                  padding: const EdgeInsets.all(3),
                  child: ArtistAvatar(artist: artist, size: 52),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 20,
                  height: 1.45,
                  fontWeight: FontWeight.w500,
                ),
              ),
              if (account != null || artist.id != null) ...[
                const SizedBox(height: 3),
                Text(
                  account == null ? 'ID: ${artist.id}' : '@$account',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 11.5,
                    height: 14 / 11.5,
                    color: colors.brightness == Brightness.light
                        ? const Color(0xFF5F5750)
                        : colors.onSurfaceVariant,
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
    return Row(
      children: [
        Expanded(
          child: onEdit == null
              ? identity
              : InkWell(
                  onTap: onEdit,
                  borderRadius: BorderRadius.circular(12),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: identity,
                  ),
                ),
        ),
        if (onEdit != null) ...[
          const SizedBox(width: 8),
          SizedBox.square(
            dimension: 48,
            child: IconButton(
              key: const ValueKey('profile-edit'),
              tooltip: context.l10n.profileEditPageTitle,
              onPressed: onEdit,
              padding: const EdgeInsets.all(5),
              icon: Container(
                width: 38,
                height: 38,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(13),
                  color: raised.withAlpha(0xE6),
                ),
                foregroundDecoration: const AppSurfaceShadow(
                  borderRadius: BorderRadius.all(Radius.circular(13)),
                  color: Color(0x0A17181A),
                  dy: 2,
                  blur: 6,
                ),
                child: const AppGlyphIcon(AppGlyph.edit, size: 16),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class ProfileSection extends StatelessWidget {
  const ProfileSection({
    required this.title,
    required this.children,
    this.local = false,
    super.key,
  });
  final String title;
  final List<Widget> children;
  final bool local;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(top: local ? 20 : 12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(
            title,
            style: TextStyle(
              fontSize: 13,
              height: 19 / 13,
              fontWeight: local ? FontWeight.w400 : const FontWeight(440),
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ),
        const SizedBox(height: 12),
        AppSurface.frosted(
          shadow: profilePanelShadow(context),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(children: children),
          ),
        ),
      ],
    ),
  );
}

class ProfileEntry extends StatelessWidget {
  const ProfileEntry({
    required this.title,
    required this.glyph,
    required this.tone,
    required this.onTap,
    this.subtitle,
    super.key,
  });
  final String title;
  final String? subtitle;
  final AppGlyph glyph;
  final AppIconTone tone;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final tint = AppIconPalette.of(context).tones[tone]!;
    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: subtitle == null ? 52 : 68),
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: 20,
            vertical: subtitle == null ? 8 : 12,
          ),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: tint.background,
                  borderRadius: BorderRadius.circular(
                    subtitle == null ? 12 : 11,
                  ),
                ),
                child: AppGlyphIcon(glyph, color: tint.foreground),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 14,
                        height: 20 / 14,
                        fontWeight: const FontWeight(440),
                        color: colors.onSurface,
                      ),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 3),
                      Text(
                        subtitle!,
                        style: TextStyle(
                          fontSize: 12,
                          height: 17 / 12,
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 12),
              AppGlyphIcon(
                AppGlyph.chevronRight,
                size: 15,
                color: colors.brightness == Brightness.light
                    ? const Color(0xFFA7ADB7)
                    : colors.outline,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ProfileStats extends StatelessWidget {
  const ProfileStats({required this.detail, required this.onOpen, super.key});
  final ArtistDetail? detail;
  final void Function(String destination) onOpen;

  @override
  Widget build(BuildContext context) {
    final works =
        detail?.illustrationCount != null && detail?.mangaCount != null
        ? detail!.illustrationCount! + detail!.mangaCount!
        : null;
    final stats = [
      (label: context.l10n.profileWorkStat, value: works, route: 'works'),
      (
        label: context.l10n.profileBookmarkStat,
        value: detail?.publicBookmarkCount,
        route: 'bookmarks',
      ),
      (
        label: context.l10n.profileFollowingStat,
        value: detail?.followingCount,
        route: 'following',
      ),
      (
        label: context.l10n.profileFollowerStat,
        value: detail?.followerCount,
        route: 'followers',
      ),
    ];
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final columns =
              MediaQuery.textScalerOf(context).scale(17) > 24 ||
                  constraints.maxWidth < 280
              ? 2
              : 4;
          return Wrap(
            children: [
              for (final stat in stats)
                SizedBox(
                  width: constraints.maxWidth / columns,
                  child: Semantics(
                    key: ValueKey('profile-stat-${stat.route}'),
                    button: true,
                    label:
                        '${stat.label} ${stat.value ?? context.l10n.profileUnknownStat}',
                    onTap: () => onOpen(stat.route),
                    child: ExcludeSemantics(
                      child: InkWell(
                        onTap: () => onOpen(stat.route),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 9),
                          child: Column(
                            children: [
                              Text(
                                stat.label,
                                style: TextStyle(
                                  fontSize: 10.5,
                                  height: 15 / 10.5,
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSurfaceVariant,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                _count(stat.value),
                                style: const TextStyle(
                                  fontFamily: 'Inter',
                                  fontSize: 17,
                                  height: 21 / 17,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  static String _count(int? value) {
    if (value == null) return '—';
    if (value < 1000) return '$value';
    final divisor = value >= 1000000 ? 1000000 : 1000;
    final number = (value / divisor)
        .toStringAsFixed(1)
        .replaceFirst(RegExp(r'\.0$'), '');
    return '$number${divisor == 1000 ? 'k' : 'm'}';
  }
}
