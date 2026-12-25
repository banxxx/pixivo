import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/theme/app_icon_palette.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_glyph.dart';
import '../../../shared/widgets/app_surface.dart';
import '../../auth/application/auth_providers.dart';
import '../../artists/application/artist_providers.dart';
import '../../artists/domain/artist_detail.dart';
import '../../settings/presentation/settings_sections.dart';
import 'profile_components.dart';

class ProfileEditPage extends ConsumerStatefulWidget {
  const ProfileEditPage({super.key});
  @override
  ConsumerState<ProfileEditPage> createState() => _ProfileEditState();
}

class _ProfileEditState extends ConsumerState<ProfileEditPage>
    with WidgetsBindingObserver {
  String? _openedFor;
  bool _opening = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _openedFor != null) {
      if (_openedFor == ref.read(currentUserIdProvider)) {
        ref.invalidate(artistDetailProvider(_openedFor!));
      }
      _openedFor = null;
    }
  }

  Future<void> _refresh(String id) async {
    ref.invalidate(artistDetailProvider(id));
    try {
      await ref.read(artistDetailProvider(id).future);
    } catch (_) {
      // The failed panel offers an explicit retry.
    }
  }

  Future<void> _open(String id) async {
    if (_opening) return;
    setState(() => _opening = true);
    _openedFor = id;
    final ok = await openSettingsLink(
      context,
      ref,
      Uri.https('www.pixiv.net', '/settings/profile'),
    );
    if (!ok) _openedFor = null;
    if (mounted) setState(() => _opening = false);
  }

  @override
  Widget build(BuildContext context) {
    final id = ref.watch(currentUserIdProvider);
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 52,
        automaticallyImplyLeading: false,
        leadingWidth: 64,
        leading: IconButton(
          tooltip: MaterialLocalizations.of(context).backButtonTooltip,
          onPressed: () =>
              context.canPop() ? context.pop() : context.go('/profile'),
          icon: const SizedBox(
            width: 24,
            height: 22,
            child: FittedBox(
              fit: BoxFit.fill,
              child: AppGlyphIcon(AppGlyph.chevronLeft, size: 22),
            ),
          ),
        ),
      ),
      body: SafeArea(
        top: false,
        child: id == null
            ? Center(child: Text(context.l10n.profileEditPageChild))
            : RefreshIndicator(
                onRefresh: () => _refresh(id),
                child: ref
                    .watch(artistDetailProvider(id))
                    .when(
                      loading: () =>
                          const Center(child: CircularProgressIndicator()),
                      error: (_, _) => Center(
                        child: TextButton(
                          onPressed: () => _refresh(id),
                          child: Text(context.l10n.profileEditPageChild2),
                        ),
                      ),
                      data: (detail) => _content(context, id, detail),
                    ),
              ),
      ),
    );
  }

  Widget _content(BuildContext context, String id, ArtistDetail detail) {
    final colors = Theme.of(context).colorScheme;
    final tint = AppIconPalette.of(context).tones[AppIconTone.accent]!;
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 34),
      children: [
        Semantics(
          header: true,
          child: Text(
            context.l10n.profileEditPageTitle,
            style: const TextStyle(
              fontSize: 28,
              height: 41 / 28,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        const SizedBox(height: 24),
        AppSurface.frosted(
          key: const ValueKey('profile-edit-preview'),
          emphasized: true,
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ProfileIdentity(detail: detail),
                const SizedBox(height: 22),
                Text(
                  context.l10n.profileIntroduction,
                  style: TextStyle(
                    fontSize: 12,
                    height: 17 / 12,
                    color: colors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  detail.description.isEmpty
                      ? context.l10n.profileEditPageChildren
                      : detail.description,
                  style: const TextStyle(fontSize: 14, height: 22 / 14),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 24),
        AppSurface.frosted(
          key: const ValueKey('profile-edit-official-panel'),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: tint.background,
                        borderRadius: BorderRadius.circular(11),
                      ),
                      child: AppGlyphIcon(
                        AppGlyph.externalLink,
                        color: tint.foreground,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        context.l10n.profileOfficialEditorTitle,
                        style: const TextStyle(
                          fontSize: 16,
                          height: 23 / 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Text(
                  context.l10n.profileOfficialEditorDescription,
                  style: TextStyle(
                    fontSize: 13,
                    height: 21 / 13,
                    color: colors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 18),
                AppButton(
                  key: const ValueKey('profile-edit-open-official'),
                  busy: _opening,
                  onPressed: () => _open(id),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Flexible(
                        child: Text(
                          context.l10n.profileEditPageLabel,
                          style: const TextStyle(
                            fontSize: 14,
                            height: 20 / 14,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      AppGlyphIcon(
                        AppGlyph.externalLink,
                        size: 16,
                        color: colors.onPrimary,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
