import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../content_control/application/demo_social.dart';
import '../../content_control/presentation/demo_social_sheet.dart';
import '../../content_control/application/demo_blocks.dart';
import '../../../shared/widgets/app_image.dart';
import '../../../shared/widgets/app_glyph.dart';
import '../../content_control/presentation/content_report_sheet.dart';
import '../domain/artist_detail.dart';
import 'artist_avatar.dart';
import 'artist_follow_button.dart';
import 'artist_browse_chrome.dart';

class ArtistProfileHero extends ConsumerWidget {
  const ArtistProfileHero({required this.detail, this.statusBanner, super.key});
  final ArtistDetail detail;
  final Widget? statusBanner;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final large = MediaQuery.textScalerOf(context).scale(13) > 19;
    final top = MediaQuery.paddingOf(context).top;
    final colors = Theme.of(context).colorScheme;
    final artist = detail.artist;
    final hasBackground = detail.backgroundImageUrl != null;
    final foreground = hasBackground ? Colors.white : colors.onSurface;
    final textShadows = hasBackground
        ? const [
            Shadow(
              color: Color(0xA6000000),
              blurRadius: 6,
              offset: Offset(0, 1),
            ),
          ]
        : null;
    final id = artist.id;
    final owner = ref.watch(demoSocialOwnerProvider);
    final blocked = ref.watch(artistBlockedProvider(id));
    Widget messageIcon({required bool enabled}) => Container(
      width: 34,
      height: 34,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: hasBackground
            ? (colors.brightness == Brightness.dark
                  ? const Color(0x262B3340)
                  : const Color(0x26FFFFFF))
            : colors.surfaceContainerHighest,
      ),
      child: AppGlyphIcon(
        AppGlyph.commentMessage,
        size: 16,
        color: enabled ? foreground : foreground.withValues(alpha: .55),
      ),
    );
    final actions = Wrap(
      spacing: 0,
      alignment: WrapAlignment.end,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        if (owner != null && id != null && id != owner.$2 && !blocked)
          IconButton(
            key: const ValueKey('artist-message-demo'),
            tooltip: context.l10n.sampleMessage,
            padding: const EdgeInsets.all(7),
            icon: messageIcon(enabled: true),
            onPressed: () => showDemoSocialSheet(context, (
              SampleAction.message,
              id,
            ), artist.name),
          )
        else if (!blocked)
          Tooltip(
            message: context.l10n.artistMessagesUnavailable,
            triggerMode: TooltipTriggerMode.longPress,
            child: SizedBox.square(
              dimension: 48,
              child: Center(child: messageIcon(enabled: false)),
            ),
          ),
        ArtistFollowButton(
          artist: artist,
          compact: true,
          paddedTapTarget: true,
          prominent: true,
        ),
      ],
    );
    return Stack(
      key: const ValueKey('artist-profile-hero'),
      children: [
        Positioned.fill(
          child: hasBackground
              ? AppImage(uri: detail.backgroundImageUrl, fit: BoxFit.cover)
              : ColoredBox(color: colors.surfaceContainerLow),
        ),
        if (hasBackground)
          const Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0x80000000),
                    Color(0x48000000),
                    Color(0xAC000000),
                    Color(0xDB000000),
                  ],
                  stops: [0, .4, .78, 1],
                ),
              ),
            ),
          ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          height: 52,
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [colors.surface.withValues(alpha: 0), colors.surface],
              ),
            ),
          ),
        ),
        Column(
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                top + 44,
                20,
                statusBanner == null ? 53 : 0,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        key: const ValueKey('artist-avatar-ring'),
                        padding: const EdgeInsets.all(3),
                        decoration: BoxDecoration(
                          color: colors.surface,
                          shape: BoxShape.circle,
                        ),
                        child: ArtistAvatar(artist: artist, size: 80),
                      ),
                      const SizedBox(width: 12),
                      if (!large)
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.only(top: 1),
                            child: actions,
                          ),
                        ),
                    ],
                  ),
                  if (large)
                    Align(alignment: Alignment.centerRight, child: actions),
                  const SizedBox(height: 8),
                  ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: large ? double.infinity : 250,
                    ),
                    child: Column(
                      key: const ValueKey('artist-profile-info'),
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          artist.name.trim().isEmpty
                              ? context.l10n.unknownArtist
                              : artist.name,
                          maxLines: large ? 3 : 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 26,
                            height: 1.2,
                            fontWeight: FontWeight.w700,
                            color: foreground,
                            shadows: textShadows,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          detail.accountName == null
                              ? context.l10n.artistHandleUnavailable
                              : '@${detail.accountName}',
                          maxLines: large ? 2 : 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 12,
                            height: 1.25,
                            color: foreground.withValues(alpha: .78),
                            shadows: textShadows,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          detail.description.trim().isEmpty
                              ? context.l10n.artistBioUnavailable
                              : detail.description.replaceAll(
                                  RegExp(r'\s+'),
                                  ' ',
                                ),
                          maxLines: large ? 3 : 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11,
                            height: 1.4,
                            color: foreground.withValues(alpha: .85),
                            shadows: textShadows,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            if (statusBanner != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 3, 16, 2),
                child: statusBanner,
              ),
          ],
        ),
        Positioned(
          top: top + 2,
          left: 10,
          child: IconButton(
            key: const ValueKey('artist-back'),
            tooltip: artistCanPop(context)
                ? MaterialLocalizations.of(context).backButtonTooltip
                : context.l10n.settingsSectionsChild,
            onPressed: () => leaveArtistPage(context),
            icon: AppGlyphIcon(
              artistCanPop(context) ? AppGlyph.chevronLeft : AppGlyph.home,
              size: 22,
              color: foreground,
            ),
          ),
        ),
        Positioned(
          top: top + 2,
          right: 10,
          child: Row(
            children: [
              IconButton(
                key: const ValueKey('artist-series'),
                tooltip: context.l10n.artistPageTooltip,
                onPressed: artist.id == null
                    ? null
                    : () => context.push(
                        '/artists/${Uri.encodeComponent(artist.id!)}/series',
                      ),
                icon: AppGlyphIcon(AppGlyph.book, size: 22, color: foreground),
              ),
              IconButton(
                key: const ValueKey('artist-content-menu'),
                tooltip: context.l10n.contentReportTitle,
                onPressed: artist.id == null
                    ? null
                    : () => showContentReportSheet(context, artist: artist),
                icon: AppGlyphIcon(AppGlyph.more, size: 22, color: foreground),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
