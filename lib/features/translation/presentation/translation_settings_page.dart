import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../app/theme/app_theme.dart';
import '../../../shared/theme/settings_theme.dart';
import '../../../shared/widgets/app_glyph.dart';
import '../../../shared/widgets/app_surface.dart';
import '../../../shared/widgets/app_modal.dart';
import '../application/translation_controller.dart';
import '../domain/translation_configuration.dart';
import 'translation_components.dart';
import 'translation_sheets.dart';

class TranslationSettingsPage extends StatelessWidget {
  const TranslationSettingsPage({this.fromReader = false, super.key});
  final bool fromReader;
  @override
  Widget build(BuildContext context) =>
      SettingsTheme(child: _TranslationSettingsBody(fromReader: fromReader));
}

class _TranslationSettingsBody extends ConsumerStatefulWidget {
  const _TranslationSettingsBody({required this.fromReader});
  final bool fromReader;
  @override
  ConsumerState<_TranslationSettingsBody> createState() =>
      _TranslationSettingsPageState();
}

class _TranslationSettingsPageState
    extends ConsumerState<_TranslationSettingsBody>
    with WidgetsBindingObserver {
  bool _editing = false, _visible = false, _allowPop = false;
  final _name = TextEditingController(),
      _url = TextEditingController(),
      _key = TextEditingController();
  late final TranslationController _controller;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _controller = ref.read(translationControllerProvider.notifier);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_controller.load());
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _name.dispose();
    _url.dispose();
    _key.dispose();
    Future.microtask(_controller.releaseSession);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed && _visible) {
      setState(() => _visible = false);
    }
  }

  bool get _demo => ref.watch(translationPreviewProvider) != null;

  void _hide() {
    if (_visible) setState(() => _visible = false);
  }

  void _edit(TranslationVendor vendor) {
    _hide();
    _controller.openVendor(vendor);
    final draft = ref.read(translationControllerProvider).draft!;
    _name.text = draft.name;
    _url.text = draft.baseUrl;
    _key.clear();
    setState(() => _editing = true);
  }

  Future<void> _leave() async {
    final state = ref.read(translationControllerProvider);
    if (state.saving) return;
    _hide();
    _controller.cancel();
    if (_editing) {
      setState(() => _editing = false);
      return;
    }
    if (_controller.hasDrafts) {
      final discard = await showAppConfirmation(
        context: context,
        title: context.l10n.translationDiscardTitle,
        message: context.l10n.translationDiscardNote,
        confirmLabel: context.l10n.translationDiscard,
        cancelLabel: context.l10n.translationKeep,
      );
      if (!discard || !mounted) return;
    }
    _controller.discardSession();
    setState(() => _allowPop = true);
    if (mounted && Navigator.of(context).canPop()) Navigator.of(context).pop();
  }

  Future<void> _add() async {
    _hide();
    final template = await showAppBottomSheet<TranslationTemplate>(
      context: context,
      showDragHandle: false,
      backgroundColor: Colors.transparent,
      barrierColor: const Color(0x660B0C0E),
      builder: (_) => const TranslationTemplatesSheet(),
    );
    if (template == null || !mounted) return;
    _controller.create(
      template.name(context),
      template.baseUrl,
      template.protocol,
    );
    final v = ref.read(translationControllerProvider).draft!;
    _edit(v);
  }

  Future<void> _models({bool editor = false}) async {
    _hide();
    final state = ref.read(translationControllerProvider);
    if (!editor) {
      final initial =
          state.directory.active ?? state.directory.vendors.firstOrNull;
      if (initial == null) return;
      _controller.openVendor(state.directory.vendor(initial.id) ?? initial);
    }
    final result = await showAppBottomSheet<bool>(
      context: context,
      showDragHandle: false,
      backgroundColor: Colors.transparent,
      barrierColor: const Color(0x660B0C0E),
      builder: (_) => TranslationModelsSheet(editor: editor),
    );
    _controller.cancel();
    if (result == false &&
        mounted &&
        ref.read(translationControllerProvider).draft != null) {
      _edit(ref.read(translationControllerProvider).draft!);
    }
  }

  Future<void> _test({bool current = false}) async {
    _hide();
    FocusManager.instance.primaryFocus?.unfocus();
    if (current) {
      final active = ref.read(translationControllerProvider).directory.active;
      if (active == null) {
        await _models();
        return;
      }
      _controller.openVendor(active, snapshot: true);
    }
    final saved = await showTranslationTest(context, current: current);
    _controller.cancel();
    final failed = ref.read(translationControllerProvider);
    if (current && saved == false && failed.failure != null) {
      final vendor = failed.directory.vendor(failed.draft!.id)!;
      _controller.closeSnapshot();
      if (mounted) _edit(vendor);
    } else if (current) {
      _controller.closeSnapshot();
    }
    if (saved == true && mounted) setState(() => _editing = false);
  }

  Future<void> _save() async {
    _hide();
    FocusManager.instance.primaryFocus?.unfocus();
    if (await _controller.save() && mounted) {
      _key.clear();
      setState(() => _editing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(translationControllerProvider);
    final l = context.l10n;
    return PopScope(
      canPop: _allowPop,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) unawaited(_leave());
      },
      child: Scaffold(
        appBar: AppBar(
          toolbarHeight: 52,
          leading: IconButton(
            tooltip: l.back,
            onPressed: state.saving ? null : _leave,
            icon: const AppGlyphIcon(AppGlyph.chevronLeft, size: 22),
          ),
        ),
        body: SingleChildScrollView(
          key: const ValueKey('translation-scroll'),
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Column(
                key: const ValueKey('translation-heading'),
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _editing ? l.translationVendorTitle : l.translationTitle,
                    style: const TextStyle(fontSize: 28, height: 35 / 28),
                  ),
                  const SizedBox(height: 4),
                  TranslationNote(
                    _demo
                        ? l.demoProtocolNote
                        : _editing
                        ? l.translationVendorSubtitle
                        : state.directory.vendors.isEmpty
                        ? l.translationEmptySubtitle
                        : l.translationSubtitle,
                  ),
                ],
              ),
              if (state.loading)
                const Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (_editing && state.draft != null)
                ..._editor(state)
              else if (state.directory.vendors.isEmpty)
                ..._empty()
              else
                ..._manager(state),
              if (state.failure != null) ...[
                const SizedBox(height: 16),
                Semantics(
                  liveRegion: true,
                  child: TranslationNote(
                    translationFailureLabel(context, state.failure!),
                    error: true,
                  ),
                ),
                if (state.mustReload ||
                    state.failure == TranslationFailure.storage)
                  TextButton(
                    onPressed: state.busy
                        ? null
                        : () async {
                            _hide();
                            if (_controller.hasDrafts) {
                              final discard = await showAppConfirmation(
                                context: context,
                                title: l.translationDiscardTitle,
                                message: l.translationDiscardNote,
                                confirmLabel: l.translationReload,
                                cancelLabel: l.translationKeep,
                              );
                              if (!discard || !mounted) return;
                            }
                            await _controller.load(reset: true);
                            if (mounted) {
                              _key.clear();
                              setState(() => _editing = false);
                            }
                          },
                    child: Text(l.translationReload),
                  ),
              ],
            ],
          ),
        ),
        bottomNavigationBar: Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            8,
            20,
            math.max(MediaQuery.paddingOf(context).bottom, 18),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_editing)
                Row(
                  children: [
                    Expanded(
                      child: TranslationButton(
                        l.translationSave,
                        key: const ValueKey('translation-save'),
                        primary: false,
                        onPressed: state.busy || state.mustReload
                            ? null
                            : _save,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TranslationButton(
                        l.translationTest,
                        key: const ValueKey('translation-test'),
                        onPressed: state.busy || state.mustReload
                            ? null
                            : () => _test(),
                      ),
                    ),
                  ],
                )
              else
                TranslationButton(
                  state.directory.vendors.isEmpty
                      ? l.translationSkip
                      : widget.fromReader
                      ? l.translationReturn
                      : l.translationDone,
                  primary: state.directory.vendors.isNotEmpty,
                  onPressed: state.saving ? null : _leave,
                ),
              const SizedBox(height: 8),
              Text(
                _editing
                    ? (_demo ? l.demoUsage : l.translationUsage)
                    : state.directory.vendors.isEmpty
                    ? ''
                    : l.translationReturnNote,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 11,
                  height: 17 / 11,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 3),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _editor(TranslationState state) {
    final l = context.l10n;
    final v = state.draft!;
    final enabled = !state.busy && !state.mustReload;
    return [
      const SizedBox(height: 16),
      AppSurface.frosted(
        key: const ValueKey('translation-config'),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              TranslationField(
                label: l.translationName,
                controller: _name,
                enabled: enabled,
                fieldKey: const ValueKey('translation-name'),
                onChanged: (value) => _controller.change(name: value),
              ),
              const SizedBox(height: 10),
              TranslationRow(
                l.translationProtocol,
                protocolLabel(v.protocol),
                height: 48,
                padding: 0,
                verticalPadding: 2.5,
                trailing: AppGlyphIcon(
                  AppGlyph.chevronDown,
                  size: 20,
                  color: AppColors.commentMutedIconFor(
                    Theme.of(context).brightness,
                  ),
                ),
                onTap: !enabled
                    ? null
                    : () async {
                        _hide();
                        FocusManager.instance.primaryFocus?.unfocus();
                        await showAppBottomSheet<void>(
                          context: context,
                          showDragHandle: false,
                          backgroundColor: Colors.transparent,
                          barrierColor: const Color(0x660B0C0E),
                          builder: (_) => const TranslationProtocolSheet(),
                        );
                        if (mounted &&
                            ref
                                    .read(translationControllerProvider)
                                    .draft
                                    ?.version !=
                                v.version) {
                          _key.clear();
                        }
                      },
              ),
              const SizedBox(height: 10),
              TranslationField(
                label: l.translationBaseUrl,
                controller: _url,
                enabled: enabled && !_demo,
                fieldKey: const ValueKey('translation-url'),
                onChanged: (value) {
                  _key.clear();
                  _hide();
                  _controller.change(baseUrl: value);
                },
              ),
              const SizedBox(height: 10),
              TranslationField(
                label: l.translationApiKey,
                controller: _key,
                enabled: enabled && v.requiresKey,
                fieldKey: const ValueKey('translation-key'),
                obscure: !_visible,
                hint: _demo
                    ? l.demoProtocol
                    : v.credentialRef != null
                    ? (_controller.pendingCredential
                          ? l.translationSessionKey
                          : l.translationSavedKey)
                    : null,
                onChanged: _controller.replaceKey,
                suffix: _demo
                    ? null
                    : IconButton(
                        key: const ValueKey('translation-key-eye'),
                        padding: const EdgeInsetsDirectional.only(end: 12),
                        constraints: const BoxConstraints(
                          minWidth: 60,
                          minHeight: 48,
                        ),
                        tooltip: _visible
                            ? l.translationHideKey
                            : l.translationShowKey,
                        onPressed: !enabled || !v.requiresKey
                            ? null
                            : () => setState(() => _visible = !_visible),
                        icon: AppGlyphIcon(
                          _visible
                              ? AppGlyph.eyeOffOutline
                              : AppGlyph.eyeOutline,
                          size: 20,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
      const SizedBox(height: 16),
      TranslationNote(
        _demo
            ? l.demoNoKey
            : _visible
            ? l.translationKeyVisible
            : l.translationKeyNote,
      ),
      const SizedBox(height: 16),
      AppSurface.frosted(
        key: const ValueKey('translation-model-row'),
        child: TranslationRow(
          l.translationTest,
          v.selectedModel.isEmpty ? l.translationNoModel : v.selectedModel,
          onTap: enabled ? () => _models(editor: true) : null,
        ),
      ),
      const SizedBox(height: 16),
      TranslationNote(l.translationSaveNote),
    ];
  }

  List<Widget> _manager(TranslationState state) {
    final l = context.l10n;
    final active = state.directory.active;
    return [
      const SizedBox(height: 14),
      AppSurface.frosted(
        key: const ValueKey('translation-current'),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TranslationNote(l.translationCurrent),
              const SizedBox(height: 12),
              TranslationRow(
                active?.selectedModel ?? l.translationPending,
                active == null
                    ? l.translationSaveNote
                    : '${active.name} · ${state.lastTest?.matches(active) == true && state.lastTest?.failure != null ? translationFailureLabel(context, state.lastTest!.failure!) : l.translationCurrentPassed}',
                padding: 0,
                height: 50,
                verticalPadding: 0,
                trailing: AppGlyphIcon(
                  active == null ? AppGlyph.circleAlert : AppGlyph.circleCheck,
                  size: 20,
                  color: AppActionColors.of(context).onSoft,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TranslationButton(
                      l.translationSwitch,
                      primary: false,
                      accent: true,
                      onPressed: () => _models(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TranslationButton(
                      l.translationTest,
                      primary: false,
                      onPressed: () => _test(current: true),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
      const SizedBox(height: 14),
      Row(
        children: [
          Expanded(child: TranslationNote(l.translationVendors)),
          TextButton(
            onPressed: _add,
            child: Row(
              children: [
                const AppGlyphIcon(AppGlyph.plus, size: 16),
                const SizedBox(width: 8),
                Text(
                  l.translationAdd,
                  style: const TextStyle(fontWeight: FontWeight.w400),
                ),
              ],
            ),
          ),
        ],
      ),
      const SizedBox(height: 8),
      AppSurface.frosted(
        key: const ValueKey('translation-vendors'),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Column(
            children: [
              for (final v in state.directory.vendors)
                TranslationRow(
                  v.name,
                  l.translationVendorSummary(
                    v.models.length,
                    active?.id == v.id
                        ? l.translationCurrent
                        : v.tested
                        ? l.translationTested
                        : l.translationUntested,
                  ),
                  height: 64,
                  onTap: () => _edit(v),
                ),
            ],
          ),
        ),
      ),
      const SizedBox(height: 14),
      TranslationNote(l.translationChangeNote),
      const SizedBox(height: 14),
      TranslationNote(_demo ? l.demoUsage : l.translationDataNote),
      if (_controller.hasDrafts) ...[
        const SizedBox(height: 12),
        TranslationNote(l.translationDraftNotice),
        if (_controller.pendingVendor != null)
          TextButton(
            onPressed: () => _edit(_controller.pendingVendor!),
            child: Text(l.translationKeep),
          ),
      ],
    ];
  }

  List<Widget> _empty() {
    final l = context.l10n;
    return [
      const SizedBox(height: 16),
      AppSurface.frosted(
        key: const ValueKey('translation-empty'),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 12),
              Center(
                child: SizedBox(
                  width: 52,
                  height: 52,
                  child: const Center(
                    child: AppGlyphIcon(AppGlyph.language, size: 36),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                l.translationEmptyTitle,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 20, height: 1.5),
              ),
              const SizedBox(height: 12),
              Text(
                l.translationEmptyNote,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14,
                  height: 1.5,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 12),
              TranslationButton(l.translationAddVendor, onPressed: _add),
            ],
          ),
        ),
      ),
      const SizedBox(height: 16),
      const SizedBox(height: 12),
      for (final item in [
        (
          l.translationStep1,
          _demo ? l.demoNoKey : l.translationStep1Note,
          AppGlyph.keyOutline,
        ),
        (
          l.translationStep2,
          _demo ? l.demoDiscover : l.translationStep2Note,
          AppGlyph.listOutline,
        ),
        (l.translationStep3, l.translationStep3Note, AppGlyph.circleCheck),
      ])
        TranslationRow(
          item.$1,
          item.$2,
          height: 72,
          padding: 4,
          trailing: AppGlyphIcon(
            item.$3,
            size: 20,
            color: item.$3 == AppGlyph.circleCheck
                ? AppActionColors.of(context).onSoft
                : AppColors.commentMutedIconFor(Theme.of(context).brightness),
          ),
        ),
      const SizedBox(height: 12),
      const SizedBox(height: 16),
      TranslationNote(_demo ? l.demoUsage : l.translationSendNote),
      if (_controller.hasDrafts && _controller.pendingVendor != null)
        TextButton(
          onPressed: () => _edit(_controller.pendingVendor!),
          child: Text(l.translationKeep),
        ),
    ];
  }
}
