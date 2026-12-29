import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/widgets/app_glyph.dart';
import '../application/blocking_search.dart';
import '../../artists/domain/artist_preview.dart';
import '../../artists/presentation/artist_browse_chrome.dart';
import '../../auth/application/auth_providers.dart';
import '../application/blocking_scope.dart';
import '../application/demo_blocks.dart';
import 'artist_block_banner.dart';
import '../application/content_control_providers.dart';
import '../application/official_mute_provider.dart';
import '../domain/content_controls.dart';
import '../domain/official_mute.dart';
import 'blocking_components.dart';
import 'blocking_dialogs.dart';
import 'content_settings_components.dart';

enum BlockingTarget { artist, artistId, tag, artwork }

String blockingRuleKindLabel(BuildContext context, HiddenContentKind kind) =>
    switch (kind) {
      HiddenContentKind.artist => context.l10n.blockingManagementPageContent2,
      HiddenContentKind.tag => context.l10n.tags,
      HiddenContentKind.artwork => context.l10n.bookmarkTagCreatePageChild5,
    };
Future<void> openBlockingAdd(
  BuildContext context, {
  required BlockingSection section,
}) async {
  if (GoRouter.maybeOf(context) != null) {
    await context.push<void>(
      '/settings/content/hidden/add?section=${section.name}',
    );
  } else {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(builder: (_) => BlockingAddPage(section: section)),
    );
  }
}

class BlockingAddPage extends StatelessWidget {
  const BlockingAddPage({this.section = BlockingSection.local, super.key});
  final BlockingSection section;
  @override
  Widget build(BuildContext context) => BlockingTheme(
    child: BlockingScopeGuard(child: _BlockingAddBody(section: section)),
  );
}

class _BlockingAddBody extends ConsumerStatefulWidget {
  const _BlockingAddBody({required this.section});
  final BlockingSection section;
  @override
  ConsumerState<_BlockingAddBody> createState() => _BlockingAddBodyState();
}

