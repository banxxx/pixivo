import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../artworks/application/artwork_account_scope.dart';
import '../../artists/application/artist_list_controller.dart';
import '../../artists/domain/artist_query.dart';
import '../../artists/presentation/artist_avatar.dart';
import '../../auth/application/auth_providers.dart';
import '../application/official_mute_provider.dart';
import '../domain/official_mute.dart';
import 'hidden_rules_page.dart';

class BlockingManagementPage extends StatelessWidget {
  const BlockingManagementPage({super.key});
  @override
  Widget build(BuildContext context) => DefaultTabController(
    length: 3,
    initialIndex: 2,
    child: Scaffold(
      appBar: AppBar(
        title: Text(context.l10n.blockingManagementPageTitle),
        bottom: TabBar(
          isScrollable: true,
          tabs: [
            Tab(text: context.l10n.blockingManagementPageText),
            Tab(text: context.l10n.blockingManagementPageText2),
            Tab(text: context.l10n.blockingManagementPageText3),
          ],
        ),
      ),
      body: const TabBarView(
        children: [
          _OfficialMutePanel(),
          _OfficialBlockPending(),
          HiddenRulesPage(embedded: true),
        ],
      ),
    ),
  );
}

class _OfficialBlockPending extends StatelessWidget {
  const _OfficialBlockPending();
  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: EdgeInsets.all(24),
    child: Text(context.l10n.blockingManagementPageChild),
  );
}

class _OfficialMutePanel extends ConsumerWidget {
  const _OfficialMutePanel();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(officialMuteProvider);
    final online = ref.watch(officialMuteRepositoryProvider) != null;
    final signedIn = ref.watch(currentUserIdProvider) != null;
    final busy = state.isLoading || state.isSaving;
    final value = state.value;
    if (!online) {
      return Padding(
        padding: EdgeInsets.all(24),
        child: Text(context.l10n.blockingManagementPageChild2),
      );
    }
    if (!signedIn) {
      return Center(
        child: TextButton(
          onPressed: () => context.push('/settings/account'),
          child: Text(context.l10n.blockingManagementPageChild3),
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: ref.read(officialMuteProvider.notifier).refresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(20),
        children: [
          Text(context.l10n.blockingManagementPageChildren),
          if (busy) const LinearProgressIndicator(),
          if (value != null)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(
                context.l10n.blockingManagementPageTitle2(
                  (value.count).toString(),
                  (value.limit).toString(),
                ),
              ),
              trailing: FilledButton.icon(
                onPressed:
                    busy ||
                        state.needsVerification ||
                        value.count >= value.limit
                    ? null
                    : () => showModalBottomSheet<void>(
                        context: context,
                        isScrollControlled: true,
                        builder: (context) => const _AddMuteSheet(),
                      ),
                icon: const Icon(Icons.add),
                label: Text(context.l10n.blockingManagementPageLabel),
              ),
            ),
          if (value != null && value.count >= value.limit)
            TextButton(
              onPressed: () => DefaultTabController.of(context).animateTo(2),
              child: Text(context.l10n.blockingManagementPageChild4),
            ),
          if (state.failure != null)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(
                state.needsVerification
                    ? context.l10n.blockingManagementPageTitle3
                    : context.l10n.blockingManagementPageTitle4,
              ),
              trailing: TextButton(
                onPressed: busy
                    ? null
                    : ref.read(officialMuteProvider.notifier).refresh,
                child: Text(context.l10n.reload),
              ),
            ),
          if (value != null && value.entries.isEmpty)
            Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Text(context.l10n.blockingManagementPageChild5),
            ),
          if (value != null)
            for (final entry in value.entries)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(entry.label.isEmpty ? entry.value : entry.label),
                subtitle: Text(
                  entry.kind == OfficialMuteKind.artist
                      ? context.l10n.blockingManagementPageSubtitle(
                          (entry.value).toString(),
                        )
                      : context.l10n.tags,
                ),
                trailing: TextButton(
                  onPressed: busy || state.needsVerification
                      ? null
                      : () => confirmOfficialMute(
                          context,
                          ref,
                          entry,
                          muted: false,
                        ),
                  child: Text(context.l10n.blockingManagementPageChild6),
                ),
              ),
        ],
      ),
    );
  }
}

Future<bool> confirmOfficialMute(
  BuildContext context,
  WidgetRef ref,
  OfficialMuteEntry entry, {
  bool muted = true,
}) async {
  final scope = ref.read(artworkAccountScopeProvider);
  final snapshot = ref.read(officialMuteProvider).value;
  if (snapshot == null) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(context.l10n.blockingManagementPageContent)),
    );
    return false;
  }
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(
        muted
            ? context.l10n.blockingManagementPageTitle5
            : context.l10n.blockingManagementPageTitle6,
      ),
      content: Text(
        context.l10n.blockingManagementPageContent5(
          (entry.kind == OfficialMuteKind.artist
                  ? context.l10n.blockingManagementPageContent2
                  : context.l10n.tags)
              .toString(),
          (entry.label).toString(),
          (muted
                  ? context.l10n.blockingManagementPageContent3
                  : context.l10n.blockingManagementPageContent4)
              .toString(),
          (snapshot.count).toString(),
          (snapshot.limit).toString(),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(context.l10n.cancel),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          child: Text(
            muted
                ? context.l10n.blockingManagementPageChild7
                : context.l10n.blockingManagementPageChild8,
          ),
        ),
      ],
    ),
  );
  if (!context.mounted ||
      confirmed != true ||
      scope != ref.read(artworkAccountScopeProvider)) {
    return false;
  }
  final success = await ref
      .read(officialMuteProvider.notifier)
      .setMuted(entry, muted);
  if (context.mounted && scope == ref.read(artworkAccountScopeProvider)) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          success
              ? (muted
                    ? context.l10n.blockingManagementPageContent6
                    : context.l10n.blockingManagementPageContent7)
              : context.l10n.blockingManagementPageContent8,
        ),
      ),
    );
  }
  return success;
}

