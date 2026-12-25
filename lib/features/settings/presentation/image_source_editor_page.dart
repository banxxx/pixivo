import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/theme/app_press.dart';
import '../../../core/config/demo_interactions.dart';
import '../../../core/images/image_source.dart';
import '../../../shared/widgets/app_glyph.dart';
import '../../../shared/widgets/app_modal.dart';
import '../../../shared/widgets/app_segmented_control.dart';
import '../../../shared/widgets/app_surface.dart';
import '../../../shared/widgets/app_switch.dart';
import '../application/image_source_controller.dart';
import '../application/image_source_editor_controller.dart';
import '../domain/image_source_editor.dart';
import '../domain/image_source_repository.dart';
import 'image_source_editor_status.dart';
import 'image_source_request_panel.dart';

Future<void> openImageSourceEditor(BuildContext context, {String? sourceId}) =>
    Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => ImageSourceEditorPage(sourceId: sourceId),
      ),
    );

class ImageSourceEditorPage extends ConsumerWidget {
  const ImageSourceEditorPage({this.sourceId, super.key});
  final String? sourceId;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final routing = ref.watch(imageSourceControllerProvider);
    if (!routing.ready ||
        sourceId != null &&
            ref.watch(imageSourceRegistryProvider).source(sourceId!) == null) {
      return Scaffold(
        appBar: AppBar(),
        body: Center(
          child: routing.busy
              ? const CircularProgressIndicator()
              : TextButton(
                  onPressed: () =>
                      ref.invalidate(imageSourceControllerProvider),
                  child: Text(context.l10n.retry),
                ),
        ),
      );
    }
    ref.watch(imageSourceEditorProvider(sourceId));
    final editor = ref.read(imageSourceEditorProvider(sourceId).notifier);
    return _EditorForm(
      key: ValueKey((sourceId, editor.session)),
      sourceId: sourceId,
    );
  }
}

class _EditorForm extends ConsumerStatefulWidget {
  const _EditorForm({required this.sourceId, super.key});
  final String? sourceId;
  @override
  ConsumerState<_EditorForm> createState() => _EditorFormState();
}