class _BlockingAddBodyState extends ConsumerState<_BlockingAddBody> {
  late BlockingSection _section = widget.section;
  BlockingTarget _target = BlockingTarget.artist;
  final _input = TextEditingController();
  final _scroll = ScrollController();
  late final Object _scope = ref.read(blockingScopeProvider);
  Timer? _debounce;
  String _word = '';
  bool _busy = false;
  @override
  void dispose() {
    _debounce?.cancel();
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _changed(String value) {
    _debounce?.cancel();
    setState(() {
      if (value.trim().isEmpty) _word = '';
    });
    if (_target == BlockingTarget.artist && value.trim().isNotEmpty) {
      _debounce = Timer(const Duration(milliseconds: 300), () {
        if (mounted) setState(() => _word = value.trim());
      });
    }
  }

  void _submit(String value) {
    _debounce?.cancel();
    setState(() => _word = value.trim());
  }

  void _setTarget(BlockingTarget target) {
    if (!mounted || _scope != ref.read(blockingScopeProvider)) return;
    _debounce?.cancel();
    setState(() {
      _target = target;
      _word = '';
      _input.clear();
    });
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  HiddenContentKind get _localKind => switch (_target) {
    BlockingTarget.artist ||
    BlockingTarget.artistId => HiddenContentKind.artist,
    BlockingTarget.tag => HiddenContentKind.tag,
    BlockingTarget.artwork => HiddenContentKind.artwork,
  };
  bool _already(String value) => _section == BlockingSection.block
      ? ref.read(demoBlocksProvider)?.containsKey(value) == true
      : _section == BlockingSection.local
      ? ref
            .read(contentControlsProvider)
            .value
            .rules
            .contains(HiddenContentRule(kind: _localKind, value: value))
      : ref
                .read(officialMuteProvider)
                .value
                ?.contains(
                  OfficialMuteEntry(
                    kind: _target == BlockingTarget.tag
                        ? OfficialMuteKind.tag
                        : OfficialMuteKind.artist,
                    value: value,
                    label: value,
                  ),
                ) ==
            true;
  bool get _ready {
    if (_busy) return false;
    if (_section == BlockingSection.block) {
      return ref.read(demoBlocksProvider) != null;
    }
    if (_section == BlockingSection.local) {
      final s = ref.read(contentControlsProvider);
      return !s.isRestoring && !s.isSaving && !s.restoreFailed;
    }
    final s = ref.read(officialMuteProvider);
    return ref.read(currentUserIdProvider) != null &&
        s.value != null &&
        !s.isLoading &&
        !s.isSaving &&
        !s.needsVerification &&
        s.value!.count < s.value!.limit;
  }

  Future<void> _add(
    String value,
    String label, {
    ArtistPreview? preview,
  }) async {
    if (!_ready || _already(value)) return;
    final scope = ref.read(blockingScopeProvider),
        kind = _localKind,
        section = _section;
    setState(() => _busy = true);
    if (section == BlockingSection.block) {
      if (preview != null && preview.artist.id == value) {
        await confirmDemoBlock(context, ref, preview.artist, block: true);
      }
      if (!mounted || scope != ref.read(blockingScopeProvider)) return;
    } else if (section == BlockingSection.local) {
      final saved = await ref
          .read(contentControlsProvider.notifier)
          .addRule(HiddenContentRule(kind: kind, value: value, label: label));
      if (!mounted || scope != ref.read(blockingScopeProvider)) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            saved
                ? context.l10n.artworkContentMenuContent2
                : context.l10n.artworkContentMenuContent3,
          ),
        ),
      );
    } else {
      await confirmOfficialMute(
        context,
        ref,
        OfficialMuteEntry(
          kind: _target == BlockingTarget.tag
              ? OfficialMuteKind.tag
              : OfficialMuteKind.artist,
          value: value,
          label: label,
          accountName: preview?.accountName,
          avatarUrl: preview?.artist.avatarUrl,
        ),
      );
      if (!mounted || scope != ref.read(blockingScopeProvider)) return;
    }
    setState(() => _busy = false);
  }

  String _targetLabel(BlockingTarget t) => switch (t) {
    BlockingTarget.artist => context.l10n.blockingManagementPageChild9,
    BlockingTarget.artistId => context.l10n.blockingArtistId,
    BlockingTarget.tag => context.l10n.blockingManagementPageChild10,
    BlockingTarget.artwork => context.l10n.blockingArtworkId,
  };
  @override
  Widget build(BuildContext context) {
    final strings = context.l10n, colors = Theme.of(context).colorScheme;
    final local = ref.watch(contentControlsProvider),
        mute = ref.watch(officialMuteProvider);
    final online = ref.watch(officialMuteRepositoryProvider) != null,
        signedIn = ref.watch(currentUserIdProvider) != null;
    final previewBlock =
        _section == BlockingSection.block &&
        ref.watch(demoBlocksProvider) != null;
    final input = _input.text.trim();
    final query =
        _target == BlockingTarget.artist &&
            _word.isNotEmpty &&
            (_section != BlockingSection.block || previewBlock)
        ? (_word, _scope)
        : null;
    final results = query == null
        ? null
        : ref.watch(blockingArtistSearchProvider(query));
    final limited =
        _section == BlockingSection.mute &&
        mute.value != null &&
        mute.value!.count >= mute.value!.limit;
    final valid =
        input.isNotEmpty &&
        (_target == BlockingTarget.tag ||
            RegExp(r'^[1-9]\d*$').hasMatch(input));
    final title = _section == BlockingSection.local
        ? strings.blockingAddLocal
        : _section == BlockingSection.block
        ? strings.blockDemoAdd
        : strings.blockingManagementPageChildren2;
    final controlsBusy =
        _busy ||
        (_section == BlockingSection.local ? local.isSaving : mute.isSaving);
    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ArtistBrowseHeader(
              key: const ValueKey('blocking-add-header'),
              title: title,
              actions: [
                if (_section != BlockingSection.block)
                  PopupMenuButton<BlockingTarget>(
                    key: const ValueKey('blocking-target-menu'),
                    tooltip: strings.blockingTargetMenu,
                    enabled: !controlsBusy,
                    color: colors.brightness == Brightness.dark
                        ? colors.surfaceContainerHighest
                        : colors.surface,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    icon: const AppGlyphIcon(AppGlyph.sliders, size: 20),
                    initialValue: _target,
                    onSelected: _setTarget,
                    itemBuilder: (_) => [
                      for (final t in BlockingTarget.values)
                        if (_section == BlockingSection.local ||
                            t != BlockingTarget.artwork)
                          PopupMenuItem(
                            value: t,
                            child: BlockingScopeGuard(
                              expectedScope: _scope,
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Flexible(
                                    child: Text(
                                      _targetLabel(t),
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w500,
                                        color: t == _target
                                            ? colors.primary
                                            : colors.onSurface,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  if (t == _target)
                                    AppGlyphIcon(
                                      AppGlyph.check,
                                      size: 16,
                                      color: colors.primary,
                                    ),
                                ],
                              ),
                            ),
                          ),
                    ],
                  ),
              ],
            ),
            Expanded(
              child: ListView(
                controller: _scroll,
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                children: [
                  BlockingSearch(
                    key: const ValueKey('blocking-add-search'),
                    controller: _input,
                    hint: _target == BlockingTarget.artist
                        ? strings.blockingManagementPageLabelText
                        : _targetLabel(_target),
                    enabled:
                        !controlsBusy &&
                        (_section != BlockingSection.block || previewBlock),
                    onChanged: _changed,
                    onSubmitted: _submit,
                  ),
                  if (_section == BlockingSection.block)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Text(
                        previewBlock
                            ? strings.blockDemoHint
                            : strings.blockingBlockUnavailable,
                        style: TextStyle(
                          fontSize: 11,
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    )
                  else if (_section == BlockingSection.local) ...[
                    Padding(
                      key: const ValueKey('blocking-add-local-info'),
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        alignment: WrapAlignment.spaceBetween,
                        children: [
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 6,
                                height: 6,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: colors.outline,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  strings.blockingLocalDescription,
                                  style: TextStyle(
                                    fontSize: 10,
                                    height: 14 / 10,
                                    color: colors.onSurfaceVariant,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          Text(
                            strings.blockingAddedCount(
                              local.value.rules.length,
                            ),
                            style: TextStyle(
                              fontSize: 9,
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const LocalContentStatus(),
                  ] else ...[
                    BlockingInfoCard(
                      key: const ValueKey('blocking-add-info'),
                      title: strings.blockingManagementPageText,
                      action: mute.value == null
                          ? null
                          : Text(
                              limited
                                  ? '${mute.value!.count} / ${mute.value!.limit}'
                                  : strings.blockingAddedCount(
                                      mute.value!.count,
                                    ),
                              style: TextStyle(
                                fontSize: 10,
                                height: 1.4,
                                color: limited
                                    ? colors.error
                                    : colors.onSurfaceVariant,
                                fontWeight: limited
                                    ? FontWeight.w600
                                    : FontWeight.w400,
                              ),
                            ),
                      description: mute.value == null
                          ? strings.blockingManagementPageChildren
                          : strings.blockingQuota(
                              mute.value!.count,
                              mute.value!.limit,
                            ),
                    ),
                    const BlockingMuteStatus(),
                    if (!online)
                      Text(strings.blockingManagementPageChild2)
                    else if (!signedIn)
                      TextButton(
                        onPressed: () => context.push('/settings/account'),
                        child: Text(strings.blockingManagementPageChild3),
                      ),
                    if (limited) ...[
                      const SizedBox(height: 4),
                      BlockingLimitCard(
                        key: const ValueKey('blocking-limit'),
                        limit: mute.value!.limit,
                        onOpen: controlsBusy
                            ? null
                            : () => showBlockingPremium(context),
                      ),
                    ],
                  ],
                  if (_section != BlockingSection.block &&
                      _target != BlockingTarget.artist) ...[
                    const SizedBox(height: 12),
                    Text(
                      _target == BlockingTarget.tag
                          ? strings.hiddenRulesPageHelperText
                          : strings.hiddenRulesPageHelperText2,
                      style: TextStyle(
                        fontSize: 11,
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 12),
                    FilledButton(
                      key: const ValueKey('blocking-add-value'),
                      onPressed: valid && _ready && !_already(input)
                          ? () => _add(input, input)
                          : null,
                      child: Text(
                        valid && _already(input)
                            ? strings.blockingAlreadyAdded
                            : strings.blockingManagementPageLabel,
                      ),
                    ),
                  ],
                  if ((_section != BlockingSection.block || previewBlock) &&
                      _target == BlockingTarget.artist) ...[
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        alignment: WrapAlignment.spaceBetween,
                        children: [
                          Text(
                            strings.blockingSearchResults,
                            style: TextStyle(
                              fontSize: 10,
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                          if (results?.hasLoaded == true)
                            Text(
                              strings.blockingLoadedCount(
                                results!.items.length,
                              ),
                              style: TextStyle(
                                fontSize: 9,
                                color: colors.onSurfaceVariant,
                              ),
                            ),
                        ],
                      ),
                    ),
                    if (query == null)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        child: Text(
                          strings.blockingSearchPrompt,
                          style: TextStyle(
                            fontSize: 12,
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ),
                    if (results?.isInitialLoading == true ||
                        results?.isRefreshing == true)
                      const LinearProgressIndicator(),
                    if (results?.initialError != null ||
                        results?.refreshError != null)
                      TextButton(
                        key: const ValueKey('blocking-search-retry'),
                        onPressed: controlsBusy
                            ? null
                            : () => ref
                                  .read(
                                    blockingArtistSearchProvider(query!)
                                        .notifier,
                                  )
                                  .refresh(),
                        child: Text(strings.blockingSearchRetry),
                      ),
                    if (results?.hasLoaded == true && results!.items.isEmpty)
                      Text(strings.artistListPageTitle3),
                    if (results != null)
                      for (var i = 0; i < results.items.length; i++) ...[
                        if (i > 0) const Divider(height: 1),
                        BlockingEntryRow(
                          key: ValueKey(
                            'blocking-result-${results.items[i].artist.id!}',
                          ),
                          compact: true,
                          title: results.items[i].artist.name,
                          subtitle: results.items[i].accountName == null
                              ? 'ID: ${results.items[i].artist.id!}'
                              : '@${results.items[i].accountName!}',
                          artist: results.items[i].artist,
                          action: BlockingPill(
                            key: ValueKey(
                              'blocking-add-artist-${results.items[i].artist.id!}',
                            ),
                            primary: true,
                            label: _already(results.items[i].artist.id!)
                                ? strings.blockingAlreadyAdded
                                : limited
                                ? strings.blockingAtLimit
                                : strings.blockingManagementPageLabel,
                            onPressed:
                                _ready && !_already(results.items[i].artist.id!)
                                ? () => _add(
                                    results.items[i].artist.id!,
                                    results.items[i].artist.name,
                                    preview: results.items[i],
                                  )
                                : null,
                          ),
                        ),
                      ],
                    if (results?.isLoadingMore == true)
                      const LinearProgressIndicator(),
                    if (results?.loadMoreError != null)
                      Text(strings.blockingAppendFailed),
                    if (results?.canLoadMore == true)
                      TextButton(
                        key: const ValueKey('blocking-search-more'),
                        onPressed: controlsBusy
                            ? null
                            : () => ref
                                  .read(
                                    blockingArtistSearchProvider(query!)
                                        .notifier,
                                  )
                                  .loadMore(),
                        child: Text(
                          results?.loadMoreError == null
                              ? strings.blockingManagementPageChild13
                              : strings.retry,
                        ),
                      ),
                    if (results?.cursorLoopDetected == true)
                      Text(strings.blockingCursorStopped),
                    if (query != null && !limited)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Text(
                          strings.blockingSearchHintFooter,
                          style: TextStyle(
                            fontSize: 9,
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ),
                  ],
                  if (limited)
                    TextButton(
                      key: const ValueKey('blocking-add-local-fallback'),
                      style: TextButton.styleFrom(
                        alignment: Alignment.centerLeft,
                        padding: EdgeInsets.zero,
                        minimumSize: const Size(48, 48),
                      ),
                      onPressed: controlsBusy
                          ? null
                          : () {
                              setState(() => _section = BlockingSection.local);
                              if (_scroll.hasClients) _scroll.jumpTo(0);
                            },
                      child: Row(
                        children: [
                          Flexible(
                            child: Text(
                              strings.blockingManagementPageChild4,
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                          const AppGlyphIcon(AppGlyph.chevronRight, size: 12),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
