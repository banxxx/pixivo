import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../app/theme/app_theme.dart';
import '../../../shared/theme/app_press.dart';
import '../../../shared/theme/collection_style.dart';
import '../../../shared/theme/settings_theme.dart';
import '../../../shared/widgets/app_glyph.dart';
import '../../../shared/widgets/app_modal.dart';
import '../application/translation_controller.dart';
import '../domain/translation_configuration.dart';
import 'translation_components.dart';

enum TranslationTemplate {
  deepseek,
  openai,
  anthropic,
  gemini,
  qwen,
  custom;

  String name(BuildContext context) => switch (this) {
    deepseek => 'DeepSeek',
    openai => 'OpenAI',
    anthropic => 'Anthropic',
    gemini => 'Google Gemini',
    qwen => context.l10n.translationQwen,
    custom => context.l10n.translationCustom,
  };
  TranslationProtocol get protocol => switch (this) {
    anthropic => TranslationProtocol.anthropic,
    gemini => TranslationProtocol.gemini,
    _ => TranslationProtocol.chatCompletions,
  };
  String get baseUrl => switch (this) {
    deepseek => 'https://api.deepseek.com',
    openai => 'https://api.openai.com/v1',
    qwen => 'https://dashscope.aliyuncs.com/compatible-mode/v1',
    _ => '',
  };
}

