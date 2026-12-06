import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../auth/application/auth_providers.dart';
import '../../artists/application/artist_providers.dart';
import '../../artists/presentation/artist_avatar.dart';
import '../../settings/presentation/settings_sections.dart';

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

  @override
  Widget build(BuildContext context) {
    final id = ref.watch(currentUserIdProvider);
    return Scaffold(
      appBar: AppBar(
        title: Text(context.l10n.profileEditPageTitle),
        actions: const [BrowseHomeAction()],
      ),
      body: id == null
          ? Center(child: Text(context.l10n.profileEditPageChild))
          : ref
                .watch(artistDetailProvider(id))
                .when(
                  loading: () =>
                      const Center(child: CircularProgressIndicator()),
                  error: (_, _) => Center(
                    child: TextButton(
                      onPressed: () => ref.invalidate(artistDetailProvider(id)),
                      child: Text(context.l10n.profileEditPageChild2),
                    ),
                  ),
                  data: (detail) => ListView(
                    padding: const EdgeInsets.all(24),
                    children: [
                      Align(
                        alignment: Alignment.centerLeft,
                        child: ArtistAvatar(artist: detail.artist, size: 72),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        detail.artist.name,
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        detail.description.isEmpty
                            ? context.l10n.profileEditPageChildren
                            : detail.description,
                      ),
                      const SizedBox(height: 24),
                      Text(context.l10n.profileEditPageChildren2),
                      const SizedBox(height: 20),
                      FilledButton.icon(
                        onPressed: _opening
                            ? null
                            : () async {
                                setState(() => _opening = true);
                                _openedFor = id;
                                final ok = await openSettingsLink(
                                  context,
                                  ref,
                                  Uri.https(
                                    'www.pixiv.net',
                                    '/settings/profile',
                                  ),
                                );
                                if (!ok) _openedFor = null;
                                if (mounted) setState(() => _opening = false);
                              },
                        icon: const Icon(Icons.open_in_new),
                        label: Text(context.l10n.profileEditPageLabel),
                      ),
                      TextButton(
                        onPressed: () =>
                            ref.invalidate(artistDetailProvider(id)),
                        child: Text(context.l10n.profileEditPageChild3),
                      ),
                    ],
                  ),
                ),
    );
  }
}
