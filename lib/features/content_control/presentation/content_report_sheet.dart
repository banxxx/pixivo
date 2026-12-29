import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/theme/artwork_action_theme.dart';
import '../../../app/theme/app_theme.dart';
import '../../../shared/widgets/app_glyph.dart';
import '../../../shared/widgets/app_modal.dart';
import '../../../shared/widgets/app_switch.dart';
import '../../artworks/domain/artist.dart';
import '../../artworks/domain/artwork.dart';
import '../../artworks/presentation/widgets/artwork_action_sheet.dart';
import '../application/content_action_scope.dart';
import '../application/content_control_providers.dart';
import '../application/official_content_actions_provider.dart';
import '../domain/content_controls.dart';
import 'content_action_scope_guard.dart';

Future<void> showContentReportSheet(
  BuildContext context, {
  Artwork? artwork,
  Artist? artist,
}) => showAppBottomSheet<void>(
  context: context,
  showDragHandle: false,
  backgroundColor: Colors.transparent,
  isDismissible: false,
  enableDrag: false,
  barrierColor: ArtworkActionTheme.scrim(context),
  builder: (_) => ArtworkActionTheme(
    child: ContentActionScopeGuard(
      child: ContentReportSheet(artwork: artwork, artist: artist),
    ),
  ),
);

class ContentReportSheet extends ConsumerStatefulWidget {
  const ContentReportSheet({this.artwork, this.artist, super.key})
    : assert(artwork != null || artist != null);
  final Artwork? artwork;
  final Artist? artist;
  @override
  ConsumerState<ContentReportSheet> createState() => _ContentReportSheetState();
}

class _ContentReportSheetState extends ConsumerState<ContentReportSheet> {
  int _reason = 0;
  bool? _hideAuthor;
  bool _busy = false, _selectingTag = false;
  String? _message;
  HiddenContentRule? _undoRule;
  bool _undoWasAdded = false;
  Artist get _artist => widget.artist ?? widget.artwork!.artist;
  HiddenContentRule? get _artistRule => _artist.id?.trim().isNotEmpty == true
      ? HiddenContentRule(
          kind: HiddenContentKind.artist,
          value: _artist.id!,
          label: _artist.name,
        )
      : null;
  bool _current(Object scope) =>
      mounted && scope == ref.read(contentActionScopeProvider);

  Future<bool> _saveRule(
    HiddenContentRule rule,
    bool hide,
    Object scope,
  ) async {
    final current = ref.read(contentControlsProvider);
    if (current.isRestoring || current.restoreFailed) return false;
    if (current.value.rules.contains(rule) == hide) return true;
    final controller = ref.read(contentControlsProvider.notifier);
    final saved = hide
        ? await controller.addRule(rule)
        : await controller.removeRule(rule);
    if (!_current(scope)) return false;
    if (saved) {
      _undoRule = rule;
      _undoWasAdded = hide;
    }
    setState(
      () => _message = saved
          ? context.l10n.commentHiddenSaved
          : context.l10n.commentRuleFailed,
    );
    return saved;
  }

  Future<void> _applyRule(HiddenContentRule rule, bool hide) async {
    if (_busy) return;
    final scope = ref.read(contentActionScopeProvider);
    setState(() => _busy = true);
    await _saveRule(rule, hide, scope);
    if (_current(scope)) {
      setState(() {
        _busy = false;
        _selectingTag = false;
      });
    }
  }

