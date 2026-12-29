import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/widgets/app_switch.dart';
import '../../../shared/widgets/app_glyph.dart';
import '../../artists/presentation/artist_browse_chrome.dart';
import '../../artworks/domain/artist.dart';
import '../../auth/application/auth_providers.dart';
import '../application/blocking_scope.dart';
import '../application/demo_blocks.dart';
import 'artist_block_banner.dart';
import '../application/content_control_providers.dart';
import '../application/official_mute_provider.dart';
import '../domain/content_controls.dart';
import '../domain/official_mute.dart';
import 'blocking_add_page.dart';
import 'blocking_components.dart';
import 'blocking_dialogs.dart';
import 'content_settings_components.dart';

export 'blocking_dialogs.dart' show confirmOfficialMute;

class BlockingManagementPage extends ConsumerWidget {
  const BlockingManagementPage({
    this.initialSection = BlockingSection.local,
    super.key,
  });
  final BlockingSection initialSection;
  @override
  Widget build(BuildContext context, WidgetRef ref) => BlockingTheme(
    child: _BlockingBody(
      key: ValueKey((ref.watch(blockingScopeProvider), initialSection)),
      initialSection: initialSection,
    ),
  );
}

class _BlockingBody extends ConsumerStatefulWidget {
  const _BlockingBody({required this.initialSection, super.key});
  final BlockingSection initialSection;
  @override
  ConsumerState<_BlockingBody> createState() => _BlockingBodyState();
}

class _BlockingBodyState extends ConsumerState<_BlockingBody> {
  late BlockingSection _section = widget.initialSection;
  final _search = TextEditingController();
  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  bool _matches(String label, String value, [String? account]) {
    final word = _search.text.trim().toLowerCase();
    return word.isEmpty ||
        [
          label,
          value,
          account ?? '',
        ].any((s) => s.toLowerCase().contains(word));
  }

