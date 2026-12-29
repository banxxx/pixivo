import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../core/config/demo_interactions.dart';
import '../../../app/theme/app_theme.dart';
import '../../../shared/theme/app_press.dart';
import '../../../shared/widgets/app_chip_label.dart';
import '../../../shared/widgets/app_frosted_modal_surface.dart';
import '../../../shared/theme/artwork_action_theme.dart';
import '../../../shared/widgets/app_glyph.dart';
import '../../../shared/widgets/app_image.dart';
import '../../../shared/widgets/app_modal.dart';
import '../../../shared/widgets/app_sheet_close_button.dart';
import '../../artworks/domain/artwork_detail.dart';
import '../../artworks/domain/artwork_page.dart';
import '../application/download_action_scope.dart';
import '../application/download_controller.dart';
import '../domain/download_models.dart';
import 'download_style.dart';
import 'download_labels.dart';
import 'download_management_components.dart';
import 'download_scope_guard.dart';

final class DownloadOptions {
  const DownloadOptions({
    required this.quality,
    required this.format,
    required this.fromPage,
    required this.toPage,
  });
  final DownloadQuality quality;
  final DownloadFormat format;
  final int fromPage, toPage;
}

Future<DownloadOptions?> showDownloadOptions(
  BuildContext context, {
  required ArtworkDetail detail,
  int currentPage = 0,
  DownloadQuality initialQuality = DownloadQuality.original,
  bool Function()? isValid,
  Listenable? validityChanges,
}) {
  final container = ProviderScope.containerOf(context, listen: false);
  final scope = container.read(downloadActionScopeProvider);
  final controller = container.read(downloadControllerProvider.notifier);
  final generation = controller.generation;
  final origin = ModalRoute.of(context);
  bool current() =>
      context.mounted &&
      (origin?.isActive ?? true) &&
      scope == container.read(downloadActionScopeProvider) &&
      identical(
        controller,
        container.read(downloadControllerProvider.notifier),
      ) &&
      generation == controller.generation &&
      (isValid?.call() ?? true);
  Widget content() => DownloadScopeGuard(
    scope: scope,
    expireOnCover: true,
    isValid: current,
    child: ArtworkActionTheme(
      child: DownloadOptionsSheet(
        sample: container.read(demoInteractionsProvider),
        detail: detail,
        currentPage: currentPage,
        initialQuality: initialQuality,
        isValid: current,
      ),
    ),
  );
  return showAppBottomSheet<DownloadOptions>(
    context: context,
    barrierColor: ArtworkActionTheme.scrim(context),
    backgroundColor: Colors.transparent,
    showDragHandle: false,
    builder: (_) => validityChanges == null
        ? content()
        : ListenableBuilder(
            listenable: validityChanges,
            builder: (_, _) => content(),
          ),
  );
}

enum _PageRange { all, current, custom }

class DownloadOptionsSheet extends StatefulWidget {
  const DownloadOptionsSheet({
    required this.detail,
    this.sample = false,
    this.currentPage = 0,
    this.initialQuality = DownloadQuality.original,
    this.isValid,
    super.key,
  });
  final ArtworkDetail detail;
  final bool sample;
  final int currentPage;
  final DownloadQuality initialQuality;
  final bool Function()? isValid;
  @override
  State<DownloadOptionsSheet> createState() => _DownloadOptionsSheetState();
}

