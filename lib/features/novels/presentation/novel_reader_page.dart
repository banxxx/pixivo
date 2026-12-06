import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../artworks/application/artwork_account_scope.dart';
import '../../artworks/application/artwork_providers.dart';
import '../../artworks/presentation/widgets/artwork_image.dart';
import '../application/novel_providers.dart';
import '../application/novel_reading_providers.dart';
import '../domain/novel.dart';
import '../domain/novel_reading.dart';
import 'novel_widgets.dart';

class NovelReaderPage extends ConsumerWidget {
  const NovelReaderPage({required this.id, super.key});
  final String id;
  @override
  Widget build(BuildContext context, WidgetRef ref) => ref
      .watch(novelDetailProvider(id))
      .when(
        loading: () => _frame(const Center(child: CircularProgressIndicator())),
        error: (error, _) => _frame(
          NovelError(error, () => ref.invalidate(novelDetailProvider(id))),
        ),
        data: (novel) => ref.watch(novelGateProvider(novel)) == null
            ? _DocumentLoader(novel: novel)
            : Scaffold(
                appBar: AppBar(title: Text(context.l10n.novelReaderPageTitle)),
                body: NovelGate(
                  novel: novel,
                  builder: (_) => _DocumentLoader(novel: novel),
                ),
              ),
      );
  Widget _frame(Widget child) => Scaffold(
    appBar: AppBar(title: Text(defaultAppStrings.novelReaderPageTitle)),
    body: child,
  );
}

class _DocumentLoader extends ConsumerWidget {
  const _DocumentLoader({required this.novel});
  final Novel novel;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reading = ref.watch(novelReadingProvider);
    if (reading.library == null) {
      return Scaffold(
        appBar: AppBar(title: Text(context.l10n.novelReaderPageTitle)),
        body: reading.isLoading
            ? const Center(child: CircularProgressIndicator())
            : NovelError(
                reading.failure,
                () => ref.invalidate(novelReadingProvider),
              ),
      );
    }
    return ref
        .watch(novelDocumentProvider(novel.id))
        .when(
          loading: () => Scaffold(
            appBar: AppBar(title: Text(novel.title)),
            body: const Center(child: CircularProgressIndicator()),
          ),
          error: (error, _) => Scaffold(
            appBar: AppBar(title: Text(novel.title)),
            body: NovelError(
              error,
              () => ref.invalidate(novelDocumentProvider(novel.id)),
            ),
          ),
          data: (document) => _Reader(
            key: ValueKey((
              novel.id,
              document.fingerprint,
              ref.watch(artworkAccountScopeProvider),
            )),
            novel: novel,
            document: document,
          ),
        );
  }
}

/// Bounded presentation sections, with every anchor still in source coordinates.
List<List<int>> novelReadingSections(NovelDocument document) {
  final sections = <List<int>>[];
  var current = <int>[];
  var length = 0;
  void flush() {
    if (current.isNotEmpty) {
      sections.add(current);
      current = [];
      length = 0;
    }
  }

  for (var index = 0; index < document.blocks.length; index++) {
    final block = document.blocks[index];
    if (block.kind == NovelBlockKind.pageBreak ||
        block.kind == NovelBlockKind.heading && length > 0 ||
        length + block.text.length > 1400) {
      flush();
    }
    current.add(index);
    length += block.text.length;
  }
  flush();
  return sections;
}

class _Reader extends ConsumerStatefulWidget {
  const _Reader({required this.novel, required this.document, super.key});
  final Novel novel;
  final NovelDocument document;
  @override
  ConsumerState<_Reader> createState() => _ReaderState();
}