class _AddMuteSheet extends ConsumerStatefulWidget {
  const _AddMuteSheet();
  @override
  ConsumerState<_AddMuteSheet> createState() => _AddMuteSheetState();
}

class _AddMuteSheetState extends ConsumerState<_AddMuteSheet> {
  final _input = TextEditingController();
  OfficialMuteKind _kind = OfficialMuteKind.artist;
  String _word = '';
  bool _busy = false;
  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  Future<void> _add(OfficialMuteEntry entry) async {
    if (_busy) return;
    setState(() => _busy = true);
    final success = await confirmOfficialMute(context, ref, entry);
    if (!mounted) return;
    if (success) {
      Navigator.pop(context);
    } else {
      setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final query = _kind == OfficialMuteKind.artist && _word.isNotEmpty
        ? ArtistQuery.search(_word)
        : null;
    final results = query != null ? ref.watch(artistListProvider(query)) : null;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        child: SizedBox(
          height:
              (MediaQuery.sizeOf(context).height -
                  MediaQuery.viewInsetsOf(context).bottom) *
              .75,
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  context.l10n.blockingManagementPageChildren2,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<OfficialMuteKind>(
                  initialValue: _kind,
                  items: [
                    DropdownMenuItem(
                      value: OfficialMuteKind.artist,
                      child: Text(context.l10n.blockingManagementPageChild9),
                    ),
                    DropdownMenuItem(
                      value: OfficialMuteKind.tag,
                      child: Text(context.l10n.blockingManagementPageChild10),
                    ),
                  ],
                  onChanged: _busy
                      ? null
                      : (value) {
                          if (value != null) {
                            setState(() {
                              _kind = value;
                              _word = '';
                              _input.clear();
                            });
                          }
                        },
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _input,
                  enabled: !_busy,
                  textInputAction: TextInputAction.search,
                  onChanged: (_) => setState(() {}),
                  onSubmitted: (value) => setState(() => _word = value.trim()),
                  decoration: InputDecoration(
                    labelText: _kind == OfficialMuteKind.artist
                        ? context.l10n.blockingManagementPageLabelText
                        : context.l10n.blockingManagementPageLabelText2,
                    suffixIcon: _kind == OfficialMuteKind.artist
                        ? IconButton(
                            tooltip: context.l10n.blockingManagementPageChild9,
                            onPressed: _busy
                                ? null
                                : () => setState(
                                    () => _word = _input.text.trim(),
                                  ),
                            icon: const Icon(Icons.search),
                          )
                        : null,
                  ),
                ),
                const SizedBox(height: 12),
                if (_kind == OfficialMuteKind.tag)
                  FilledButton(
                    onPressed: _busy || _input.text.trim().isEmpty
                        ? null
                        : () => _add(
                            OfficialMuteEntry(
                              kind: OfficialMuteKind.tag,
                              value: _input.text.trim(),
                              label: _input.text.trim(),
                            ),
                          ),
                    child: Text(context.l10n.blockingManagementPageChild11),
                  ),
                if (_busy) const LinearProgressIndicator(),
                Expanded(
                  child: ListView(
                    children: [
                      if (results?.isInitialLoading == true)
                        const LinearProgressIndicator(),
                      if (results?.initialError != null)
                        Text(context.l10n.blockingManagementPageChildren3),
                      if (results != null &&
                          results.hasLoaded &&
                          results.items.isEmpty)
                        Text(context.l10n.artistListPageTitle3),
                      if (results != null)
                        for (final item in results.items)
                          ListTile(
                            leading: ArtistAvatar(artist: item.artist),
                            title: Text(item.artist.name),
                            subtitle: Text('ID：${item.artist.id}'),
                            trailing: TextButton(
                              onPressed: _busy
                                  ? null
                                  : () => _add(
                                      OfficialMuteEntry(
                                        kind: OfficialMuteKind.artist,
                                        value: item.artist.id!,
                                        label: item.artist.name,
                                      ),
                                    ),
                              child: Text(
                                context.l10n.blockingManagementPageChild12,
                              ),
                            ),
                          ),
                      if (query != null && results?.canLoadMore == true)
                        TextButton(
                          onPressed: _busy
                              ? null
                              : () => ref
                                    .read(artistListProvider(query).notifier)
                                    .loadMore(),
                          child: Text(
                            context.l10n.blockingManagementPageChild13,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
