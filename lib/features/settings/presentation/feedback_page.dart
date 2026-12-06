import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/widgets/app_glyph.dart';
import '../../../shared/widgets/app_modal.dart';
import '../../../shared/widgets/app_surface.dart';
import '../application/feedback_controller.dart';
import '../domain/app_release.dart';
import '../domain/feedback.dart';
import 'feedback_widgets.dart';
import 'information_components.dart';
import 'settings_row.dart';
import 'settings_sections.dart';

class FeedbackPage extends ConsumerStatefulWidget {
  const FeedbackPage({super.key});
  @override
  ConsumerState<FeedbackPage> createState() => _FeedbackPageState();
}

class _FeedbackPageState extends ConsumerState<FeedbackPage> {
  late final TextEditingController _description, _contact;
  bool _leaving = false, _asking = false;
  @override
  void initState() {
    super.initState();
    final draft = ref.read(feedbackControllerProvider).draft;
    _description = TextEditingController(text: draft.description);
    _contact = TextEditingController(text: draft.contact);
  }

  @override
  void dispose() {
    _description.dispose();
    _contact.dispose();
    super.dispose();
  }

  Future<void> _leave({bool settings = false}) async {
    if (_asking || _leaving) return;
    final state = ref.read(feedbackControllerProvider);
    if (state.receipt == null && (state.draft.dirty || state.busy)) {
      _asking = true;
      final s = context.l10n;
      final discard = await showAppDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          scrollable: true,
          title: Text(s.feedbackDiscardTitle),
          content: Text(
            state.uncertain || state.submitting
                ? s.feedbackDiscardUnknown
                : s.feedbackDiscardBody,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(s.feedbackKeep),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(s.feedbackDiscard),
            ),
          ],
        ),
      );
      _asking = false;
      if (!mounted || discard != true) return;
    }
    ref.read(feedbackControllerProvider.notifier).discard();
    setState(() => _leaving = true);
    await WidgetsBinding.instance.endOfFrame;
    if (!mounted) return;
    final router = GoRouter.maybeOf(context);
    if (settings && router != null) {
      router.go('/settings');
    } else if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    } else if (router != null) {
      router.go('/settings');
    } else {
      setState(() => _leaving = false);
      _description.clear();
      _contact.clear();
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(feedbackControllerProvider);
    final controller = ref.read(feedbackControllerProvider.notifier);
    final draft = state.draft, s = context.l10n;
    final failed = state.failure != null;
    final gap = failed ? 12.0 : 16.0;
    return PopScope(
      canPop:
          _leaving || (!draft.dirty && !state.busy) || state.receipt != null,
      onPopInvokedWithResult: (popped, _) {
        if (!popped) _leave();
      },
      child: InformationScaffold(
        title: s.feedbackTitle,
        subtitle: state.receipt == null ? s.feedbackSubtitle : null,
        gap: state.receipt != null ? 28 : gap,
        onBack: () => _leave(),
        children: state.receipt != null
            ? [
                FeedbackSuccessCard(draft: draft),
                FilledButton(
                  key: const ValueKey('feedback-done'),
                  style: FilledButton.styleFrom(
                    textStyle: const TextStyle(
                      fontFamily: 'Noto Sans SC',
                      fontSize: 14,
                      height: 20 / 14,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  onPressed: () => _leave(settings: true),
                  child: Text(s.feedbackDone),
                ),
              ]
            : [
                FeedbackCategoryControl(
                  value: draft.category,
                  onChanged: state.editable
                      ? (value) =>
                            controller.update(draft.copyWith(category: value))
                      : null,
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    FeedbackFieldLabel(s.feedbackDescription),
                    const SizedBox(height: 12),
                    AppSurface.frosted(
                      key: const ValueKey('feedback-description-panel'),
                      child: SizedBox(
                        height: failed ? 116 : 140,
                        child: Stack(
                          children: [
                            Positioned.fill(
                              bottom: 32,
                              child: Semantics(
                                label: s.feedbackDescription,
                                child: TextField(
                                  key: const ValueKey('feedback-description'),
                                  controller: _description,
                                  readOnly: !state.editable,
                                  minLines: null,
                                  maxLines: null,
                                  expands: true,
                                  textAlignVertical: TextAlignVertical.top,
                                  inputFormatters: [
                                    FeedbackLengthFormatter(1000),
                                  ],
                                  style: const TextStyle(
                                    fontSize: 13,
                                    height: 22 / 13,
                                  ),
                                  onChanged: (v) => controller.update(
                                    draft.copyWith(description: v),
                                  ),
                                  decoration: feedbackInputDecoration(
                                    context,
                                    s.feedbackDescription,
                                    hint: s.feedbackDescriptionHint,
                                  ),
                                ),
                              ),
                            ),
                            Positioned(
                              right: 42,
                              bottom: 12,
                              child: Text(
                                s.feedbackCounter(
                                  '${draft.description.runes.length}',
                                ),
                                style: TextStyle(
                                  fontSize: 10.5,
                                  height: 15 / 10.5,
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSurfaceVariant,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                AppSurface.frosted(
                  key: const ValueKey('feedback-attachment-panel'),
                  child: Column(
                    children: [
                      SettingsRow(
                        title: s.feedbackAttachments,
                        subtitle: s.feedbackAttachmentsHint,
                        leading: const SettingsIcon(
                          glyph: AppGlyph.imagePlus,
                          tone: AppIconTone.sky,
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              s.feedbackAttachmentsCount(
                                '${draft.attachments.length}',
                              ),
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                            const SizedBox(width: 12),
                            AppGlyphIcon(
                              AppGlyph.chevronRight,
                              size: 16,
                              color:
                                  Theme.of(context).brightness ==
                                      Brightness.light
                                  ? const Color(0xFFA7ADB7)
                                  : Theme.of(context)
                                        .colorScheme
                                        .onSurfaceVariant,
                            ),
                          ],
                        ),
                        onTap: state.editable && draft.attachments.length < 3
                            ? controller.pickAttachments
                            : null,
                      ),
                      if (draft.attachments.isNotEmpty)
                        FeedbackAttachments(
                          draft: draft,
                          onRemove: state.editable
                              ? controller.removeAttachment
                              : null,
                        ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    FeedbackFieldLabel(s.feedbackContact),
                    const SizedBox(height: 12),
                    AppSurface.frosted(
                      key: const ValueKey('feedback-contact-panel'),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 52),
                        child: Semantics(
                          label: s.feedbackContact,
                          child: TextField(
                            key: const ValueKey('feedback-contact'),
                            controller: _contact,
                            readOnly: !state.editable,
                            keyboardType: TextInputType.emailAddress,
                            autocorrect: false,
                            enableSuggestions: false,
                            inputFormatters: [FeedbackLengthFormatter(254)],
                            style: const TextStyle(
                              fontSize: 13,
                              height: 20 / 13,
                            ),
                            onChanged: (v) =>
                                controller.update(draft.copyWith(contact: v)),
                            decoration: feedbackInputDecoration(
                              context,
                              s.feedbackContact,
                              hint: s.feedbackContactHint,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                AppSurface.frosted(
                  key: const ValueKey('feedback-environment-panel'),
                  child: SettingsSwitch(
                    verticalPadding: 8,
                    title: s.feedbackEnvironment,
                    subtitle: s.feedbackEnvironmentHint,
                    leading: const SettingsIcon(
                      glyph: AppGlyph.mobile,
                      tone: AppIconTone.violet,
                    ),
                    value: draft.includeEnvironment,
                    onChanged: state.editable
                        ? (v) => controller.update(
                            draft.copyWith(includeEnvironment: v),
                          )
                        : null,
                  ),
                ),
                if (failed) FeedbackError(failure: state.failure!),
                FilledButton(
                  key: const ValueKey('feedback-submit'),
                  style: FilledButton.styleFrom(
                    textStyle: const TextStyle(
                      fontFamily: 'Noto Sans SC',
                      fontSize: 14,
                      height: 20 / 14,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  onPressed: state.canSubmit
                      ? () {
                          FocusScope.of(context).unfocus();
                          controller.submit();
                        }
                      : null,
                  child: Text(
                    state.submitting
                        ? s.feedbackSending
                        : failed
                        ? s.feedbackRetry
                        : s.feedbackSubmit,
                  ),
                ),
                if (state.busy)
                  TextButton(
                    onPressed: controller.cancel,
                    child: Text(
                      state.picking ? s.feedbackPicking : s.feedbackCancel,
                    ),
                  ),
                if (state.failure == FeedbackFailure.unavailable) ...[
                  Text(
                    s.feedbackManualHint,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  OutlinedButton(
                    onPressed: () => openSettingsLink(
                      context,
                      ref,
                      Uri.https(
                        'github.com',
                        '/$projectOwner/$projectName/issues/new',
                      ),
                    ),
                    child: Text(s.feedbackManual),
                  ),
                ],
              ],
      ),
    );
  }
}

/// Count Unicode scalar values consistently with the pure-Dart validation.
class FeedbackLengthFormatter extends TextInputFormatter {
  FeedbackLengthFormatter(this.maximum);
  final int maximum;
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) => newValue.text.runes.length <= maximum ? newValue : oldValue;
}
