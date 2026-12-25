import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/theme/app_press.dart';
import '../../../shared/widgets/app_image.dart';
import '../../../shared/widgets/modal_action_session.dart';
import '../../artworks/application/artwork_providers.dart';
import '../../artworks/presentation/widgets/artwork_image.dart';
import '../../content_control/application/content_control_providers.dart';
import '../application/spotlight_detail_providers.dart';
import '../domain/spotlight.dart';
import '../domain/spotlight_link_actions.dart';
import 'spotlight_share_sheet.dart';

class SpotlightDetailPage extends ConsumerStatefulWidget {
  const SpotlightDetailPage({required this.id, this.article, super.key});
  final String id;
  final SpotlightArticle? article;
  @override
  ConsumerState<SpotlightDetailPage> createState() =>
      _SpotlightDetailPageState();
}

class _SpotlightDetailPageState extends ConsumerState<SpotlightDetailPage> {
  late Object _seedScope = ref.read(spotlightSourceScopeProvider);
  late SpotlightArticle? _seed = validSpotlightSeed(widget.id, widget.article);
  @override
  void didUpdateWidget(covariant SpotlightDetailPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.id != widget.id ||
        !identical(oldWidget.article, widget.article)) {
      _seedScope = ref.read(spotlightSourceScopeProvider);
      _seed = validSpotlightSeed(widget.id, widget.article);
    }
  }

  @override
  Widget build(BuildContext context) {
    final source = ref.watch(spotlightSourceScopeProvider);
    if (source != _seedScope) _seed = null;
    return _SpotlightDetail(
      key: ValueKey((widget.id, ref.watch(spotlightDetailScopeProvider))),
      id: widget.id,
      seed: _seed,
    );
  }
}

class _SpotlightDetail extends ConsumerStatefulWidget {
  const _SpotlightDetail({required this.id, this.seed, super.key});
  final String id;
  final SpotlightArticle? seed;
  @override
  ConsumerState<_SpotlightDetail> createState() => _SpotlightDetailState();
}

