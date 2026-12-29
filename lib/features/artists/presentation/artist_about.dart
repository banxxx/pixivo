import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/widgets/app_glyph.dart';
import '../../../shared/widgets/app_surface.dart';
import '../../../shared/widgets/app_modal.dart';
import '../application/artist_browse_state.dart';
import '../application/artist_link_actions_provider.dart';
import '../../auth/application/auth_providers.dart';
import '../domain/artist_detail.dart';
import '../domain/artist_link_actions.dart';
import 'artist_browse_chrome.dart';

class ArtistAbout extends ConsumerStatefulWidget {
  const ArtistAbout({required this.detail, super.key});
  final ArtistDetail detail;
  @override
  ConsumerState<ArtistAbout> createState() => _ArtistAboutState();
}

class _ArtistAboutState extends ConsumerState<ArtistAbout> {
  bool _busy = false;
  String? _feedback;
  Future<void> _open(Uri uri) async {
    final actions = ref.read(artistLinkActionsProvider),
        scope = ref.read(artistInteractionScopeProvider);
    if (_busy || actions == null || !isPublicArtistLink(uri)) return;
    setState(() => _busy = true);
    final confirmed = await showAppDialog<bool>(
      context: context,
      builder: (context) => ArtistScopeGuard(
        child: AlertDialog(
          title: Text(context.l10n.artistOpenExternal),
          content: Text(uri.host),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(context.l10n.cancel),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(context.l10n.artistOpenExternal),
            ),
          ],
        ),
      ),
    );
    if (!mounted || scope != ref.read(artistInteractionScopeProvider)) return;
    if (confirmed != true) {
      setState(() => _busy = false);
      return;
    }
    bool opened;
    try {
      opened = await actions.open(uri);
    } catch (_) {
      opened = false;
    }
    if (!mounted || scope != ref.read(artistInteractionScopeProvider)) return;
    setState(() {
      _busy = false;
      _feedback = opened
          ? context.l10n.artistLinkOpened
          : context.l10n.releaseOpenFailed;
    });
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(artistInteractionScopeProvider, (_, _) {
      if (mounted) {
        setState(() {
          _busy = false;
          _feedback = null;
        });
      }
    });
    final d = widget.detail,
        l = context.l10n,
        colors = Theme.of(context).colorScheme,
        id = d.artist.id;
    Widget panel(String key, Widget child) => Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: AppSurface.frosted(
        key: ValueKey(key),
        child: Padding(padding: const EdgeInsets.all(14), child: child),
      ),
    );
    Widget relation(String key, String label, int? value, String path) =>
        Expanded(
          child: TextButton(
            key: ValueKey(key),
            onPressed: id == null
                ? null
                : () =>
                      context.push('/artists/${Uri.encodeComponent(id)}/$path'),
            child: Column(
              children: [
                Text(
                  value?.toString() ?? '—',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: colors.onSurface,
                  ),
                ),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 10,
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        );
    Widget title(String text) => Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        text,
        style: TextStyle(fontSize: 11, color: colors.onSurfaceVariant),
      ),
    );
    Widget field(String label, String? value) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(fontSize: 11, color: colors.onSurfaceVariant),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              value ?? '—',
              textAlign: TextAlign.right,
              style: const TextStyle(fontSize: 11),
            ),
          ),
        ],
      ),
    );
    return Padding(
      padding: EdgeInsets.fromLTRB(
        16,
        8,
        16,
        MediaQuery.paddingOf(context).bottom + 12,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: AppSurface.frosted(
              key: const ValueKey('artist-about-relations'),
              child: Padding(
                padding: const EdgeInsets.all(4),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 56),
                  child: Row(
                    children: [
                      relation(
                        'artist-following',
                        l.artistFollowButtonBuild6,
                        d.followingCount,
                        'following',
                      ),
                      relation(
                        'artist-mypixiv',
                        l.friends,
                        d.myPixivCount,
                        'mypixiv',
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          panel(
            'artist-about-bio',
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                title(l.artistAbout),
                Text(
                  d.description.trim().isEmpty
                      ? l.artistBioUnavailable
                      : d.description,
                  style: const TextStyle(fontSize: 12, height: 1.6),
                ),
              ],
            ),
          ),
          panel(
            'artist-about-links',
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                title(l.artistLinks),
                if (d.webpage == null && d.socialUrl == null)
                  Text(
                    l.artistLinksUnavailable,
                    style: const TextStyle(fontSize: 12),
                  ),
                for (final uri in <Uri>{?d.socialUrl, ?d.webpage})
                  TextButton(
                    key: ValueKey('artist-link-$uri'),
                    style: TextButton.styleFrom(
                      minimumSize: const Size(48, 48),
                      padding: EdgeInsets.zero,
                      foregroundColor: colors.onSurface,
                      textStyle: const TextStyle(
                        fontFamily: 'Noto Sans SC',
                        fontSize: 12,
                        height: 1.5,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                    onPressed:
                        _busy || ref.watch(artistLinkActionsProvider) == null
                        ? null
                        : () => _open(uri),
                    child: Row(
                      children: [
                        AppGlyphIcon(
                          uri == d.socialUrl ? AppGlyph.link : AppGlyph.globe,
                          size: 16,
                          color: colors.onSurfaceVariant,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            uri.host,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        AppGlyphIcon(
                          AppGlyph.externalLink,
                          size: 14,
                          color: colors.outline,
                        ),
                      ],
                    ),
                  ),
                if (_feedback != null)
                  Semantics(liveRegion: true, child: Text(_feedback!)),
              ],
            ),
          ),
          panel(
            'artist-about-details',
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                title(l.artistPublicDetails),
                field(l.artistRegion, d.region),
                field(l.artistJob, d.job),
                field(l.artistBirthday, d.birthday),
              ],
            ),
          ),
          Row(
            children: [
              relation(
                'artist-followers',
                l.followers,
                d.followerCount,
                'followers',
              ),
            ],
          ),
          if (id != null && id == ref.watch(currentUserIdProvider))
            TextButton(
              key: const ValueKey('artist-private-following'),
              onPressed: () => context.push(
                '/artists/${Uri.encodeComponent(id)}/following?visibility=private',
              ),
              child: Text(l.privateFollowing),
            ),
          Text(
            l.artistPublicDetailsHint,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 10, color: colors.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}