  Future<void> _report() async {
    if (_busy) return;
    final scope = ref.read(contentActionScopeProvider);
    final actions = ref.read(officialContentActionsProvider);
    setState(() {
      _busy = true;
      _message = null;
    });
    final rule = _artistRule;
    if (rule != null && _hideAuthor != null) {
      if (!await _saveRule(rule, _hideAuthor!, scope)) {
        if (_current(scope)) setState(() => _busy = false);
        return;
      }
    }
    if (!_current(scope)) return;
    bool opened;
    try {
      opened = widget.artwork != null
          ? await actions.openArtworkForReport(widget.artwork!.id)
          : await actions.openArtistForReport(_artist.id!);
    } catch (_) {
      opened = false;
    }
    if (!_current(scope)) return;
    setState(() {
      _busy = false;
      _message = opened
          ? context.l10n.contentReportOpened
          : context.l10n.artworkContentMenuSelect2;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n, colors = Theme.of(context).colorScheme;
    final dark = colors.brightness == Brightness.dark;
    final actions = AppActionColors.of(context);
    final danger = !dark
        ? const Color(0xFFFF4D4F)
        : actions == AppActionColors.dark
        ? const Color(0xFFBD3042)
        : colors.error;
    final onDanger = dark && actions != AppActionColors.dark
        ? colors.onError
        : Colors.white;
    Widget note(String key, AppGlyph glyph, String message, double minHeight) =>
        ConstrainedBox(
          constraints: BoxConstraints(minHeight: minHeight),
          child: Row(
            children: [
              AppGlyphIcon(
                glyph,
                size: 11,
                color: AppColors.commentMutedIconFor(colors.brightness),
              ),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  message,
                  key: ValueKey(key),
                  style: TextStyle(
                    fontSize: 10,
                    height: 1.4,
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
        );
    final local = ref.watch(contentControlsProvider), rule = _artistRule;
    final savedHide = rule != null && local.value.rules.contains(rule);
    final hide = _hideAuthor ?? savedHide;
    final enabled =
        !_busy && !local.isRestoring && !local.restoreFailed && !local.isSaving;
    final reasons = [
      l.contentReportReasonRights,
      l.contentReportReasonSensitive,
      l.contentReportReasonSpam,
      l.contentReportReasonOther,
    ];
    final id = widget.artwork?.id ?? _artist.id ?? '';
    final canReport = RegExp(r'^[1-9]\d*$').hasMatch(id);
    return PopScope(
      canPop: !_busy,
      child: ArtworkActionSheet(
        sheetKey: 'content-report-sheet',
        elevatedFrost: true,
        title: l.contentReportTitle,
        subtitle: widget.artwork == null
            ? l.contentReportArtistSubtitle(_artist.name)
            : l.contentReportArtworkSubtitle(widget.artwork!.title),
        busy: _busy,
        footer: Row(
          children: [
            SizedBox(
              width: 92,
              child: TextButton(
                key: const ValueKey('content-report-cancel'),
                style: artworkSheetButtonStyle(context, secondary: true),
                onPressed: _busy ? null : () => Navigator.pop(context),
                child: Text(l.cancel),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: FilledButton.icon(
                key: const ValueKey('content-report-open'),
                style: artworkSheetButtonStyle(context).copyWith(
                  backgroundColor: WidgetStateProperty.resolveWith(
                    (s) => s.contains(WidgetState.disabled) ? null : danger,
                  ),
                  foregroundColor: WidgetStateProperty.resolveWith(
                    (s) => s.contains(WidgetState.disabled) ? null : onDanger,
                  ),
                ),
                onPressed: enabled && canReport ? _report : null,
                icon: const AppGlyphIcon(AppGlyph.externalLink, size: 14),
                label: Text(
                  _busy ? l.contentOfficialOpening : l.contentReportContinue,
                ),
              ),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                l.contentReportReasonLabel,
                style: const TextStyle(
                  fontSize: 12,
                  height: 17 / 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 8),
              for (var i = 0; i < reasons.length; i++)
                Semantics(
                  checked: _reason == i,
                  inMutuallyExclusiveGroup: true,
                  child: InkWell(
                    key: ValueKey('content-report-reason-$i'),
                    onTap: _busy ? null : () => setState(() => _reason = i),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 48),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Row(
                          children: [
                            Container(
                              width: 16,
                              height: 16,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: _reason == i
                                      ? actions.onSoft
                                      : colors.outlineVariant,
                                  width: 1.5,
                                ),
                              ),
                              child: _reason == i
                                  ? Center(
                                      child: Container(
                                        width: 8,
                                        height: 8,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: actions.onSoft,
                                        ),
                                      ),
                                    )
                                  : null,
                            ),
                            const SizedBox(width: 9),
                            Expanded(
                              child: Text(
                                reasons[i],
                                style: TextStyle(
                                  fontSize: 11,
                                  height: 16 / 11,
                                  color: _reason == i
                                      ? colors.onSurface
                                      : colors.onSurfaceVariant,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              const SizedBox(height: 8),
              const Divider(height: 1),
              const SizedBox(height: 8),
              if (rule != null) ...[
                ConstrainedBox(
                  key: const ValueKey('content-report-block-row'),
                  constraints: const BoxConstraints(minHeight: 48),
                  child: Row(
                    children: [
                      AppGlyphIcon(
                        AppGlyph.userX,
                        size: 16,
                        color: colors.onSurfaceVariant,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              l.contentReportLocalBlock,
                              style: const TextStyle(
                                fontSize: 11,
                                height: 16 / 11,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            Text(
                              l.contentReportLocalOnly,
                              style: TextStyle(
                                fontSize: 9,
                                height: 13 / 9,
                                color: colors.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      AppSwitch(
                        key: const ValueKey('content-report-block'),
                        value: hide,
                        semanticLabel: l.contentReportLocalBlock,
                        trackPadding: const EdgeInsetsDirectional.only(
                          start: 4,
                          top: 2,
                          bottom: 2,
                        ),
                        inactiveBorder: dark
                            ? AppColors.commentInputDarkEdge
                            : null,
                        onChanged: enabled
                            ? (v) => setState(() => _hideAuthor = v)
                            : null,
                      ),
                    ],
                  ),
                ),
                if (hide != savedHide)
                  TextButton(
                    key: const ValueKey('content-report-save-rule'),
                    onPressed: enabled ? () => _applyRule(rule, hide) : null,
                    child: Text(l.contentReportSaveLocal),
                  ),
                const SizedBox(height: 8),
                note(
                  'content-report-block-note',
                  AppGlyph.infoOutline,
                  l.contentReportLocalHint,
                  30,
                ),
              ],
              if (widget.artwork case final artwork?) ...[
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: [
                    TextButton(
                      key: const ValueKey('content-report-hide-artwork'),
                      onPressed: enabled
                          ? () {
                              final workRule = HiddenContentRule(
                                kind: HiddenContentKind.artwork,
                                value: artwork.id,
                                label: artwork.title,
                              );
                              _applyRule(
                                workRule,
                                !local.value.rules.contains(workRule),
                              );
                            }
                          : null,
                      child: Text(
                        local.value.rules.contains(
                              HiddenContentRule(
                                kind: HiddenContentKind.artwork,
                                value: artwork.id,
                              ),
                            )
                            ? l.contentReportUnhideArtwork
                            : l.artworkContentMenuChild,
                      ),
                    ),
                    if (artwork.tags.isNotEmpty)
                      TextButton(
                        key: const ValueKey('content-report-tags'),
                        onPressed: enabled
                            ? () =>
                                  setState(() => _selectingTag = !_selectingTag)
                            : null,
                        child: Text(l.artworkContentMenuChild3),
                      ),
                  ],
                ),
                if (_selectingTag) ...[
                  Text(
                    l.artworkContentMenuChildren,
                    style: const TextStyle(fontSize: 12),
                  ),
                  for (final tag in artwork.tags)
                    TextButton(
                      key: ValueKey('content-report-tag-${tag.name}'),
                      onPressed: enabled
                          ? () {
                              final tagRule = HiddenContentRule(
                                kind: HiddenContentKind.tag,
                                value: tag.name,
                              );
                              _applyRule(
                                tagRule,
                                !local.value.rules.contains(tagRule),
                              );
                            }
                          : null,
                      child: Text(
                        '# ${tag.name}${local.value.rules.contains(HiddenContentRule(kind: HiddenContentKind.tag, value: tag.name)) ? ' · ${l.contentReportUnhideTag}' : ''}',
                      ),
                    ),
                ],
              ],
              const SizedBox(height: 8),
              note(
                'content-report-official-note',
                AppGlyph.externalLink,
                l.contentReportOfficialHint,
                24,
              ),
              if (local.isRestoring)
                const Padding(
                  padding: EdgeInsets.all(12),
                  child: LinearProgressIndicator(),
                ),
              if (local.restoreFailed)
                TextButton(
                  onPressed: () => ref.invalidate(contentControlsProvider),
                  child: Text(l.commentRulesRetry),
                ),
              if (_message != null) ...[
                const SizedBox(height: 8),
                Semantics(
                  liveRegion: true,
                  child: Text(
                    _message!,
                    key: const ValueKey('content-report-feedback'),
                    style: TextStyle(
                      fontSize: 12,
                      height: 18 / 12,
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
              if (_undoRule case final undoRule?)
                TextButton(
                  key: const ValueKey('content-report-undo'),
                  onPressed: enabled
                      ? () async {
                          final scope = ref.read(contentActionScopeProvider),
                              previousAdded = _undoWasAdded;
                          setState(() => _busy = true);
                          final saved = await _saveRule(
                            undoRule,
                            !previousAdded,
                            scope,
                          );
                          if (_current(scope)) {
                            setState(() {
                              _busy = false;
                              if (saved) {
                                _undoRule = null;
                                _hideAuthor = null;
                              }
                            });
                          }
                        }
                      : null,
                  child: Text(l.commentUndo),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
