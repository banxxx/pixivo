import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../../shared/theme/app_press.dart';
import '../../../../shared/widgets/app_frosted_modal_surface.dart';
import '../../../../shared/widgets/app_glyph.dart';
import '../../../../shared/widgets/app_modal.dart';
import '../../application/global_tag_actions.dart';
import '../../domain/bookmark_visibility.dart';
import '../../domain/global_tag_editor.dart';

/// Recovery stays reachable even when a refresh removes the original row.
class PendingTagCheck extends ConsumerWidget {
  const PendingTagCheck({
    required this.collection,
    required this.visibility,
    super.key,
  });
  final TagCollection collection;
  final BookmarkVisibility visibility;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final actions = ref.watch(globalTagActionsProvider(collection));
    final edit = actions?.pendingFor(visibility);
    if (actions == null || edit == null) return const SizedBox.shrink();
    return TextButton.icon(
      key: const ValueKey('global-tag-check'),
      icon: const AppGlyphIcon(AppGlyph.info, size: 16),
      label: Text(
        '${context.l10n.tagDemoCheck} · ${edit.source}',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      onPressed: () =>
          showGlobalTagDialog(context, actions, edit, verify: true),
    );
  }
}

/// The editor is captured when opening the menu, never looked up again to
/// perform a write against a different repository.
Future<bool> showGlobalTagDialog(
  BuildContext context,
  GlobalTagActions actions,
  TagEdit edit, {
  bool verify = false,
}) async {
  final pending = actions.pendingFor(edit.visibility);
  if (verify ? pending != edit : pending != null) return false;
  final saved = await showAppDialog<bool>(
    context: context,
    useSafeArea: false,
    barrierDismissible: false,
    builder: (_) => _TagDialog(actions: actions, edit: edit, verify: verify),
  );
  if (saved == true &&
      context.mounted &&
      ModalRoute.of(context)?.isCurrent == true) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(context.l10n.tagDemoSaved),
        duration: const Duration(seconds: 2),
      ),
    );
    return true;
  }
  return false;
}

class _TagDialog extends ConsumerStatefulWidget {
  const _TagDialog({
    required this.actions,
    required this.edit,
    required this.verify,
  });
  final bool verify;
  final GlobalTagActions actions;
  final TagEdit edit;
  @override
  ConsumerState<_TagDialog> createState() => _TagDialogState();
}

class _TagDialogState extends ConsumerState<_TagDialog> {
  late final _input = TextEditingController(text: widget.edit.replacement);
  late TagEditStatus? _status = widget.verify ? TagEditStatus.uncertain : null;
  bool _busy = false;
  bool _edited = false;
  bool get _novel => widget.actions.collection == TagCollection.novels;
  bool get _rename => widget.edit.replacement != null;
  bool get _verify => _status == TagEditStatus.uncertain;
  bool get _current =>
      mounted &&
      ModalRoute.of(context)?.isCurrent == true &&
      identical(
        ref.read(globalTagActionsProvider(widget.actions.collection)),
        widget.actions,
      );

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  String? _validation(AppLocalizations l) {
    if (!_rename || _verify) return null;
    if (_input.text.trim().isEmpty) return l.ntNameRequired;
    if (RegExp(r'\s').hasMatch(_input.text)) return l.ntNameSpace;
    if (_input.text == widget.edit.source) return l.tagDemoSame;
    return null;
  }

  Future<void> _submit() async {
    if (!_current || _busy || _validation(context.l10n) != null) return;
    FocusScope.of(context).unfocus();
    final edit = (
      visibility: widget.edit.visibility,
      source: widget.edit.source,
      replacement: _rename ? _input.text : null,
    );
    setState(() => _busy = true);
    final status = await widget.actions.apply(
      edit,
      merge: _status == TagEditStatus.mergeRequired,
      verify: _verify,
    );
    if (!mounted) return;
    if (status == TagEditStatus.saved && _current) {
      Navigator.pop(context, true);
      return;
    }
    setState(() {
      _status = status;
      _busy = false;
    });
  }

  void _changed(String value) => setState(() {
    _status = null;
    _edited = true;
  });