  void _select(BlockingSection next) => setState(() {
    _section = next;
    _search.clear();
  });
  Future<void> _remove(HiddenContentRule rule) async {
    final scope = ref.read(blockingScopeProvider);
    final controller = ref.read(contentControlsProvider.notifier);
    final success = await controller.removeRule(rule);
    if (!mounted || scope != ref.read(blockingScopeProvider)) return;
    final messenger = ScaffoldMessenger.of(context);
    messenger.removeCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          success
              ? context.l10n.hiddenRulesPageContent
              : context.l10n.artworkContentMenuContent3,
        ),
        action: success
            ? SnackBarAction(
                label: context.l10n.artworkContentMenuLabel,
                onPressed: () async {
                  if (!mounted || scope != ref.read(blockingScopeProvider)) {
                    return;
                  }
                  final restored = await controller.addRule(rule);
                  if (mounted &&
                      scope == ref.read(blockingScopeProvider) &&
                      !restored) {
                    messenger.showSnackBar(
                      SnackBar(
                        content: Text(context.l10n.artworkContentMenuContent3),
                      ),
                    );
                  }
                },
              )
            : null,
      ),
    );
  }

  Future<void> _add() => openBlockingAdd(context, section: _section);
  @override
  Widget build(BuildContext context) {
    final strings = context.l10n, colors = Theme.of(context).colorScheme;
    final local = ref.watch(contentControlsProvider),
        mute = ref.watch(officialMuteProvider);
    final online = ref.watch(officialMuteRepositoryProvider) != null,
        signedIn = ref.watch(currentUserIdProvider) != null;
    final localReady =
        !local.isRestoring && !local.isSaving && !local.restoreFailed;
    final muteReady =
        online &&
        signedIn &&
        mute.value != null &&
        !mute.isLoading &&
        !mute.isSaving &&
        !mute.needsVerification;
    final muteEntries =
        mute.value?.entries
            .where((e) => _matches(e.label, e.value, e.accountName))
            .toList() ??
        <OfficialMuteEntry>[];
    final rules = local.value.rules
        .where((r) => _matches(r.label, r.value))
        .toList();
    final blocks = ref.watch(demoBlocksProvider);
    final blocked = blocks?.values
        .where((a) => _matches(a.name, a.id!))
        .toList();
    final counts = <BlockingSection, int?>{
      BlockingSection.mute: mute.value?.count,
      BlockingSection.block: blocks?.length,
      BlockingSection.local: local.isRestoring || local.restoreFailed
          ? null
          : local.value.rules.length,
    };
    final title = blockingSectionLabel(context, _section);
    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ArtistBrowseHeader(
              key: const ValueKey('blocking-header'),
              title: strings.blockingManagementPageTitle,
              actions: [
                IconButton(
                  key: const ValueKey('blocking-help'),
                  tooltip: strings.blockingDifferencesTitle,
                  icon: const BlockingHelpIcon(),
                  onPressed: () =>
                      showBlockingDifferences(context, demo: blocks != null),
                ),
              ],
            ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: () async {
                  if (_section == BlockingSection.mute) {
                    await ref.read(officialMuteProvider.notifier).refresh();
                  }
                },
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.only(bottom: 16),
                  children: [
                    BlockingTabs(
                      key: const ValueKey('blocking-tabs'),
                      selected: _section,
                      counts: counts,
                      onChanged: _select,
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: BlockingSearch(
                        key: const ValueKey('blocking-search'),
                        controller: _search,
                        hint: strings.blockingSearchHint(title),
                        enabled:
                            _section != BlockingSection.block || blocks != null,
                        onChanged: (_) => setState(() {}),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 2, 16, 4),
                      child: BlockingInfoCard(
                        key: const ValueKey('blocking-info'),
                        tone: _section == BlockingSection.mute
                            ? blockingWarning(context)
                            : _section == BlockingSection.block
                            ? const Color(0xFFF6C453)
                            : colors.outline,
                        title: counts[_section] == null
                            ? title
                            : strings.blockingRuleCount(
                                title,
                                counts[_section]!,
                              ),
                        description: switch (_section) {
                          BlockingSection.mute =>
                            mute.value == null
                                ? strings.blockingManagementPageChildren
                                : strings.blockingQuota(
                                    mute.value!.count,
                                    mute.value!.limit,
                                  ),
                          BlockingSection.block =>
                            blocks == null
                                ? strings.blockingBlockUnavailable
                                : strings.blockDemoHint,
                          BlockingSection.local =>
                            strings.blockingLocalDescription,
                        },
                        action: Tooltip(
                          message: _section == BlockingSection.local
                              ? strings.hiddenRulesPageTooltip2
                              : strings.blockingManagementPageLabel,
                          child: TextButton.icon(
                            key: const ValueKey('blocking-add'),
                            style: TextButton.styleFrom(
                              minimumSize: const Size(48, 48),
                              padding: EdgeInsets.zero,
                            ),
                            onPressed:
                                (_section == BlockingSection.block &&
                                        blocks != null) ||
                                    (_section == BlockingSection.local &&
                                        localReady) ||
                                    (_section == BlockingSection.mute &&
                                        muteReady)
                                ? _add
                                : null,
                            icon: const AppGlyphIcon(AppGlyph.plus, size: 13),
                            label: Text(
                              strings.blockingManagementPageLabel,
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (_section == BlockingSection.mute) ...[
                            if (!online)
                              Padding(
                                padding: const EdgeInsets.all(16),
                                child: Text(
                                  strings.blockingManagementPageChild2,
                                ),
                              )
                            else if (!signedIn)
                              TextButton(
                                onPressed: () =>
                                    context.push('/settings/account'),
                                child: Text(
                                  strings.blockingManagementPageChild3,
                                ),
                              )
                            else ...[
                              const BlockingMuteStatus(),
                              if (mute.value != null &&
                                  mute.value!.count >= mute.value!.limit)
                                TextButton(
                                  key: const ValueKey(
                                    'blocking-local-fallback',
                                  ),
                                  onPressed: () =>
                                      _select(BlockingSection.local),
                                  child: Text(
                                    strings.blockingManagementPageChild4,
                                  ),
                                ),
                              if (mute.value != null && muteEntries.isEmpty)
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 24,
                                  ),
                                  child: Text(
                                    _search.text.trim().isEmpty
                                        ? strings.blockingManagementPageChild5
                                        : strings.blockingNoMatches,
                                  ),
                                ),
                              for (var i = 0; i < muteEntries.length; i++) ...[
                                if (i > 0) const Divider(height: 1),
                                BlockingEntryRow(
                                  key: ValueKey(
                                    'blocking-mute-row-${muteEntries[i].kind.name}-${muteEntries[i].value}',
                                  ),
                                  title: muteEntries[i].label.isEmpty
                                      ? muteEntries[i].value
                                      : muteEntries[i].label,
                                  subtitle:
                                      muteEntries[i].kind ==
                                          OfficialMuteKind.tag
                                      ? strings.tags
                                      : muteEntries[i].accountName == null
                                      ? 'ID: ${muteEntries[i].value}'
                                      : '@${muteEntries[i].accountName!}',
                                  meta: strings.blockingMuteEffect,
                                  artist:
                                      muteEntries[i].kind ==
                                          OfficialMuteKind.artist
                                      ? Artist(
                                          id: muteEntries[i].value,
                                          name: muteEntries[i].label,
                                          avatarUrl: muteEntries[i].avatarUrl,
                                        )
                                      : null,
                                  onOpen:
                                      muteEntries[i].kind ==
                                          OfficialMuteKind.artist
                                      ? () => context.push(
                                          '/artists/${muteEntries[i].value}',
                                        )
                                      : null,
                                  action: BlockingPill(
                                    label: strings.blockingManagementPageChild6,
                                    onPressed: muteReady
                                        ? () => confirmOfficialMute(
                                            context,
                                            ref,
                                            muteEntries[i],
                                            muted: false,
                                          )
                                        : null,
                                  ),
                                ),
                              ],
                            ],
                            const SizedBox(height: 4),
                            BlockingInfoCard(
                              key: const ValueKey('blocking-note'),
                              note: true,
                              title: strings.blockingMuteNoteTitle,
                              description: strings.blockingMuteNote,
                            ),
                          ],
                          if (_section == BlockingSection.block) ...[
                            if (blocked == null) const SizedBox(height: 8),
                            if (blocked != null) ...[
                              if (blocked.isEmpty)
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 24,
                                  ),
                                  child: Text(
                                    _search.text.isEmpty
                                        ? strings.blockDemoEmpty
                                        : strings.artistListPageTitle3,
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: colors.onSurfaceVariant,
                                    ),
                                  ),
                                ),
                              for (final (index, artist)
                                  in blocked.indexed) ...[
                                if (index > 0) const Divider(height: 1),
                                BlockingEntryRow(
                                  key: ValueKey('blocked-${artist.id}'),
                                  title: artist.name,
                                  subtitle: 'ID: ${artist.id}',
                                  meta: strings.blockDemoArtistHint,
                                  artist: artist,
                                  onOpen: () => context.push(
                                    '/artists/${Uri.encodeComponent(artist.id!)}',
                                  ),
                                  action: BlockingPill(
                                    label: strings.contentMuteRemove,
                                    onPressed: () => confirmDemoBlock(
                                      context,
                                      ref,
                                      artist,
                                      block: false,
                                    ),
                                  ),
                                ),
                              ],
                              const SizedBox(height: 4),
                              BlockingInfoCard(
                                key: const ValueKey('blocking-note'),
                                note: true,
                                tone: const Color(0xfff6c453),
                                title: strings.blockingManagementPageText2,
                                description: strings.blockDemoWorkHint,
                              ),
                            ] else
                              BlockingInfoCard(
                                key: const ValueKey('blocking-unavailable'),
                                note: true,
                                tone: const Color(0xFFF6C453),
                                title: strings.blockingBlockUnavailable,
                                description:
                                    strings.blockingManagementPageChild,
                              ),
                          ],
                          if (_section == BlockingSection.local) ...[
                            const LocalContentStatus(),
                            if (!local.isRestoring &&
                                !local.restoreFailed &&
                                rules.isEmpty)
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 24,
                                ),
                                child: Text(
                                  _search.text.trim().isEmpty
                                      ? strings.hiddenRulesPageChild3
                                      : strings.blockingNoMatches,
                                ),
                              ),
                            if (!local.isRestoring && !local.restoreFailed)
                              for (var i = 0; i < rules.length; i++) ...[
                                if (i > 0) const Divider(height: 1),
                                BlockingEntryRow(
                                  key: ValueKey(
                                    'blocking-local-row-${rules[i].kind.name}-${rules[i].value}',
                                  ),
                                  title: rules[i].label,
                                  subtitle:
                                      '${blockingRuleKindLabel(context, rules[i].kind)}: ${rules[i].value}',
                                  meta: strings.blockingLocalEffect,
                                  onOpen:
                                      rules[i].kind ==
                                              HiddenContentKind.artist &&
                                          RegExp(r'^[1-9]\d*$')
                                              .hasMatch(rules[i].value)
                                      ? () => context.push(
                                          '/artists/${rules[i].value}',
                                        )
                                      : null,
                                  action: BlockingPill(
                                    label: strings.blockingManagementPageChild6,
                                    onPressed: localReady
                                        ? () => _remove(rules[i])
                                        : null,
                                  ),
                                ),
                              ],
                            const SizedBox(height: 4),
                            BlockingInfoCard(
                              key: const ValueKey('blocking-note'),
                              note: true,
                              title: strings.blockingLocalNoteTitle,
                              description: strings.blockingLocalNote,
                              tone: colors.outline,
                            ),
                            MergeSemantics(
                              child: ListTile(
                                key: const ValueKey('local-hide-ai'),
                                contentPadding: EdgeInsets.zero,
                                title: Text(
                                  strings.contentPreferencesPageTitle8,
                                  style: const TextStyle(fontSize: 13),
                                ),
                                subtitle: Text(
                                  strings.contentPreferencesPageSubtitle6,
                                  style: TextStyle(
                                    fontSize: 11,
                                    height: 1.45,
                                    color: colors.onSurfaceVariant,
                                  ),
                                ),
                                onTap: localReady
                                    ? () => ref
                                          .read(
                                            contentControlsProvider.notifier,
                                          )
                                          .setPreferences(
                                            hideAi: !local.value.hideAi,
                                          )
                                    : null,
                                trailing: AppSwitch(
                                  value: local.value.hideAi,
                                  onChanged: localReady
                                      ? (v) => ref
                                            .read(
                                              contentControlsProvider.notifier,
                                            )
                                            .setPreferences(hideAi: v)
                                      : null,
                                ),
                              ),
                            ),
                          ],
                          if (_section != BlockingSection.block ||
                              blocks != null)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              child: Text(
                                _section == BlockingSection.local
                                    ? strings.blockingLocalFooter
                                    : _section == BlockingSection.mute
                                    ? strings.blockingMuteFooter
                                    : strings.blockingRuleCount(
                                        title,
                                        blocks!.length,
                                      ),
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 9,
                                  color: colors.onSurfaceVariant,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