class TranslationTemplatesSheet extends ConsumerWidget {
  const TranslationTemplatesSheet({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final demo = ref.watch(translationPreviewProvider) != null;
    final l = context.l10n;
    return TranslationSheet(
      title: l.translationAddTitle,
      subtitle: demo ? l.demoProtocolNote : l.translationTemplateNote,
      height: 606,
      onClose: () => Navigator.pop(context),
      children: [
        for (final template in TranslationTemplate.values) ...[
          TranslationRow(
            template.name(context),
            demo
                ? protocolLabel(template.protocol)
                : template.protocol != TranslationProtocol.chatCompletions
                ? l.translationUnavailable
                : template == TranslationTemplate.custom
                ? l.translationCustomNote
                : l.translationCompatible,
            height: 64,
            padding: 0,
            onTap:
                !demo &&
                    template.protocol != TranslationProtocol.chatCompletions
                ? null
                : () => Navigator.pop(context, template),
          ),
          if (template != TranslationTemplate.values.last)
            const Divider(height: 1, thickness: 1),
        ],
        const SizedBox(height: 12),
        TranslationNote(demo ? l.demoNoKey : l.translationTemplateFooter),
      ],
    );
  }
}

class TranslationProtocolSheet extends ConsumerStatefulWidget {
  const TranslationProtocolSheet({super.key});
  @override
  ConsumerState<TranslationProtocolSheet> createState() => _ProtocolState();
}

class _ProtocolState extends ConsumerState<TranslationProtocolSheet> {
  late TranslationProtocol _protocol;
  late bool _noAuth;
  @override
  void initState() {
    super.initState();
    final v = ref.read(translationControllerProvider).draft!;
    _protocol = v.protocol;
    _noAuth = !v.requiresKey;
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final demo = ref.watch(translationPreviewProvider) != null;
    return TranslationSheet(
      key: const ValueKey('translation-protocol-sheet'),
      title: l.translationProtocol,
      subtitle: demo ? l.demoProtocolNote : l.translationProtocolNote,
      height: 522,
      onClose: () => Navigator.pop(context),
      footer: TranslationButton(
        l.translationUseProtocol,
        onPressed: () {
          ref
              .read(translationControllerProvider.notifier)
              .change(protocol: _protocol, requiresKey: !_noAuth);
          Navigator.pop(context);
        },
      ),
      children: [
        for (final protocol in TranslationProtocol.values) ...[
          if (protocol != TranslationProtocol.values.first)
            const Divider(height: 1),
          TranslationRow(
            protocolLabel(protocol),
            demo
                ? l.demoProtocol
                : protocol == TranslationProtocol.chatCompletions
                ? l.translationCompatible
                : l.translationUnavailable,
            height: 64,
            padding: 0,
            trailing: AppGlyphIcon(
              _protocol == protocol
                  ? AppGlyph.circleCheck
                  : AppGlyph.radioEmpty,
              size: 20,
              color: _protocol == protocol
                  ? AppActionColors.of(context).onSoft
                  : AppColors.commentMutedIconFor(Theme.of(context).brightness),
            ),
            onTap: demo || protocol == TranslationProtocol.chatCompletions
                ? () => setState(() => _protocol = protocol)
                : null,
          ),
        ],
        const SizedBox(height: 12),
        TranslationNote(
          demo ? l.demoProtocolSwitch : l.translationProtocolChange,
        ),
        if (!demo)
          CheckboxListTile(
            value: _noAuth,
            contentPadding: EdgeInsets.zero,
            title: TranslationNote(l.translationNoAuth),
            onChanged: (value) => setState(() => _noAuth = value ?? false),
          ),
      ],
    );
  }
}

Future<bool?> showTranslationTest(
  BuildContext context, {
  bool current = false,
}) => showAppBottomSheet<bool>(
  context: context,
  showDragHandle: false,
  backgroundColor: Colors.transparent,
  barrierColor: const Color(0x660B0C0E),
  builder: (_) => TranslationTestPanel(current: current, start: true),
);

class TranslationTestPanel extends ConsumerStatefulWidget {
  const TranslationTestPanel({
    this.current = false,
    this.start = false,
    this.onClose,
    super.key,
  });
  final bool current, start;
  final VoidCallback? onClose;
  @override
  ConsumerState<TranslationTestPanel> createState() => _TestState();
}

class _TestState extends ConsumerState<TranslationTestPanel> {
  @override
  void initState() {
    super.initState();
    if (widget.start) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          unawaited(ref.read(translationControllerProvider.notifier).test());
        }
      });
    }
  }

  void _close() {
    ref.read(translationControllerProvider.notifier).cancel();
    if (widget.onClose != null) {
      widget.onClose!();
    } else {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(translationControllerProvider), l = context.l10n;
    final c = ref.read(translationControllerProvider.notifier),
        v = state.draft!;
    final passed = state.reply != null && v.tested && !state.testing;
    final colors = Theme.of(context).colorScheme;
    final title = state.testing
        ? l.translationTesting
        : state.failure != null
        ? translationFailureLabel(context, state.failure!)
        : passed
        ? l.translationPassedTime(
            (state.reply!.elapsed.inMilliseconds / 1000).toStringAsFixed(1),
          )
        : l.translationCancelled;
    return PopScope(
      canPop: !state.saving,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) c.cancel();
      },
      child: TranslationSheet(
        title: l.translationTestTitle,
        subtitle: ref.watch(translationPreviewProvider) != null
            ? l.demoTestNote
            : l.translationTestSubtitle,
        height: 512,
        onClose: state.saving ? null : _close,
        footer: state.testing
            ? TranslationButton(
                l.translationCancelTest,
                primary: false,
                onPressed: _close,
              )
            : passed
            ? TranslationButton(
                widget.current ? l.translationDone : l.translationSaveUse,
                onPressed: state.saving || state.mustReload
                    ? null
                    : () async {
                        if (widget.current) {
                          Navigator.pop(context, false);
                          return;
                        }
                        if (await c.save(activate: true) && context.mounted) {
                          Navigator.pop(context, true);
                        }
                      },
              )
            : Row(
                children: [
                  Expanded(
                    child: TranslationButton(
                      l.translationModify,
                      primary: false,
                      onPressed: () {
                        c.cancel();
                        Navigator.pop(context, false);
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TranslationButton(
                      l.translationRetry,
                      onPressed: state.busy || state.mustReload ? null : c.test,
                    ),
                  ),
                ],
              ),
        children: [
          Row(
            children: [
              AppGlyphIcon(
                passed
                    ? AppGlyph.circleCheck
                    : state.failure != null
                    ? AppGlyph.circleAlert
                    : AppGlyph.loaderCircle,
                size: 24,
                color: state.failure != null
                    ? colors.error
                    : AppActionColors.of(context).onSoft,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TranslationRow(
                  v.selectedModel,
                  '${v.name} · ${ref.watch(translationPreviewProvider) == null ? l.translationCompatible : protocolLabel(v.protocol)}',
                  height: 46,
                  padding: 0,
                  verticalPadding: 0,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            key: const ValueKey('translation-test-sample'),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: CollectionStyle.panel(context),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TranslationNote(l.translationSample),
                const SizedBox(height: 8),
                const Text(
                  translationTestInput,
                  style: TextStyle(fontSize: 16, height: 1.5),
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: Divider(height: 1),
                ),
                TranslationNote(l.translationReply),
                const SizedBox(height: 8),
                Text(
                  state.testing
                      ? l.translationWaiting
                      : state.reply?.text ?? l.translationNoReply,
                  style: TextStyle(
                    fontSize: 16,
                    height: 1.5,
                    color: state.failure != null && state.reply == null
                        ? colors.onSurfaceVariant
                        : colors.onSurface,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Semantics(
            liveRegion: true,
            child: Text(
              title,
              style: TextStyle(
                fontSize: 14,
                height: 1.5,
                color: state.failure != null
                    ? colors.error
                    : passed
                    ? (colors.brightness == Brightness.dark
                          ? const Color(0xFF7AD1A3)
                          : const Color(0xFF287451))
                    : colors.onSurface,
              ),
            ),
          ),
          const SizedBox(height: 4),
          TranslationNote(
            state.testing
                ? l.translationTestingNote
                : state.failure == TranslationFailure.authentication
                ? l.translationAuthNote
                : passed
                ? l.translationPassedNote
                : l.translationSaveNote,
          ),
        ],
      ),
    );
  }
}

class TranslationModelsSheet extends ConsumerStatefulWidget {
  const TranslationModelsSheet({this.editor = false, super.key});
  final bool editor;
  @override
  ConsumerState<TranslationModelsSheet> createState() => _ModelsState();
}

class _ModelsState extends ConsumerState<TranslationModelsSheet> {
  String _query = '', _selected = '';
  bool _manual = false, _testing = false;
  final _id = TextEditingController(), _name = TextEditingController();
  @override
  void initState() {
    super.initState();
    _selected = ref.read(translationControllerProvider).draft!.selectedModel;
  }

  @override
  void dispose() {
    _id.dispose();
    _name.dispose();
    super.dispose();
  }

  void _close() {
    ref.read(translationControllerProvider.notifier).cancel();
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(translationControllerProvider),
        v = s.draft!,
        l = context.l10n;
    final c = ref.read(translationControllerProvider.notifier);
    if (_testing) {
      return TranslationTestPanel(
        onClose: () => setState(() => _testing = false),
      );
    }
    if (_manual) {
      return TranslationSheet(
        title: l.translationManualTitle,
        subtitle: l.translationManualSubtitle,
        height: 482,
        onClose: () => setState(() => _manual = false),
        footer: TranslationButton(
          l.translationAddModel,
          onPressed: () {
            if (c.addModel(_id.text.trim(), _name.text.trim(), select: false)) {
              setState(() {
                _selected = _id.text.trim();
                _manual = false;
              });
            }
          },
        ),
        children: [
          TranslationField(
            label: l.translationModelId,
            controller: _id,
            fieldKey: const ValueKey('translation-manual-id'),
          ),
          const SizedBox(height: 12),
          TranslationField(label: l.translationModelName, controller: _name),
          const SizedBox(height: 16),
          TranslationNote(l.translationModelNote),
          if (s.failure != null) ...[
            const SizedBox(height: 12),
            TranslationNote(
              translationFailureLabel(context, s.failure!),
              error: true,
            ),
          ],
        ],
      );
    }
    final candidates = v.models
        .where(
          (m) => ('${m.id} ${m.name}').toLowerCase().contains(
            _query.toLowerCase(),
          ),
        )
        .toList(growable: false);
    final actions = AppActionColors.of(context);
    final muted = AppColors.commentMutedIconFor(Theme.of(context).brightness);
    final tested = v.testedModels.contains(_selected);
    final canConfirm =
        v.models.any((m) => m.id == _selected) && !s.busy && !s.mustReload;
    return TranslationSheet(
      title: widget.editor ? l.translationChooseTest : l.translationSwitchTitle,
      subtitle: l.translationSwitchSubtitle,
      height: 662,
      onClose: s.saving ? null : _close,
      footer: TranslationButton(
        widget.editor
            ? l.translationPick
            : tested
            ? l.translationUse
            : l.translationTestSwitch,
        onPressed: !canConfirm
            ? null
            : () async {
                c.selectModel(_selected);
                if (widget.editor) {
                  Navigator.pop(context);
                  return;
                }
                if (tested) {
                  if (await c.save(activate: true) && context.mounted) {
                    Navigator.pop(context);
                  }
                  return;
                }
                setState(() => _testing = true);
                unawaited(c.test());
              },
      ),
      children: [
        if (!widget.editor) ...[
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final vendor in s.directory.vendors)
                  Padding(
                    padding: EdgeInsets.only(
                      right: vendor == s.directory.vendors.last ? 0 : 8,
                    ),
                    child: SizedBox(
                      width: s.directory.vendors.length <= 3
                          ? (MediaQuery.sizeOf(context).width -
                                    40 -
                                    8 * (s.directory.vendors.length - 1)) /
                                s.directory.vendors.length
                          : 140,
                      child: TextButton(
                        style: TextButton.styleFrom(
                          minimumSize: const Size(48, 48),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 12,
                          ),
                          backgroundColor: v.id == vendor.id
                              ? actions.soft
                              : CollectionStyle.panel(context),
                          foregroundColor: v.id == vendor.id
                              ? actions.onSoft
                              : Theme.of(context).colorScheme.onSurfaceVariant,
                          textStyle: Theme.of(context).textTheme.bodyMedium!
                              .copyWith(
                                fontSize: 13,
                                height: 18 / 13,
                                fontWeight: FontWeight.w400,
                              ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ).withoutPressOverlay(),
                        onPressed: s.saving
                            ? null
                            : () {
                                c.openVendor(vendor);
                                setState(
                                  () => _selected = ref
                                      .read(translationControllerProvider)
                                      .draft!
                                      .selectedModel,
                                );
                              },
                        child: Text(vendor.name, textAlign: TextAlign.center),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],
        TextField(
          key: const ValueKey('translation-model-search'),
          onChanged: (value) => setState(() => _query = value),
          cursorColor: actions.onSoft,
          style: const TextStyle(fontSize: 14, height: 20 / 14),
          decoration: SettingsTheme.field(context, inset: true).copyWith(
            hintText: l.translationSearch,
            hintStyle: TextStyle(color: muted, fontSize: 14, height: 20 / 14),
            prefixIconConstraints: const BoxConstraints(
              minWidth: 38,
              minHeight: 48,
            ),
            prefixIcon: Padding(
              padding: const EdgeInsetsDirectional.only(start: 12, end: 8),
              child: Center(
                widthFactor: 1,
                heightFactor: 1,
                child: AppGlyphIcon(AppGlyph.search, size: 18, color: muted),
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: TranslationButton(
                s.discovering ? l.translationCancel : l.translationDiscover,
                primary: false,
                onPressed: s.discovering
                    ? c.cancel
                    : s.busy || s.mustReload
                    ? null
                    : c.discover,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: TranslationButton(
                l.translationManual,
                primary: false,
                onPressed: s.busy ? null : () => setState(() => _manual = true),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (candidates.isEmpty) TranslationNote(l.translationEmptyModels),
        for (final (index, m) in candidates.indexed) ...[
          if (index > 0) const Divider(height: 1),
          TranslationRow(
            m.label,
            s.directory.active?.id == v.id &&
                    s.directory.active?.version == v.version &&
                    s.directory.active?.selectedModel == m.id
                ? '${l.translationCurrent} · ${l.translationTested}'
                : m.id == _selected && !v.testedModels.contains(m.id)
                ? l.translationSelected
                : v.testedModels.contains(m.id)
                ? l.translationTested
                : m.name.isEmpty
                ? l.translationUntested
                : m.id,
            height: 74,
            padding: 0,
            trailing: AppGlyphIcon(
              m.id == _selected ? AppGlyph.circleCheck : AppGlyph.radioEmpty,
              size: 20,
              color: m.id == _selected ? actions.onSoft : muted,
            ),
            onTap: s.busy ? null : () => setState(() => _selected = m.id),
          ),
        ],
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: actions.soft,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                tested ? l.translationTested : l.translationNeedTest,
                style: const TextStyle(fontSize: 14, height: 1.5),
              ),
              const SizedBox(height: 4),
              TranslationNote(
                ref.watch(translationPreviewProvider) != null
                    ? l.demoDiscover
                    : l.translationDiscoverNote,
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        TranslationNote(
          ref.watch(translationPreviewProvider) != null
              ? l.demoUsage
              : l.translationListUsage,
        ),
        if (s.discoveryEmpty) TranslationNote(l.translationNoResults),
        if (s.failure != null)
          TranslationNote(
            translationFailureLabel(context, s.failure!),
            error: true,
          ),
      ],
    );
  }
}