class _SpotlightDetailState extends ConsumerState<_SpotlightDetail>
    with WidgetsBindingObserver {
  bool _works = false, _refresh = false, _busy = false;
  String? _notice;
  bool _retry = false;
  Timer? _timer;
  final _scroll = ScrollController();
  late final ProviderContainer _container;
  late final Object _scope;
  ModalRoute<dynamic>? _route;
  SpotlightArticle? _article;
  ModalActionSession? _browserAction, _shareSession;
  int _generation = 0;

  bool get _sourceValid =>
      mounted &&
      _route?.isActive == true &&
      _scope == _container.read(spotlightDetailScopeProvider);
  bool get _active =>
      _sourceValid &&
      _route!.isCurrent &&
      (WidgetsBinding.instance.lifecycleState == null ||
          WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed);

  @override
  void initState() {
    super.initState();
    _container = ProviderScope.containerOf(context, listen: false);
    _scope = _container.read(spotlightDetailScopeProvider);
    WidgetsBinding.instance.addObserver(this);
  }

  // The page owns browser feedback. Covering it with its own share sheet
  // cancels only the page action, leaving the sheet independently usable.
  void _clearBrowser() {
    _generation++;
    _browserAction?.dispose();
    _browserAction = null;
    _timer?.cancel();
    _busy = false;
    _notice = null;
    _retry = false;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    setState(() {
      _generation++;
      if (_retry) _clearBrowser();
      // Launchers may acknowledge just before sending the app to the background.
      if (_notice != null) {
        _timer?.cancel();
        if (state == AppLifecycleState.resumed) _expireNotice();
      }
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _clearBrowser();
    _shareSession?.invalidate();
    _scroll.dispose();
    super.dispose();
  }

  VoidCallback _guard(VoidCallback action) {
    final generation = _generation;
    return () {
      if (_active && generation == _generation) action();
    };
  }

  ModalActionSession _sessionFor(SpotlightArticle article) =>
      ModalActionSession(
        sourceIsValid: () =>
            _sourceValid && !_works && identical(article, _article),
      );

  Future<void> _share(SpotlightArticle article) async {
    if (_shareSession != null || _works || !identical(article, _article)) {
      return;
    }
    setState(_clearBrowser);
    final session = _shareSession = _sessionFor(article);
    try {
      await showSpotlightShare(context, session, article);
    } finally {
      session.dispose();
      _shareSession = null;
    }
  }

  void _back() {
    _clearBrowser();
    if (_works) {
      setState(() => _works = false);
      return;
    }
    if (GoRouter.of(context).canPop()) {
      context.pop();
    } else {
      context.go('/discover');
    }
  }

  void _showWorks() {
    _clearBrowser();
    setState(() => _works = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_active && _works && _scroll.hasClients) _scroll.jumpTo(0);
    });
  }

  void _expireNotice() {
    _timer = Timer(const Duration(seconds: 4), () {
      if (mounted) setState(() => _notice = null);
    });
  }

  Future<void> _browser(SpotlightArticle article) async {
    if (_busy || _works || !identical(article, _article)) return;
    _clearBrowser();
    final session = _browserAction = _sessionFor(article);
    setState(() => _busy = true);
    var result = SpotlightLinkResult.unavailable;
    try {
      result = await session.external(
        () => runSpotlightLink(
          ref.read(spotlightLinksProvider),
          SpotlightLinkAction.browser,
          article,
        ),
      );
    } catch (_) {
      // Keep the summary and offer an explicit retry only on this page.
    }
    if (!identical(_browserAction, session)) return;
    final current = session.current(_route);
    _browserAction = null;
    session.dispose();
    if (!current) {
      if (mounted) setState(_clearBrowser);
      return;
    }
    setState(() {
      _generation++;
      _busy = false;
      _retry = result != SpotlightLinkResult.opened;
      _notice = _retry
          ? context.l10n.spotDetailOpenFailed
          : context.l10n.spotDetailOpened;
      if (!_retry) _expireNotice();
    });
  }

  Future<void> _reload(int generation) async {
    if (!_active || _generation != generation) return;
    _clearBrowser();
    setState(() => _refresh = true);
    ref.invalidate(spotlightDetailProvider(widget.id));
    // For a seeded page the first watch starts on the next build. A read
    // before then would create an unobserved, auto-disposed second request.
    await WidgetsBinding.instance.endOfFrame;
    if (!_active) return;
    try {
      await ref.read(spotlightDetailProvider(widget.id).future);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final value = !_refresh && widget.seed != null
        ? AsyncData(widget.seed!)
        : ref.watch(spotlightDetailProvider(widget.id));
    final article = value.asData?.value;
    _route = ModalRoute.of(context);
    if (!identical(article, _article)) {
      _shareSession?.invalidate();
      _article = article;
      _clearBrowser();
    } else if (_route?.isCurrent != true) {
      _clearBrowser();
    }
    final generation = _generation;
    final large =
        MediaQuery.textScalerOf(context).scale(14) > 21 ||
        MediaQuery.sizeOf(context).width < 350;
    return PopScope(
      canPop: !_works,
      onPopInvokedWithResult: (p, _) {
        if (!p && _active && generation == _generation) _back();
      },
      child: Scaffold(
        appBar: AppBar(
          toolbarHeight: 52,
          titleSpacing: 0,
          leadingWidth: 48,
          leading: IconButton(
            onPressed: _guard(_back),
            tooltip: l.back,
            icon: const Icon(Icons.chevron_left, size: 22),
          ),
          title: Text(
            _works ? l.spotDetailWorks : 'Pixivision',
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
          ),
          actions: article == null || _works
              ? null
              : [
                  IconButton(
                    key: const ValueKey('spot-top-browser'),
                    tooltip: l.spotDetailBrowser,
                    onPressed: _busy ? null : _guard(() => _browser(article)),
                    icon: const Icon(Icons.open_in_new, size: 22),
                  ),
                  IconButton(
                    key: const ValueKey('spot-more'),
                    tooltip: l.novelDetailMore,
                    onPressed: _guard(() => _share(article)),
                    icon: const Icon(Icons.more_horiz, size: 22),
                  ),
                ],
        ),
        bottomNavigationBar: article == null || _works
            ? null
            : _bottom(article, large),
        body: value.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, _) => _failure(generation),
          data: (a) => Column(
            children: [
              Expanded(
                child: RefreshIndicator(
                  onRefresh: () => _reload(generation),
                  child: ListView(
                    controller: _scroll,
                    key: ValueKey(_works),
                    physics: const AlwaysScrollableScrollPhysics(),
                    children: _works
                        ? [
                            Padding(
                              key: const ValueKey('spot-works-heading'),
                              padding: const EdgeInsets.fromLTRB(
                                20,
                                20,
                                20,
                                16,
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    a.title.isEmpty
                                        ? l.spotDetailTitle
                                        : a.title,
                                    style: const TextStyle(
                                      fontSize: 20,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  Text(
                                    _ids(a).isEmpty
                                        ? l.spotDetailWorksUnknown
                                        : l.spotDetailKnownWorks(
                                            _ids(a).length.toString(),
                                          ),
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (_ids(a).isNotEmpty) _grid(a, large),
                            Padding(
                              padding: const EdgeInsets.all(24),
                              child: Text(
                                l.spotDetailKnownOnly,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSurfaceVariant,
                                ),
                              ),
                            ),
                          ]
                        : [_hero(a, large), _body(a, large)],
                  ),
                ),
              ),
              if (_notice != null && !_works)
                SafeArea(
                  top: false,
                  bottom: false,
                  minimum: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                  child: Semantics(
                    liveRegion: true,
                    child: Container(
                      key: const ValueKey('spot-notice'),
                      constraints: const BoxConstraints(minHeight: 48),
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      decoration: BoxDecoration(
                        color: const Color(0xFF1F2430),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            _retry
                                ? Icons.error_outline
                                : Icons.check_circle_outline,
                            color: _retry
                                ? const Color(0xFFFF4F5D)
                                : const Color(0xFF3BC7AA),
                            size: 16,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _notice!,
                              style: const TextStyle(
                                fontSize: 10,
                                color: Colors.white,
                              ),
                            ),
                          ),
                          if (_retry)
                            TextButton(
                              key: const ValueKey('spot-browser-retry'),
                              onPressed: _busy
                                  ? null
                                  : _guard(() => _browser(a)),
                              child: Text(
                                l.retry,
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: Color(0xFF92B1FF),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  List<String> _ids(SpotlightArticle a) =>
      a.relatedArtworkIds.where((id) => id.trim().isNotEmpty).toSet().toList();
  Widget _hero(SpotlightArticle a, bool large) {
    final l = context.l10n;
    return SizedBox(
      key: const ValueKey('spot-detail-hero'),
      height: large ? 340 : 250,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (a.thumbnail != null)
            AppImage(uri: a.thumbnail)
          else
            const ColoredBox(color: Color(0xFF656D78)),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Colors.transparent, Color(0xCC000000)],
              ),
            ),
          ),
          Align(
            alignment: Alignment.bottomLeft,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFF2F6BFF),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          a.category.isEmpty
                              ? l.spotDetailCategory
                              : a.category,
                          style: const TextStyle(
                            fontSize: 10,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      if (a.publishedAt != null)
                        Text(
                          _date(a.publishedAt!),
                          style: const TextStyle(
                            fontSize: 9,
                            color: Colors.white,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    a.title.isEmpty ? l.spotDetailTitle : a.title,
                    maxLines: large ? 3 : 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 20,
                      height: 1.45,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Pixivision',
                    style: TextStyle(fontSize: 9, color: Colors.white),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _body(SpotlightArticle a, bool large) {
    final l = context.l10n, ids = _ids(a);
    return Padding(
      key: const ValueKey('spot-detail-body'),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            a.body?.trim().isNotEmpty == true
                ? a.body!
                : l.spotDetailOnlineBody,
            style: TextStyle(
              fontSize: 10,
              height: 1.65,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Icon(
                Icons.public,
                size: 28,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Pixivision',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (a.publishedAt != null)
                      Text(
                        _date(a.publishedAt!),
                        style: TextStyle(
                          fontSize: 10,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                  ],
                ),
              ),
              IconButton(
                key: const ValueKey('spot-original'),
                tooltip: l.spotDetailBrowser,
                onPressed: _busy ? null : _guard(() => _browser(a)),
                icon: const Icon(Icons.open_in_new, size: 16),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: Text(
                  l.spotDetailWorks,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              TextButton(
                key: const ValueKey('spot-all-works'),
                onPressed: _guard(_showWorks),
                child: Text(
                  l.spotDetailAllWorks,
                  style: const TextStyle(fontSize: 10),
                ),
              ),
            ],
          ),
          if (ids.isEmpty)
            Text(
              l.spotDetailWorksUnknown,
              style: TextStyle(
                fontSize: 10,
                height: 1.6,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            )
          else if (large)
            for (final id in ids.take(3))
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: SpotlightWorkCard(id: id, compact: false),
              )
          else
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (var i = 0; i < ids.take(3).length; i++) ...[
                  if (i > 0) const SizedBox(width: 8),
                  Expanded(child: SpotlightWorkCard(id: ids[i], compact: true)),
                ],
              ],
            ),
          const SizedBox(height: 18),
          Text(
            l.spotDetailKnownOnly,
            style: TextStyle(
              fontSize: 10,
              height: 1.4,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  Widget _grid(SpotlightArticle a, bool large) {
    final ids = _ids(a);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        children: [
          for (var i = 0; i < ids.length; i += large ? 1 : 2)
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: SpotlightWorkCard(id: ids[i], compact: false),
                  ),
                  if (!large) ...[
                    const SizedBox(width: 12),
                    Expanded(
                      child: i + 1 < ids.length
                          ? SpotlightWorkCard(id: ids[i + 1], compact: false)
                          : const SizedBox.shrink(),
                    ),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _bottom(SpotlightArticle a, bool large) {
    final l = context.l10n;
    Widget action(String key, String text, IconData icon, VoidCallback onTap) =>
        TextButton(
          key: ValueKey(key),
          onPressed: onTap,
          style: TextButton.styleFrom(
            minimumSize: const Size(48, 48),
            padding: const EdgeInsets.symmetric(horizontal: 4),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 19,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
              Text(
                text,
                style: TextStyle(
                  fontSize: 10,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        );
    final actions = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        action(
          'spot-works',
          l.spotDetailWorksAction,
          Icons.photo_library_outlined,
          _guard(_showWorks),
        ),
        action(
          'spot-share',
          l.novelDetailShare,
          Icons.share_outlined,
          _guard(() => _share(a)),
        ),
      ],
    );
    final browser = FilledButton(
      key: const ValueKey('spot-browser'),
      onPressed: _busy ? null : _guard(() => _browser(a)),
      style: FilledButton.styleFrom(
        minimumSize: const Size(97, 48),
        padding: const EdgeInsets.symmetric(horizontal: 8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.open_in_new, size: 14),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              _busy ? l.spotDetailOpening : l.spotDetailBrowser,
              style: const TextStyle(fontSize: 12),
            ),
          ),
        ],
      ),
    );
    return Container(
      key: const ValueKey('spot-bottom'),
      color: Theme.of(context).colorScheme.surface,
      padding: EdgeInsets.fromLTRB(
        16,
        12,
        16,
        MediaQuery.paddingOf(context).bottom,
      ),
      child: large
          ? Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                actions,
                SizedBox(width: double.infinity, child: browser),
              ],
            )
          : Row(children: [actions, const Spacer(), browser]),
    );
  }

  Widget _failure(int generation) {
    final l = context.l10n;
    return SafeArea(
      top: false,
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: const BoxDecoration(
                  color: Color(0xFFEDF0F5),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.cloud_off_outlined,
                  size: 28,
                  color: Color(0xFF656D78),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                l.spotDetailFailed,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                l.spotDetailFailedBody,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 10),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: 220,
                child: FilledButton(
                  key: const ValueKey('spot-reload'),
                  onPressed: () => _reload(generation),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                  ),
                  child: Text(l.novelReload),
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: 220,
                child: TextButton(
                  key: const ValueKey('spot-discover'),
                  onPressed: _guard(() => context.go('/discover')),
                  style: TextButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                    backgroundColor: Theme.of(context)
                        .colorScheme
                        .surfaceContainerLow,
                    foregroundColor: Theme.of(context).colorScheme.onSurface,
                  ).withoutPressOverlay(),
                  child: Text(l.spotDetailDiscover),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

String _date(DateTime d) =>
    '${d.year}.${d.month.toString().padLeft(2, '0')}.${d.day.toString().padLeft(2, '0')}';

class SpotlightWorkCard extends ConsumerWidget {
  const SpotlightWorkCard({required this.id, required this.compact, super.key});
  final String id;
  final bool compact;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    return ref
        .watch(artworkProvider(id))
        .when(
          loading: () => const SizedBox(
            height: 78,
            child: Center(child: CircularProgressIndicator()),
          ),
          error: (_, _) => TextButton(
            key: ValueKey('spot-work-retry-$id'),
            onPressed: () => ref.invalidate(artworkProvider(id)),
            child: Text(l.spotDetailWorkRetry),
          ),
          data: (d) {
            final work = d.artwork,
                gate = ref.watch(artworkContentGateProvider(d.artwork));
            if (work.id != id || gate != null) {
              return SizedBox(
                height: compact ? 78 : 178,
                child: Center(
                  child: Text(
                    l.spotDetailWorkHidden,
                    style: const TextStyle(fontSize: 12),
                  ),
                ),
              );
            }
            return InkWell(
              key: ValueKey('spot-work-$id'),
              onTap: () {
                if (ref.read(artworkContentGateProvider(work)) == null) {
                  context.push('/artworks/${Uri.encodeComponent(id)}');
                }
              },
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: SizedBox(
                      width: double.infinity,
                      height: compact ? 78 : 178,
                      child: ArtworkImage(artwork: work),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    work.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: compact ? 9 : 14),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    work.artist.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: compact ? 10 : 12,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            );
          },
        );
  }
}