class _DownloadOptionsSheetState extends State<DownloadOptionsSheet>
    with WidgetsBindingObserver {
  late final Map<int, ArtworkPage> _pages;
  late final int _count;
  late final TextEditingController _from, _to;
  late DownloadQuality _quality;
  DownloadFormat _format = DownloadFormat.jpeg;
  _PageRange _range = _PageRange.all;
  bool _closed = false, _expired = false;
  int _revision = 0;
  int _buildGeneration = 0;
  bool get _active =>
      mounted &&
      !_closed &&
      !_expired &&
      ModalRoute.of(context)?.isCurrent == true &&
      (widget.isValid?.call() ?? true);

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) _expired = true;
  }

  void _change(int buildGeneration, VoidCallback action) {
    if (!_active || buildGeneration != _buildGeneration) return;
    setState(() {
      action();
      _revision++;
    });
  }

  void _close({int? revision}) {
    if (!_active || (revision != null && revision != _revision)) return;
    DownloadOptions? result;
    if (revision != null) {
      if (!_validRange || !_qualities.contains(_quality)) return;
      result = DownloadOptions(
        quality: _quality,
        format: _format,
        fromPage: _first,
        toPage: _last,
      );
    }
    _closed = true;
    FocusScope.of(context).unfocus();
    Navigator.pop(context, result);
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _pages = {for (final p in widget.detail.pages) p.index: p};
    if (_pages.isEmpty) {
      _pages[0] = ArtworkPage(index: 0, images: widget.detail.artwork.images);
    }
    _count = math.max(
      widget.detail.artwork.pageCount ?? 1,
      _pages.keys.reduce(math.max) + 1,
    );
    _from = TextEditingController(text: '1');
    _to = TextEditingController(text: '$_count');
    _quality = widget.initialQuality;
  }

  int get _first => switch (_range) {
    _PageRange.all => 0,
    _PageRange.current => widget.currentPage,
    _PageRange.custom => (int.tryParse(_from.text.trim()) ?? 0) - 1,
  };
  int get _last => switch (_range) {
    _PageRange.all => _count - 1,
    _PageRange.current => widget.currentPage,
    _PageRange.custom => (int.tryParse(_to.text.trim()) ?? 0) - 1,
  };
  bool get _validRange => _first >= 0 && _last < _count && _first <= _last;
  List<DownloadQuality> get _qualities {
    if (!_validRange) return const [];
    return DownloadQuality.values.where((q) {
      for (var i = _first; i <= _last; i++) {
        final p = _pages[i];
        if (p == null || imageForDownload(p.images, q) == null) return false;
      }
      return true;
    }).toList();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _from.dispose();
    _to.dispose();
    super.dispose();
  }

  Widget _choice(String label, bool selected, VoidCallback action) {
    final buildGeneration = _buildGeneration;
    final colors = Theme.of(context).colorScheme;
    final actions = AppActionColors.of(context);
    return ChoiceChip(
      label: AppChipLabel(
        selected: selected,
        selectedBorder: DownloadStyle.dark(context) ? actions.onSoft : null,
        child: Text(label),
      ),
      selected: selected,
      showCheckmark: false,
      labelStyle: downloadText(
        context,
        11,
        weight: selected ? FontWeight.w500 : FontWeight.w400,
        color: selected ? actions.onSoft : colors.onSurfaceVariant,
      ).copyWith(height: 16 / 11),
      materialTapTargetSize: MaterialTapTargetSize.padded,
      onSelected: (_) => _change(buildGeneration, action),
    );
  }

  Widget _section(String label, List<Widget> children) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(label, style: downloadText(context, 12)),
      ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: AppChipWrap(runSpacing: 2, children: children),
      ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    // Choices remain usable until repaint, including consecutive taps in one
    // frame. Submit still requires the exact draft revision it displayed.
    _buildGeneration++;
    final s = context.l10n, a = widget.detail.artwork;
    final qualities = _qualities;
    final valid = _validRange && qualities.contains(_quality);
    final revision = _revision;
    final large =
        MediaQuery.sizeOf(context).width < 360 ||
        MediaQuery.textScalerOf(context).scale(12) > 15;
    final error = !_validRange
        ? s.downloadOptionsSheetChildren8('$_count')
        : qualities.isEmpty
        ? s.downloadOptionsSheetChildren9
        : !qualities.contains(_quality)
        ? s.storageMissingQuality(downloadQualityLabel(_quality))
        : null;
    final colors = Theme.of(context).colorScheme;
    final actionsPalette = AppActionColors.of(context);
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    final custom = _range == _PageRange.custom;
    final summary = Text(
      error ?? s.downloadOptionsSheetChildren10('${_last - _first + 1}'),
      key: error != null && _validRange && qualities.isNotEmpty
          ? const ValueKey('download-missing-quality')
          : const ValueKey('download-options-summary'),
      style: downloadText(
        context,
        10,
        color: error == null ? colors.onSurfaceVariant : colors.error,
      ),
    );
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
    );
    final actions = <Widget>[
      TextButton(
        key: const ValueKey('download-options-cancel'),
        onPressed: _close,
        style: TextButton.styleFrom(
          minimumSize: const Size(92, 48),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
          backgroundColor: colors.surfaceContainerLow,
          foregroundColor: colors.onSurfaceVariant,
          textStyle: downloadText(context, 12),
          shape: shape,
        ).withoutPressOverlay(),
        child: Text(s.cancel),
      ),
      FilledButton.icon(
        key: const ValueKey('download-confirm'),
        style: FilledButton.styleFrom(
          minimumSize: const Size(48, 48),
          shape: shape,
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
          textStyle: downloadText(context, 12, weight: FontWeight.w500),
          backgroundColor: actionsPalette.fill,
          foregroundColor: actionsPalette.onFill,
        ),
        onPressed: !valid ? null : () => _close(revision: revision),
        icon: const AppGlyphIcon(AppGlyph.downloadOutline, size: 14),
        label: Text(
          _range == _PageRange.custom && _validRange
              ? s.downloadOptionsCountAction('${_last - _first + 1}')
              : s.downloadOptionsSheetChild,
        ),
      ),
    ];
    return Padding(
      padding: EdgeInsets.only(bottom: keyboard),
      child: AppFrostedModalSurface(
        key: const ValueKey('download-options-sheet'),
        sheet: true,
        elevatedFrost: true,
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            16,
            9,
            16,
            keyboard > 0
                ? 14
                : math.max(14, MediaQuery.viewPaddingOf(context).bottom),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.outlineVariant,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 9),
              ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 56),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            s.downloadOptionsTitle,
                            style: downloadText(context, 24),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${s.downloadOptionsSheetChildren2} · ${s.downloadOptionsPageCount('$_count')}',
                            style: downloadText(context, 10, secondary: true),
                          ),
                        ],
                      ),
                    ),
                    AppSheetCloseButton(
                      buttonKey: const ValueKey('download-options-close'),
                      tooltip: s.close,
                      onPressed: _close,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Row(
                key: const ValueKey('download-options-preview'),
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: SizedBox(
                      width: 42,
                      height: 54,
                      child: AppImage(
                        uri:
                            a.images.medium ??
                            a.images.large ??
                            a.images.squareMedium ??
                            a.images.original,
                      ),
                    ),
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          a.title,
                          maxLines: large ? 3 : 1,
                          overflow: TextOverflow.ellipsis,
                          style: downloadText(
                            context,
                            12,
                            weight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          [
                            if (a.size != null)
                              '${a.size!.width} × ${a.size!.height}',
                            s.downloadOptionsPageCount('$_count'),
                            s.downloadOptionsUnknownSize,
                          ].join(' · '),
                          style: downloadText(context, 10, secondary: true),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              _section(s.downloadOptionsSheetChildren5, [
                for (final q in qualities)
                  _choice(
                    downloadQualityLabel(q),
                    _quality == q,
                    () => _quality = q,
                  ),
              ]),
              _section(s.downloadOptionsSheetChildren3, [
                if (_count == 1)
                  Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      DecoratedBox(
                        decoration: BoxDecoration(
                          color: actionsPalette.soft,
                          borderRadius: BorderRadius.circular(20),
                          border: DownloadStyle.dark(context)
                              ? Border.all(
                                  color: actionsPalette.onSoft,
                                  width: .8,
                                )
                              : null,
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 4,
                          ),
                          child: Text(
                            s.downloadOptionsSheetLabel,
                            style: downloadText(
                              context,
                              11,
                              color: actionsPalette.onSoft,
                            ),
                          ),
                        ),
                      ),
                      Text(
                        s.downloadOptionsSheetChildren4,
                        style: downloadText(context, 10, secondary: true),
                      ),
                    ],
                  )
                else ...[
                  _choice(
                    s.all,
                    _range == _PageRange.all,
                    () => _range = _PageRange.all,
                  ),
                  _choice(
                    s.downloadOptionsSheetLabel,
                    _range == _PageRange.current,
                    () => _range = _PageRange.current,
                  ),
                  _choice(
                    s.downloadOptionsSheetLabel2,
                    _range == _PageRange.custom,
                    () => _range = _PageRange.custom,
                  ),
                ],
              ]),
              if (custom) ...[
                Container(
                  key: const ValueKey('download-options-range'),
                  constraints: const BoxConstraints(minHeight: 106),
                  decoration: BoxDecoration(
                    color: colors.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        s.downloadOptionsRangeHint('$_count'),
                        style: downloadText(context, 10, secondary: true),
                      ),
                      const SizedBox(height: 6),
                      Flex(
                        direction: large ? Axis.vertical : Axis.horizontal,
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: large
                            ? CrossAxisAlignment.stretch
                            : CrossAxisAlignment.center,
                        spacing: 8,
                        children: [
                          for (final (controller, key, label) in [
                            (
                              _from,
                              'download-from-page',
                              s.downloadOptionsSheetLabelText,
                            ),
                            (
                              _to,
                              'download-to-page',
                              s.downloadOptionsSheetLabelText2,
                            ),
                          ])
                            if (large)
                              _field(controller, key, label)
                            else
                              Expanded(child: _field(controller, key, label)),
                        ],
                      ),
                      const SizedBox(height: 6),
                      summary,
                    ],
                  ),
                ),
                const SizedBox(height: 10),
              ],
              _section(s.downloadOptionsSheetChildren6, [
                for (final f in [
                  DownloadFormat.jpeg,
                  DownloadFormat.png,
                  DownloadFormat.webp,
                ])
                  _choice(
                    downloadFormatLabel(f),
                    _format == f,
                    () => _format = f,
                  ),
              ]),
              const SizedBox(height: 2),
              Container(
                constraints: const BoxConstraints(minHeight: 44),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: colors.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    DownloadSymbolIcon(
                      DownloadSymbol.folder,
                      size: 15,
                      color: colors.onSurfaceVariant,
                    ),
                    const SizedBox(width: 7),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Wrap(
                            spacing: 8,
                            children: [
                              Text(
                                s.downloadSettingsPageSubtitle2,
                                style: downloadText(
                                  context,
                                  11,
                                  weight: FontWeight.w500,
                                ),
                              ),
                              if (!custom) summary,
                            ],
                          ),
                          Text(
                            widget.sample
                                ? s.sampleQueueNote
                                : s.downloadOptionsSheetChildren11,
                            style: downloadText(
                              context,
                              10,
                              secondary: true,
                            ).copyWith(height: 1.2),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 5),
              ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 22),
                child: _format == DownloadFormat.jpeg
                    ? Row(
                        children: [
                          Icon(
                            Icons.info_outline,
                            size: 11,
                            color: colors.onSurfaceVariant,
                          ),
                          const SizedBox(width: 5),
                          Expanded(
                            child: Text(
                              s.downloadOptionsSheetChildren7,
                              style: downloadText(context, 10, secondary: true),
                            ),
                          ),
                        ],
                      )
                    : null,
              ),
              const SizedBox(height: 5),
              if (large)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [actions[1], const SizedBox(height: 8), actions[0]],
                )
              else
                Row(
                  children: [
                    SizedBox(width: 92, child: actions[0]),
                    const SizedBox(width: 10),
                    Expanded(child: actions[1]),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _field(TextEditingController controller, String name, String label) {
    final buildGeneration = _buildGeneration;
    final colors = Theme.of(context).colorScheme;
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(8),
      borderSide: DownloadStyle.dark(context)
          ? const BorderSide(color: AppColors.commentInputDarkEdge)
          : BorderSide.none,
    );
    return Semantics(
      label: label,
      child: TextField(
        key: ValueKey(name),
        controller: controller,
        keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        textAlign: TextAlign.end,
        textAlignVertical: TextAlignVertical.center,
        style: downloadText(context, 14),
        decoration: InputDecoration(
          constraints: const BoxConstraints(minHeight: 48),
          prefixIcon: ExcludeSemantics(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: Text(
                label,
                style: downloadText(context, 10, secondary: true),
              ),
            ),
          ),
          prefixIconConstraints: const BoxConstraints(),
          hintText: '1–$_count',
          isDense: true,
          filled: true,
          fillColor: DownloadStyle.dark(context)
              ? AppColors.commentInputDarkBackground
              : colors.surface,
          contentPadding: const EdgeInsets.fromLTRB(0, 12, 10, 12),
          border: border,
          enabledBorder: border,
          focusedBorder: border.copyWith(
            borderSide: BorderSide(color: AppActionColors.of(context).onSoft),
          ),
        ),
        onChanged: (_) => _change(buildGeneration, () {}),
      ),
    );
  }
}