class _ReaderState extends ConsumerState<_Reader> with WidgetsBindingObserver {
  late final List<List<int>> _sections;
  late final PageController _pages;
  late final ArtworkAccountScope _scope;
  late int _section, _anchor, _targetAnchor;
  bool _controls = true, _completed = false, _changed = false;
  (Size, TextScaler)? _layout;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _scope = ref.read(artworkAccountScopeProvider);
    _sections = novelReadingSections(widget.document);
    final previous = ref
        .read(novelReadingProvider)
        .library
        ?.forNovel(widget.novel.id);
    _changed =
        previous != null && previous.fingerprint != widget.document.fingerprint;
    _anchor = previous == null || _changed
        ? 0
        : widget.document.blockAt(previous.offset);
    _targetAnchor = _anchor;
    _completed = previous?.completed == true && !_changed;
    _section = _sections.indexWhere((section) => section.contains(_anchor));
    if (_section < 0) _section = 0;
    _pages = PageController(initialPage: _section);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _save();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final layout = (
      MediaQuery.sizeOf(context),
      MediaQuery.textScalerOf(context),
    );
    if (_layout != null && _layout != layout) _targetAnchor = _anchor;
    _layout = layout;
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _pages.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) _save();
  }

  Future<bool> _save() async {
    if (!mounted || ref.read(artworkAccountScopeProvider) != _scope) {
      return false;
    }
    return ref
        .read(novelReadingProvider.notifier)
        .record(
          NovelProgress(
            novel: widget.novel,
            offset: widget.document.blocks[_anchor].offset,
            fingerprint: widget.document.fingerprint,
            updatedAt: DateTime.now().toUtc(),
            completed: _completed,
          ),
        );
  }

  void _jump(int block) {
    final section = _sections.indexWhere((section) => section.contains(block));
    if (section < 0) return;
    setState(() {
      _anchor = block;
      _targetAnchor = block;
      _section = section;
      _completed = false;
    });
    _pages.jumpToPage(section);
    unawaited(_save());
  }

  Future<void> _toc() async {
    final block = await showModalBottomSheet<int>(
      context: context,
      useSafeArea: true,
      builder: (context) => ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            context.l10n.novelReaderPageChildren,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          ListTile(
            title: Text(context.l10n.novelReaderPageTitle2),
            onTap: () => Navigator.pop(context, 0),
          ),
          for (var i = 0; i < widget.document.blocks.length; i++)
            if ({
              NovelBlockKind.heading,
              NovelBlockKind.pageBreak,
            }.contains(widget.document.blocks[i].kind))
              ListTile(
                title: Text(
                  widget.document.blocks[i].kind == NovelBlockKind.heading
                      ? (widget.document.blocks[i].text.isEmpty
                            ? context.l10n.novelReaderPageTitle3
                            : widget.document.blocks[i].text)
                      : context.l10n.novelReaderPageTitle4(
                          (_sections.indexWhere((s) => s.contains(i)) + 1)
                              .toString(),
                        ),
                ),
                onTap: () => Navigator.pop(context, i),
              ),
        ],
      ),
    );
    if (mounted && block != null) _jump(block);
  }

  Future<void> _settings() async {
    final initial = ref.read(novelReadingProvider).library!.preferences;
    var font = initial.fontSize;
    var theme = initial.theme;
    final selected = await showModalBottomSheet<NovelReadingPreferences>(
      context: context,
      useSafeArea: true,
      builder: (context) => StatefulBuilder(
        builder: (context, setSheet) => Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                context.l10n.novelReaderPageChildren2,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              Row(
                children: [
                  Text(context.l10n.novelReaderPageChildren3),
                  Expanded(
                    child: Slider(
                      key: const ValueKey('novel-font-size'),
                      min: 14,
                      max: 32,
                      divisions: 18,
                      value: font,
                      label: '${font.round()}',
                      onChanged: (v) => setSheet(() => font = v),
                    ),
                  ),
                  Text('${font.round()}'),
                ],
              ),
              Wrap(
                spacing: 8,
                children: [
                  for (final t in NovelTheme.values)
                    ChoiceChip(
                      label: Text(switch (t) {
                        NovelTheme.paper => context.l10n.paperTheme,
                        NovelTheme.sepia => context.l10n.novelReaderPageLabel,
                        NovelTheme.night => context.l10n.nightTheme,
                      }),
                      selected: t == theme,
                      onSelected: (_) => setSheet(() => theme = t),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () => Navigator.pop(
                  context,
                  NovelReadingPreferences(fontSize: font, theme: theme),
                ),
                child: Text(context.l10n.novelReaderPageChild),
              ),
            ],
          ),
        ),
      ),
    );
    if (mounted &&
        selected != null &&
        ref.read(artworkAccountScopeProvider) == _scope) {
      setState(() => _targetAnchor = _anchor);
      await ref.read(novelReadingProvider.notifier).savePreferences(selected);
    }
  }

  Future<void> _neighbor(NovelNeighbor neighbor) async {
    if (!neighbor.viewable) return;
    await _save();
    if (mounted && ref.read(artworkAccountScopeProvider) == _scope) {
      context.pushReplacement('/novels/${neighbor.id}/read');
    }
  }

  @override
  Widget build(BuildContext context) {
    final reading = ref.watch(novelReadingProvider);
    final preferences = reading.library!.preferences;
    final background = switch (preferences.theme) {
      NovelTheme.paper => const Color(0xfffaf9f5),
      NovelTheme.sepia => const Color(0xffeee2c9),
      NovelTheme.night => const Color(0xff202222),
    };
    final ink = preferences.theme == NovelTheme.night
        ? const Color(0xffdeded6)
        : const Color(0xff252624);
    final dark = preferences.theme == NovelTheme.night;
    final theme = Theme.of(context).copyWith(
      brightness: dark ? Brightness.dark : Brightness.light,
      scaffoldBackgroundColor: background,
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xff576b5c),
        brightness: dark ? Brightness.dark : Brightness.light,
        surface: background,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: background,
        foregroundColor: ink,
      ),
      textTheme: Theme.of(context).textTheme
          .apply(bodyColor: ink, displayColor: ink),
    );
    return Theme(
      data: theme,
      child: Scaffold(
        appBar: _controls
            ? AppBar(
                title: Text(
                  widget.novel.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                actions: [
                  IconButton(
                    tooltip: context.l10n.novelReaderPageTooltip,
                    onPressed: _toc,
                    icon: const Icon(Icons.list),
                  ),
                  IconButton(
                    tooltip: context.l10n.novelReaderPageChildren2,
                    onPressed: _settings,
                    icon: const Icon(Icons.text_fields),
                  ),
                ],
              )
            : null,
        body: SafeArea(
          child: Column(
            children: [
              if (_changed && _controls)
                Padding(
                  padding: EdgeInsets.all(8),
                  child: Text(context.l10n.novelReaderPageChild2),
                ),
              if (reading.failure != null)
                TextButton(
                  onPressed: _save,
                  child: Text(
                    context.l10n.novelReaderPageChild3(
                      (novelFailureLabel(reading.failure)).toString(),
                    ),
                  ),
                ),
              Expanded(
                child: Stack(
                  children: [
                    PageView.builder(
                      controller: _pages,
                      itemCount: _sections.length,
                      onPageChanged: (value) {
                        if (_section == value) return;
                        setState(() {
                          _section = value;
                          _anchor = _sections[value].first;
                          _targetAnchor = _anchor;
                          _completed = false;
                        });
                        unawaited(_save());
                      },
                      itemBuilder: (context, index) => _ReadingSection(
                        key: ValueKey((
                          index,
                          preferences.fontSize,
                          preferences.theme,
                          _layout,
                        )),
                        document: widget.document,
                        indices: _sections[index],
                        initialAnchor: _sections[index].contains(_targetAnchor)
                            ? _targetAnchor
                            : _sections[index].first,
                        fontSize: preferences.fontSize,
                        ink: ink,
                        onAnchor: (block) {
                          if (index == _section && block != _anchor) {
                            _anchor = block;
                            unawaited(_save());
                          }
                        },
                        onJump: _jump,
                        onToggle: () => setState(() => _controls = !_controls),
                      ),
                    ),
                    if (!_controls)
                      Positioned(
                        top: 0,
                        right: 8,
                        child: IconButton(
                          tooltip: context.l10n.mangaReaderPageTooltip4,
                          onPressed: () => setState(() => _controls = true),
                          icon: Icon(Icons.menu, color: ink),
                        ),
                      ),
                  ],
                ),
              ),
              if (_controls)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  child: Wrap(
                    alignment: WrapAlignment.center,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 8,
                    children: [
                      IconButton(
                        tooltip: context.l10n.novelReaderPageTooltip2,
                        onPressed: _section > 0
                            ? () => _jump(_sections[_section - 1].first)
                            : null,
                        icon: const Icon(Icons.chevron_left),
                      ),
                      Text(
                        context.l10n.novelReaderPageChildren4(
                          (_section + 1).toString(),
                          (_sections.length).toString(),
                        ),
                      ),
                      IconButton(
                        tooltip: context.l10n.novelReaderPageTooltip3,
                        onPressed: _section + 1 < _sections.length
                            ? () => _jump(_sections[_section + 1].first)
                            : null,
                        icon: const Icon(Icons.chevron_right),
                      ),
                      if (widget.document.previous case final previous?)
                        TextButton(
                          onPressed: previous.viewable
                              ? () => _neighbor(previous)
                              : null,
                          child: Text(context.l10n.novelReaderPageChild4),
                        ),
                      if (widget.document.next case final next?)
                        TextButton(
                          onPressed: next.viewable
                              ? () => _neighbor(next)
                              : null,
                          child: Text(
                            next.viewable
                                ? context.l10n.novelReaderPageChild5
                                : context.l10n.novelReaderPageChild6,
                          ),
                        ),
                      TextButton(
                        onPressed: () async {
                          setState(() => _completed = true);
                          await _save();
                        },
                        child: Text(
                          _completed
                              ? context.l10n.novelReaderPageChild7
                              : context.l10n.novelReaderPageChild8,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ReadingSection extends StatefulWidget {
  const _ReadingSection({
    required this.document,
    required this.indices,
    required this.initialAnchor,
    required this.fontSize,
    required this.ink,
    required this.onAnchor,
    required this.onJump,
    required this.onToggle,
    super.key,
  });
  final NovelDocument document;
  final List<int> indices;
  final int initialAnchor;
  final double fontSize;
  final Color ink;
  final ValueChanged<int> onAnchor, onJump;
  final VoidCallback onToggle;
  @override
  State<_ReadingSection> createState() => _ReadingSectionState();
}

class _ReadingSectionState extends State<_ReadingSection> {
  final _scroll = ScrollController();
  final _viewport = GlobalKey();
  late final Map<int, GlobalKey> _keys;
  @override
  void initState() {
    super.initState();
    _keys = {for (final i in widget.indices) i: GlobalKey()};
    _scroll.addListener(_visible);
    WidgetsBinding.instance.addPostFrameCallback((_) => _restore());
  }

  @override
  void didUpdateWidget(covariant _ReadingSection old) {
    super.didUpdateWidget(old);
    if (old.initialAnchor != widget.initialAnchor) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _restore());
    }
  }

  void _restore() {
    if (!mounted) return;
    final target = _keys[widget.initialAnchor]?.currentContext;
    final render = target?.findRenderObject();
    if (render != null && _scroll.hasClients) {
      _scroll.position.ensureVisible(render, duration: Duration.zero);
    }
  }

  void _visible() {
    final viewport = _viewport.currentContext?.findRenderObject();
    if (viewport is! RenderBox || !viewport.hasSize) return;
    final top = viewport.localToGlobal(Offset.zero).dy;
    for (final entry in _keys.entries) {
      final box = entry.value.currentContext?.findRenderObject();
      if (box is RenderBox &&
          box.hasSize &&
          box.localToGlobal(Offset(0, box.size.height)).dy > top + 8) {
        widget.onAnchor(entry.key);
        break;
      }
    }
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _open(Uri uri) async {
    final approved = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.l10n.novelReaderPageTitle5),
        content: Text(uri.host),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(context.l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(context.l10n.downloadsPageChild10),
          ),
        ],
      ),
    );
    if (approved != true || !mounted) return;
    var opened = false;
    try {
      opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      /* Render a retryable UI failure. */
    }
    if (mounted && !opened) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.novelReaderPageContent)),
      );
    }
  }

  @override
  Widget build(BuildContext context) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 760),
      child: SingleChildScrollView(
        key: _viewport,
        controller: _scroll,
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 48),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final index in widget.indices)
              Padding(
                key: _keys[index],
                padding: const EdgeInsets.only(bottom: 10),
                child: _block(widget.document.blocks[index]),
              ),
            if (widget.document.length == 0)
              Text(context.l10n.novelReaderPageChildren5),
          ],
        ),
      ),
    ),
  );
  Widget _block(NovelBlock block) => switch (block.kind) {
    NovelBlockKind.text => GestureDetector(
      onTap: widget.onToggle,
      child: block.text.trim().isEmpty
          ? const SizedBox(height: 4)
          : Text(
              block.text.trimRight(),
              style: TextStyle(
                fontSize: widget.fontSize,
                height: 1.8,
                color: widget.ink,
              ),
            ),
    ),
    NovelBlockKind.heading => Text(
      block.text.isEmpty ? context.l10n.novelReaderPageTitle3 : block.text,
      style: TextStyle(
        fontSize: widget.fontSize + 5,
        fontWeight: FontWeight.w600,
        height: 1.6,
        color: widget.ink,
      ),
    ),
    NovelBlockKind.ruby => Text(
      block.text,
      style: TextStyle(
        fontSize: widget.fontSize,
        height: 1.8,
        color: widget.ink,
      ),
    ),
    NovelBlockKind.pageBreak => const Divider(),
    NovelBlockKind.link => TextButton(
      onPressed: () => _open(block.uri!),
      child: Text(block.text),
    ),
    NovelBlockKind.artwork => _NovelIllustration(block: block),
    NovelBlockKind.missingImage => Text(
      block.text,
      style: TextStyle(color: widget.ink),
    ),
    NovelBlockKind.jump => TextButton(
      onPressed: () => _jumpPage(block.targetPage),
      child: Text(block.text),
    ),
  };
  void _jumpPage(int? page) {
    final starts = [
      0,
      for (var i = 0; i < widget.document.blocks.length; i++)
        if (widget.document.blocks[i].kind == NovelBlockKind.pageBreak) i,
    ];
    if (page == null || page < 1 || page > starts.length) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.novelReaderPageContent2)),
      );
      return;
    }
    widget.onJump(starts[page - 1]);
  }
}

