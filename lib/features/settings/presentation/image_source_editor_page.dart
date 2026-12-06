import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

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
    return _EditorForm(key: ValueKey(sourceId), sourceId: sourceId);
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
  late final TextEditingController _name, _address;
  bool _resumed = true, _current = true;
  @override
  void initState() {
    super.initState();
    _controller = ref.read(imageSourceEditorProvider(widget.sourceId).notifier);
    final draft = ref.read(imageSourceEditorProvider(widget.sourceId)).draft;
    _name = TextEditingController(text: draft.name);
    _address = TextEditingController(text: draft.address);
    _resumed =
        WidgetsBinding.instance.lifecycleState == null ||
        WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;
    WidgetsBinding.instance.addObserver(this);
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
    scheduleMicrotask(() => _controller.setForeground(false));
    super.dispose();
  }

  void _finish() {
    if (!mounted) return;
    ref.invalidate(imageSourceEditorProvider(widget.sourceId));
    Navigator.of(context).pop();
  }

  Future<void> _save() async {
    if (await _controller.save()) _finish();
  }

  Future<void> _remove() async {
    final plan = _controller.removal();
    if (plan == null) return;
    final s = context.l10n;
    final state = ref.read(imageSourceEditorProvider(widget.sourceId));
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
    if (!mounted || accepted != true) return;
    if (await _controller.remove(plan)) _finish();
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
    }) => TextField(
      key: ValueKey(key),
      controller: controller,
      readOnly: disabled,
      maxLength: maxLength,
      keyboardType: url ? TextInputType.url : TextInputType.text,
      autocorrect: false,
      enableSuggestions: !url,
      style: const TextStyle(fontSize: 13, height: 20 / 13),
      decoration: InputDecoration(
        hintText: placeholder,
        labelText: null,
        counterText: '',
        filled: true,
        fillColor: colors.brightness == Brightness.light
            ? const Color(0xFFF5F6F8)
            : colors.surfaceContainerHigh,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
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
                          fontWeight: FontWeight.w500,
                          color: colors.onSurface,
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      editing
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
                                  : s.mirrorTemplate,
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
                            if (draft.mode == ImageMappingMode.template &&
                                draft.mapping != null &&
                                ref
                                    .watch(customImageFixturesProvider)
                                    .images
                                    .isNotEmpty) ...[
                              const SizedBox(height: 12),
                              label(s.mirrorPreview),
                              const SizedBox(height: 4),
                              Text(
                                draft.mapping!
                                    .map(
                                      RegisteredImageUri(
                                        ref
                                            .read(customImageFixturesProvider)
                                            .images
                                            .first
                                            .uri,
                                        state.hosts,
                                      ),
                                    )
                                    .toString(),
                                key: const ValueKey('mirror-preview'),
                                style: const TextStyle(
                                  fontSize: 12,
                                  height: 1.5,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    panel(
                      'mirror-advanced',
                      Tooltip(
                        message: s.mirrorAdvancedPending,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 12,
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      s.mirrorAdvanced,
                                      style: const TextStyle(
                                        fontSize: 15,
                                        height: 22 / 15,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    hint(s.mirrorPublic),
                                  ],
                                ),
                              ),
                              AppGlyphIcon(
                                AppGlyph.chevronDown,
                                size: 18,
                                color: colors.outline,
                              ),
                            ],
                          ),
                        ),
                      ),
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
                          foregroundColor: colors.error,
                        ),
                        child: Text(
                          s.mirrorRemove,
                          style: const TextStyle(fontSize: 15, height: 22 / 15),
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
                            ImageSourceWriteFailure.unavailable =>
                              s.mirrorUnavailable,
                          }, style: TextStyle(color: colors.error)),
                        ),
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
                  ),
                  child: Text(
                    editing ? s.mirrorSaveChanges : s.mirrorSaveUse,
                    style: const TextStyle(fontSize: 15, height: 22 / 15),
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
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 42),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: colors.error.withValues(alpha: .08),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Center(
                    child: AppGlyphIcon(
                      AppGlyph.trash,
                      size: 24,
                      color: colors.error,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  s.mirrorRemoveTitle,
                  style: const TextStyle(fontSize: 20, height: 29 / 20),
                ),
                const SizedBox(height: 16),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    height: 21 / 14,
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
                        ),
                        child: Text(s.cancel),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton(
                        key: const ValueKey('mirror-remove-confirm'),
                        onPressed: () => Navigator.pop(context, true),
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(48, 48),
                          backgroundColor: colors.error,
                          foregroundColor: colors.onError,
                        ),
                        child: Text(
                          switching ? s.mirrorRemoveSwitch : s.mirrorRemove,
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