class _EditorFormState extends ConsumerState<_EditorForm>
    with WidgetsBindingObserver {
  late final ImageSourceEditorController _controller;
  late final Object _session;
  late final TextEditingController _name, _address;
  bool _confirming = false;
  bool _resumed = true, _current = true;
  @override
  void initState() {
    super.initState();
    _controller = ref.read(imageSourceEditorProvider(widget.sourceId).notifier);
    _session = _controller.session;
    final draft = ref.read(imageSourceEditorProvider(widget.sourceId)).draft;
    _name = TextEditingController(text: draft.name);
    _address = TextEditingController(text: draft.address);
    _resumed =
        WidgetsBinding.instance.lifecycleState == null ||
        WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;
    WidgetsBinding.instance.addObserver(this);
    scheduleMicrotask(() {
      if (mounted && identical(_session, _controller.session)) {
        _controller.initializeRequest();
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _resumed = state == AppLifecycleState.resumed;
    _controller.setForeground(_resumed && _current);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _name.dispose();
    _address.dispose();
    scheduleMicrotask(() {
      if (identical(_session, _controller.session)) {
        _controller.releaseSensitive();
      }
    });
    super.dispose();
  }

  bool get _active =>
      mounted &&
      _resumed &&
      identical(_session, _controller.session) &&
      ModalRoute.of(context)?.isCurrent == true;

  void _finish(ModalRoute<dynamic> route) {
    if (!mounted ||
        !identical(_session, _controller.session) ||
        !route.isActive) {
      return;
    }
    final navigator = Navigator.of(context);
    // Complete this editor even if another page now covers it.
    // Never pop whichever route happens to be at the top of the stack.
    if (route.isCurrent) {
      navigator.pop();
    } else {
      navigator.removeRoute(route);
    }
    ref.invalidate(imageSourceEditorProvider(widget.sourceId));
  }

  Future<void> _save() async {
    if (!_active || _confirming) return;
    final route = ModalRoute.of(context)!;
    if (await _controller.save()) _finish(route);
  }

  Future<void> _remove() async {
    if (!_active || _confirming) return;
    final plan = _controller.removal();
    if (plan == null) return;
    final repository = ref.read(imageSourceSelectionRepositoryProvider);
    final route = ModalRoute.of(context)!;
    final s = context.l10n;
    final state = ref.read(imageSourceEditorProvider(widget.sourceId));
    _confirming = true;
    final accepted = await showAppDialog<bool>(
      context: context,
      useSafeArea: false,
      builder: (context) => ImageSourceRemoveDialog(
        message: plan.inUse
            ? s.mirrorRemoveUsing(
                state.original!.label,
                plan.replacement!.label,
              )
            : s.mirrorRemoveUnused(state.original!.label),
        switching: plan.inUse,
      ),
    );
    _confirming = false;
    if (!_active ||
        accepted != true ||
        !identical(
          repository,
          ref.read(imageSourceSelectionRepositoryProvider),
        )) {
      return;
    }
    if (await _controller.remove(plan)) _finish(route);
  }

  Future<void> _reload() async {
    if (_active && !_confirming) await _controller.reload();
  }

  @override
  Widget build(BuildContext context) {
    _current = ModalRoute.isCurrentOf(context) ?? true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _controller.setForeground(_resumed && _current);
    });
    final state = ref.watch(imageSourceEditorProvider(widget.sourceId)),
        draft = state.draft;
    final routing = ref.watch(imageSourceControllerProvider);
    final registry = ref.watch(imageSourceRegistryProvider);
    final demo = ref.watch(demoInteractionsProvider);
    final previewSample = ref
        .watch(customImageFixturesProvider)
        .images
        .where((f) => state.hosts.contains(f.uri.host))
        .firstOrNull;
    final count = registry.sources
        .where((s) => s.kind == ImageSourceKind.custom)
        .length;
    final s = context.l10n, colors = Theme.of(context).colorScheme;
    final editing = widget.sourceId != null,
        disabled = state.saving || state.running;
    final using =
        routing.selection.preferredId == widget.sourceId ||
        routing.selection.selectedId == widget.sourceId ||
        routing.result?.actualId == widget.sourceId;
    Text label(String value) => Text(
      value,
      style: TextStyle(
        fontSize: 13,
        height: 19 / 13,
        color: colors.onSurfaceVariant,
      ),
    );
    Text hint(String value) => Text(
      value,
      style: TextStyle(
        fontSize: 12,
        height: 18 / 12,
        color: colors.onSurfaceVariant,
      ),
    );
    Widget field({
      required String key,
      required TextEditingController controller,
      required String name,
      required String placeholder,
      required int maxLength,
      required ValueChanged<String> onChanged,
      bool url = false,
      bool multiline = false,
    }) => TextField(
      key: ValueKey(key),
      controller: controller,
      readOnly: disabled || (demo && url),
      maxLength: maxLength,
      minLines: multiline ? 2 : 1,
      maxLines: multiline ? 2 : 1,
      keyboardType: url ? TextInputType.url : TextInputType.text,
      autocorrect: false,
      enableSuggestions: !url,
      style: TextStyle(
        fontFamily: url ? 'Inter' : null,
        fontSize: 13,
        height: 20 / 13,
        fontWeight: FontWeight.w400,
      ),
      decoration: InputDecoration(
        hintText: placeholder,
        hintStyle: TextStyle(
          fontFamily: url ? 'Inter' : null,
          color: colors.brightness == Brightness.light
              ? const Color(0xFFA7ADB7)
              : colors.outline,
        ),
        labelText: null,
        counterText: '',
        filled: true,
        fillColor: colors.brightness == Brightness.light
            ? const Color(0xFFF3F5F8)
            : colors.surfaceContainerHigh,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
      ),
      onChanged: onChanged,
    );
    Widget panel(String key, Widget child) =>
        AppSurface.frosted(key: ValueKey(key), child: child);
    return PopScope(
      canPop: !state.saving,
      child: Scaffold(
        appBar: AppBar(
          toolbarHeight: 52,
          automaticallyImplyLeading: false,
          leading: IconButton(
            onPressed: state.saving
                ? null
                : () => Navigator.of(context).maybePop(),
            tooltip: MaterialLocalizations.of(context).backButtonTooltip,
            icon: const AppGlyphIcon(AppGlyph.chevronLeft, size: 22),
          ),
        ),
        body: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                key: const ValueKey('mirror-scroll'),
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Semantics(
                      header: true,
                      child: Text(
                        editing ? s.mirrorEditTitle : s.mirrorAddTitle,
                        style: TextStyle(
                          fontSize: 28,
                          height: 41 / 28,
                          fontWeight: FontWeight.w600,
                          color: colors.onSurface,
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      demo
                          ? s.demoCustomMirror
                          : editing
                          ? s.mirrorEditSubtitle(
                              count,
                              using ? s.mirrorInUse : s.mirrorNotInUse,
                            )
                          : s.mirrorAddSubtitle(count),
                      style: TextStyle(
                        fontSize: 13,
                        height: 20 / 13,
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 20),
                    panel(
                      'mirror-connection',
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 16,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            label(s.mirrorName),
                            const SizedBox(height: 8),
                            Semantics(
                              label: s.mirrorName,
                              child: field(
                                key: 'mirror-name',
                                controller: _name,
                                name: s.mirrorName,
                                placeholder: s.mirrorNamePlaceholder,
                                maxLength: 80,
                                onChanged: (v) =>
                                    _controller.update(draft.copyWith(name: v)),
                              ),
                            ),
                            const SizedBox(height: 8),
                            hint(s.mirrorNameHint),
                            const SizedBox(height: 14),
                            label(s.mirrorMapping),
                            const SizedBox(height: 4),
                            AppSegmentedControl<ImageMappingMode>(
                              key: const ValueKey('mirror-mapping'),
                              compact: true,
                              compactTrackHeight: 40,
                              options: {
                                ImageMappingMode.base: s.mirrorBase,
                                ImageMappingMode.template: s.mirrorTemplate,
                              },
                              value: draft.mode,
                              onChanged: disabled
                                  ? null
                                  : (value) {
                                      final next = draft.copyWith(mode: value);
                                      _address.text = next.address;
                                      _controller.update(next);
                                    },
                            ),
                            const SizedBox(height: 10),
                            label(
                              draft.mode == ImageMappingMode.base
                                  ? s.mirrorBaseLabel
                                  : s.mirrorTemplateLabel,
                            ),
                            const SizedBox(height: 8),
                            Semantics(
                              label: draft.mode == ImageMappingMode.base
                                  ? s.mirrorBaseLabel
                                  : s.mirrorTemplate,
                              child: field(
                                key: 'mirror-address',
                                controller: _address,
                                name: s.mirrorBaseLabel,
                                placeholder: draft.mode == ImageMappingMode.base
                                    ? s.mirrorBasePlaceholder
                                    : s.mirrorTemplatePlaceholder,
                                maxLength: 2048,
                                url: true,
                                multiline:
                                    draft.mode == ImageMappingMode.template,
                                onChanged: (v) => _controller.update(
                                  draft.mode == ImageMappingMode.base
                                      ? draft.copyWith(baseAddress: v)
                                      : draft.copyWith(template: v),
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
                            hint(
                              draft.mode == ImageMappingMode.base
                                  ? s.mirrorBaseHint
                                  : s.mirrorTemplateHint,
                            ),
                            if (draft.address.isNotEmpty &&
                                draft.mapping == null) ...[
                              const SizedBox(height: 8),
                              Text(
                                s.mirrorInvalid,
                                style: TextStyle(color: colors.error),
                              ),
                            ],
                            if (draft.mode == ImageMappingMode.template) ...[
                              const SizedBox(height: 14),
                              hint(s.mirrorTemplateVariables),
                              const SizedBox(height: 14),
                              Container(
                                key: const ValueKey('mirror-preview'),
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: colors.brightness == Brightness.light
                                      ? const Color(0xFFF3F5F8)
                                      : colors.surfaceContainerHigh,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    Text(
                                      s.mirrorPreview,
                                      style: TextStyle(
                                        fontSize: 12,
                                        height: 17 / 12,
                                        color: colors.onSurfaceVariant,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      _preview(
                                        draft,
                                        previewSample,
                                        state.hosts,
                                        s.mirrorPreviewEmpty,
                                        _controller.requestDraft.redactedQuery,
                                      ),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 12,
                                        height: 18 / 12,
                                        fontFamily: 'Inter',
                                        color: colors.onSurfaceVariant,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    if (demo)
                      hint(s.demoCustomNote)
                    else
                      ImageSourceRequestPanel(
                        controller: _controller,
                        state: state,
                      ),
                    const SizedBox(height: 20),
                    panel(
                      'mirror-test-panel',
                      ImageSourceEditorStatus(
                        state: state,
                        controller: _controller,
                      ),
                    ),
                    const SizedBox(height: 20),
                    panel(
                      'mirror-backup-panel',
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 16,
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    s.mirrorBackup,
                                    style: const TextStyle(
                                      fontSize: 15,
                                      height: 22 / 15,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    s.mirrorBackupHint,
                                    style: TextStyle(
                                      fontSize: 12,
                                      height: 17 / 12,
                                      color: colors.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            AppSwitch(
                              key: const ValueKey('mirror-backup'),
                              value: draft.allowBackup,
                              semanticLabel: s.mirrorBackup,
                              onChanged: disabled
                                  ? null
                                  : (v) => _controller.update(
                                      draft.copyWith(allowBackup: v),
                                    ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (editing) ...[
                      const SizedBox(height: 20),
                      TextButton(
                        key: const ValueKey('mirror-remove'),
                        onPressed: disabled ? null : _remove,
                        style: TextButton.styleFrom(
                          minimumSize: const Size.fromHeight(48),
                          foregroundColor: colors.brightness == Brightness.light
                              ? const Color(0xFFFF4D4F)
                              : colors.error,
                        ).withoutPressOverlay(),
                        child: Text(
                          s.mirrorRemove,
                          style: const TextStyle(
                            fontSize: 15,
                            height: 22 / 15,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                    if (state.failure != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: Semantics(
                          liveRegion: true,
                          child: Text(switch (state.failure!) {
                            ImageSourceWriteFailure.capacity =>
                              s.mirrorCapacity,
                            ImageSourceWriteFailure.duplicate =>
                              s.mirrorDuplicate,
                            ImageSourceWriteFailure.conflict =>
                              s.mirrorConflict,
                            ImageSourceWriteFailure.storage =>
                              s.mirrorStorageError,
                            ImageSourceWriteFailure.uncertain =>
                              s.mirrorStorageUncertain,
                            ImageSourceWriteFailure.unavailable =>
                              s.mirrorUnavailable,
                          }, style: TextStyle(color: colors.error)),
                        ),
                      ),
                    if (state.failure == ImageSourceWriteFailure.conflict ||
                        state.failure == ImageSourceWriteFailure.uncertain)
                      TextButton(
                        onPressed: state.saving ? null : _reload,
                        child: Text(s.mirrorReload),
                      ),
                  ],
                ),
              ),
            ),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                child: FilledButton(
                  key: const ValueKey('mirror-save'),
                  onPressed: _controller.canSave ? _save : null,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                    disabledBackgroundColor:
                        colors.brightness == Brightness.light
                        ? const Color(0xFFE7EBF2)
                        : null,
                    disabledForegroundColor:
                        colors.brightness == Brightness.light
                        ? const Color(0xFF98A1AF)
                        : null,
                  ),
                  child: Text(
                    editing ? s.mirrorSaveChanges : s.mirrorSaveUse,
                    style: const TextStyle(
                      fontSize: 15,
                      height: 22 / 15,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

String _preview(
  ImageSourceDraft draft,
  CustomImageFixture? fixture,
  Set<String> hosts,
  String empty,
  String? redactedQuery,
) {
  if (draft.mapping == null || fixture == null) return empty;
  final uri = draft.mapping!.map(RegisteredImageUri(fixture.uri, hosts));
  final publicOrigin = Uri.encodeComponent('${fixture.uri.origin}/');
  final originEnd = uri.query.indexOf(publicOrigin);
  final limit = originEnd >= 0 ? originEnd + publicOrigin.length : 38;
  final query = uri.query.length > limit
      ? '${uri.query.substring(0, limit)}…'
      : uri.query;
  return '${uri.host}${uri.path}${uri.hasQuery ? '?\n$query' : ''}${redactedQuery == null ? '' : '${uri.hasQuery ? '&' : '?\n'}$redactedQuery'}';
}

class ImageSourceRemoveDialog extends StatelessWidget {
  const ImageSourceRemoveDialog({
    required this.message,
    required this.switching,
    super.key,
  });
  final String message;
  final bool switching;
  @override
  Widget build(BuildContext context) {
    final s = context.l10n, colors = Theme.of(context).colorScheme;
    return Dialog(
      insetPadding: const EdgeInsets.all(24),
      backgroundColor: Colors.transparent,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 340),
        child: AppSurface.frosted(
          key: const ValueKey('mirror-remove-dialog'),
          cornerRadius: 22,
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 42),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: colors.brightness == Brightness.light
                        ? const Color(0xFFFAE8E8)
                        : colors.error.withValues(alpha: .08),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Center(
                    child: AppGlyphIcon(
                      AppGlyph.trashOutline,
                      size: 23,
                      color: colors.brightness == Brightness.light
                          ? const Color(0xFFFF4D4F)
                          : colors.error,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  s.mirrorRemoveTitle,
                  style: const TextStyle(
                    fontSize: 20,
                    height: 29 / 20,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    height: 21 / 13,
                    color: colors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: TextButton(
                        onPressed: () => Navigator.pop(context, false),
                        style: TextButton.styleFrom(
                          minimumSize: const Size(48, 48),
                          foregroundColor: colors.onSurface,
                        ).withoutPressOverlay(),
                        child: Text(
                          s.cancel,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton(
                        key: const ValueKey('mirror-remove-confirm'),
                        onPressed: () => Navigator.pop(context, true),
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(48, 48),
                          backgroundColor: colors.brightness == Brightness.light
                              ? const Color(0xFFFF4D4F)
                              : colors.error,
                          foregroundColor: colors.onError,
                        ).withoutPressOverlay(),
                        child: Text(
                          switching ? s.mirrorRemoveSwitch : s.mirrorRemove,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