class _NovelIllustration extends ConsumerWidget {
  const _NovelIllustration({required this.block});
  final NovelBlock block;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = block.targetId!;
    final provider = artworkProvider(id);
    return ref
        .watch(provider)
        .when(
          loading: () => const SizedBox(
            height: 200,
            child: Center(child: CircularProgressIndicator()),
          ),
          error: (error, _) => Column(
            children: [
              Text(context.l10n.novelReaderPageChildren6),
              TextButton(
                onPressed: () => ref.invalidate(provider),
                child: Text(context.l10n.novelReaderPageChild9),
              ),
            ],
          ),
          data: (detail) {
            final index = (block.targetPage ?? 1) - 1;
            final page = detail.pages
                .where((page) => page.index == index)
                .firstOrNull;
            if (page == null) return Text(context.l10n.novelReaderPageData);
            return Column(
              children: [
                SizedBox(
                  height: 260,
                  child: ArtworkImage(
                    artwork: detail.artwork,
                    page: page,
                    usage: ArtworkImageUsage.detail,
                    fit: BoxFit.contain,
                  ),
                ),
                TextButton(
                  onPressed: () => context.push('/artworks/$id'),
                  child: Text(context.l10n.novelReaderPageChild10),
                ),
              ],
            );
          },
        );
  }
}