  @override
  Widget build(BuildContext context) {
    if (!identical(
      ref.watch(globalTagActionsProvider(widget.actions.collection)),
      widget.actions,
    )) {
      final route = ModalRoute.of(context);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && route?.isActive == true) {
          Navigator.of(context).removeRoute(route!);
        }
      });
      return const SizedBox.shrink();
    }
    final l = context.l10n, c = Theme.of(context).colorScheme;
    final range = widget.edit.visibility == BookmarkVisibility.public
        ? l.publicVisibility
        : l.privateVisibility;
    final name = widget.edit.source;
    final invalid = _validation(l);
    final hint = switch (_status) {
      TagEditStatus.uncertain => '$range · $name\n${l.tagDemoUnknown}',
      TagEditStatus.mergeRequired => l.tagDemoMergeHint(range, _input.text),
      TagEditStatus.changed => l.tagDemoChanged,
      TagEditStatus.failed => l.tagDemoFailed,
      _ when _edited && invalid != null => invalid,
      _ when _rename => l.tagDemoRenameHint(range, name),
      _ when _novel => l.tagDemoDeleteNovel(range, name),
      _ => l.tagDemoDeleteArt(range, name),
    };
    final label = switch (_status) {
      TagEditStatus.uncertain => l.tagDemoCheck,
      TagEditStatus.mergeRequired => l.tagDemoMerge,
      TagEditStatus.failed => l.retry,
      _ when _rename => _novel ? l.tagDemoRenameNovel : l.tagsSave,
      _ => _novel ? l.tagsDelete : l.delete,
    };
    final light = c.brightness == Brightness.light;
    final muted = light ? const Color(0xfff6f7f9) : c.surfaceContainerHighest;
    final danger = light ? const Color(0xffff4d4f) : c.error;
    final big = !_rename && _novel;
    final error =
        _status == TagEditStatus.changed ||
        _status == TagEditStatus.failed ||
        (_edited && invalid != null);
    final size = _rename
        ? 9.0
        : big
        ? 13.0
        : 11.0;
    Widget button(bool primary) => FilledButton(
      key: ValueKey(primary ? 'global-tag-confirm' : 'global-tag-cancel'),
      style: FilledButton.styleFrom(
        foregroundColor: primary
            ? (!_rename && !_verify && !light ? c.onError : c.onPrimary)
            : c.onSurface,
        backgroundColor: !primary
            ? muted
            : _rename || _verify
            ? c.primary
            : danger,
        minimumSize: const Size(0, 48),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        textStyle: Theme.of(context).textTheme.labelLarge!.copyWith(
          fontSize: big
              ? 14
              : _novel
              ? 12
              : 11,
          fontWeight: FontWeight.w600,
        ),
      ).withoutPressOverlay(),
      onPressed: _busy
          ? null
          : !primary
          ? () => Navigator.pop(context, false)
          : invalid == null && _status != TagEditStatus.changed
          ? _submit
          : null,
      child: primary && _busy
          ? SizedBox.square(
              dimension: 16,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                semanticsLabel: l.tagsAdding,
              ),
            )
          : Text(primary ? label : l.cancel, textAlign: TextAlign.center),
    );
    return PopScope(
      canPop: !_busy,
      child: Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: AppFrostedModalSurface(
          child: SizedBox(
            width: big ? 340 : 320,
            child: SingleChildScrollView(
              child: Container(
                key: ValueKey(
                  _rename ? 'global-tag-rename' : 'global-tag-delete',
                ),
                constraints: BoxConstraints(
                  minHeight: _rename
                      ? 240
                      : big
                      ? 300
                      : 250,
                ),
                padding: EdgeInsets.all(big ? 24 : 20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: big
                      ? MainAxisAlignment.center
                      : MainAxisAlignment.start,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (!_rename) ...[
                      Center(
                        child: Container(
                          width: big ? 48 : 44,
                          height: big ? 48 : 44,
                          decoration: BoxDecoration(
                            color: light
                                ? const Color(0xfffdecec)
                                : c.errorContainer,
                            borderRadius: BorderRadius.circular(big ? 16 : 22),
                          ),
                          child: Center(
                            child: AppGlyphIcon(
                              AppGlyph.trash,
                              color: danger,
                              size: big ? 23 : 20,
                            ),
                          ),
                        ),
                      ),
                      SizedBox(height: big ? 16 : 10),
                    ],
                    Text(
                      _verify
                          ? l.tagDemoCheck
                          : _rename
                          ? l.tagsRename
                          : l.tagDemoDeleteTitle,
                      textAlign: _rename ? TextAlign.start : TextAlign.center,
                      style: TextStyle(
                        fontSize: 20,
                        height: 29 / 20,
                        fontWeight: FontWeight.w600,
                        color: c.onSurface,
                      ),
                    ),
                    if (_rename) ...[
                      const SizedBox(height: 12),
                      Text(
                        l.tagDemoNewName,
                        style: TextStyle(
                          fontSize: 10,
                          height: 1.4,
                          color: c.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Stack(
                        alignment: Alignment.centerRight,
                        children: [
                          Semantics(
                            label: l.tagDemoNewName,
                            child: TextField(
                              key: const ValueKey('global-tag-name'),
                              controller: _input,
                              readOnly: _busy || _verify,
                              onChanged: _changed,
                              textInputAction: TextInputAction.done,
                              style: const TextStyle(
                                fontSize: 13,
                                height: 19 / 13,
                              ),
                              decoration: InputDecoration(
                                filled: true,
                                fillColor: muted,
                                isDense: true,
                                hintText: l.tagsNameHint,
                                contentPadding: const EdgeInsets.fromLTRB(
                                  12,
                                  10,
                                  48,
                                  10,
                                ),
                                constraints: const BoxConstraints(
                                  minHeight: 40,
                                ),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(10),
                                  borderSide: BorderSide.none,
                                ),
                              ),
                            ),
                          ),
                          SizedBox.square(
                            dimension: 48,
                            child: _busy || _verify || _input.text.isEmpty
                                ? null
                                : IconButton(
                                    tooltip: l.clear,
                                    icon: const Icon(Icons.cancel, size: 16),
                                    onPressed: () {
                                      _input.clear();
                                      _changed('');
                                    },
                                  ),
                          ),
                        ],
                      ),
                    ],
                    SizedBox(
                      height: _rename
                          ? 8
                          : big
                          ? 16
                          : 10,
                    ),
                    ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: _rename
                            ? 26
                            : big
                            ? 42
                            : 34,
                      ),
                      child: Semantics(
                        liveRegion: true,
                        child: Text(
                          hint,
                          textAlign: _rename
                              ? TextAlign.start
                              : TextAlign.center,
                          style: TextStyle(
                            fontSize: size,
                            height:
                                (_rename
                                    ? 13
                                    : big
                                    ? 21
                                    : 17) /
                                size,
                            color: error ? c.error : c.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ),
                    SizedBox(
                      height: _rename
                          ? 12
                          : big
                          ? 16
                          : 10,
                    ),
                    if (MediaQuery.textScalerOf(context).scale(14) > 22 ||
                        MediaQuery.sizeOf(context).width < 310) ...[
                      button(true),
                      const SizedBox(height: 8),
                      button(false),
                    ] else
                      Row(
                        children: [
                          Expanded(child: button(false)),
                          SizedBox(width: big ? 12 : 10),
                          Expanded(child: button(true)),
                        ],
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
