import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../app/theme/app_theme.dart';
import '../../../core/config/demo_interactions.dart';
import '../../../shared/theme/settings_theme.dart';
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

class FeedbackPage extends StatelessWidget {
  const FeedbackPage({super.key});
  @override
  Widget build(BuildContext context) =>
      const SettingsTheme.information(child: _FeedbackPageBody());
}

class _FeedbackPageBody extends ConsumerStatefulWidget {
  const _FeedbackPageBody();
  @override
  ConsumerState<_FeedbackPageBody> createState() => _FeedbackPageState();
}

class _FeedbackPageState extends ConsumerState<_FeedbackPageBody> {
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

  bool get _active => mounted && ModalRoute.of(context)?.isCurrent == true;

  bool _matches(FeedbackController controller, Object session) =>
      mounted &&
      identical(controller, ref.read(feedbackControllerProvider.notifier)) &&
      identical(session, controller.session);

  void _syncText(TextEditingController controller, String text) {
    if (controller.text == text) return;
    controller.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }

  Future<void> _pick(
    FeedbackController controller,
    Object session,
    FeedbackState state,
  ) async {
    if (!ref.read(demoInteractionsProvider)) {
      return controller.pickAttachments();
    }
    FocusScope.of(context).unfocus();
    final catalog = ref.read(feedbackSamplePickersProvider);
    final selection = await showAppBottomSheet<String>(
      context: context,
      showDragHandle: false,
      backgroundColor: Colors.transparent,
      builder: (_) => FeedbackSampleSheet(
        samples: catalog.keys.toList(),
        selected: state.draft.attachments.map((a) => a.id).toSet(),
      ),
    );
    if (selection == null ||
        !_active ||
        _asking ||
        _leaving ||
        !_matches(controller, session) ||
        !identical(state, ref.read(feedbackControllerProvider)) ||
        !identical(catalog, ref.read(feedbackSamplePickersProvider))) {
      return;
    }
    await controller.pickAttachments(sample: selection);
  }

  Future<void> _leave({bool settings = false}) async {
    if (!_active || _asking || _leaving) return;
    final controller = ref.read(feedbackControllerProvider.notifier);
    final session = controller.session;
    final state = ref.read(feedbackControllerProvider);
    if (state.receipt == null && (state.draft.dirty || state.busy)) {
      _asking = true;
      FocusScope.of(context).unfocus();
      final s = context.l10n;
      final discard = await showAppDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          backgroundColor: Theme.of(context).colorScheme.surfaceContainerLow,
          scrollable: true,
          title: Text(s.feedbackDiscardTitle),
          content: Text(
            state.uncertain ||
                    (state.submitting && !ref.read(demoInteractionsProvider))
                ? s.feedbackDiscardUnknown
                : s.feedbackDiscardBody,
          ),
          actions: [
            TextButton(
              onPressed: () {
                if (ModalRoute.of(context)?.isCurrent == true) {
                  Navigator.pop(context, false);
                }
              },
              child: Text(s.feedbackKeep),
            ),
            TextButton(
              style: TextButton.styleFrom(
                foregroundColor: Theme.of(context).colorScheme.error,
              ),
              onPressed: () {
                if (ModalRoute.of(context)?.isCurrent == true) {
                  Navigator.pop(context, true);
                }
              },
              child: Text(s.feedbackDiscard),
            ),
          ],
        ),
      );
      _asking = false;
      if (!_active ||
          !_matches(controller, session) ||
          discard != true ||
          !identical(state, ref.read(feedbackControllerProvider))) {
        return;
      }
    }
    setState(() => _leaving = true);
    await WidgetsBinding.instance.endOfFrame;
    if (!mounted) return;
    if (!_active ||
        !_matches(controller, session) ||
        !identical(state, ref.read(feedbackControllerProvider))) {
      setState(() => _leaving = false);
      return;
    }
    controller.discard();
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
    ref.listen(feedbackControllerProvider, (_, next) {
      _syncText(_description, next.draft.description);
      _syncText(_contact, next.draft.contact);
    });
    final state = ref.watch(feedbackControllerProvider);
    final controller = ref.read(feedbackControllerProvider.notifier);
    final session = controller.session;
    void apply(void Function() action) {
      if (_active && !_asking && !_leaving && _matches(controller, session)) {
        action();
      }
    }

    final demo = ref.watch(demoInteractionsProvider);
    final draft = state.draft, s = context.l10n;
    final failed = state.failure != null;
    final gap = failed ? 12.0 : 16.0;
    final textScale = MediaQuery.textScalerOf(context);
    final counterSpace = 17 + textScale.scale(15);
    final inputSpace = math.max(
      failed ? 84.0 : 108.0,
      32 + 2 * textScale.scale(22),
    );
    return PopScope(
      canPop:
          _leaving || (!draft.dirty && !state.busy) || state.receipt != null,
      onPopInvokedWithResult: (popped, _) {
        if (popped) {
          if (_matches(controller, session)) controller.discard();
        } else {
          _leave();
        }
      },
      child: InformationScaffold(
        title: s.feedbackTitle,
        subtitle: state.receipt != null
            ? null
            : demo
            ? s.feedbackDemoIntro
            : s.feedbackSubtitle,
        gap: state.receipt != null ? 28 : gap,
        // The lower six pixels of the category tap target sit in this gap.
        gapAfterFirst: state.receipt == null ? gap - 6 : null,
        onBack: () => apply(_leave),
        children: state.receipt != null
            ? [
                FeedbackSuccessCard(draft: draft, demo: demo),
                FilledButton(
                  key: const ValueKey('feedback-done'),
                  style: FilledButton.styleFrom(
                    textStyle: const TextStyle(
                      fontFamily: 'Noto Sans SC',
                      fontSize: 14,
                      height: 20 / 14,
                      fontWeight: FontWeight(440),
                    ),
                  ),
                  onPressed: () => apply(() => _leave(settings: true)),
                  child: Text(s.feedbackDone),
                ),
              ]
            : [
                FeedbackCategoryControl(
                  value: draft.category,
                  onChanged: state.editable
                      ? (value) => apply(
                          () => controller.update(
                            draft.copyWith(category: value),
                          ),
                        )
                      : null,
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    FeedbackFieldLabel(s.feedbackDescription),
                    const SizedBox(height: 12),
                    FeedbackInputPanel(
                      editable: state.editable,
                      key: const ValueKey('feedback-description-panel'),
                      child: SizedBox(
                        height: inputSpace + counterSpace,
                        child: Stack(
                          children: [
                            Positioned.fill(
                              bottom: counterSpace,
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
                                  onChanged: (v) => apply(
                                    () => controller.update(
                                      draft.copyWith(description: v),
                                    ),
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
                        overview: true,
                        verticalPadding: 11.5,
                        title: s.feedbackAttachments,
                        subtitle: demo
                            ? s.feedbackDemoAttachments
                            : s.feedbackAttachmentsHint,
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
                              color: AppColors.commentMutedIconFor(
                                Theme.of(context).brightness,
                              ),
                            ),
                          ],
                        ),
                        onTap: state.editable && draft.attachments.length < 3
                            ? () =>
                                  apply(() => _pick(controller, session, state))
                            : null,
                      ),
                      if (draft.attachments.isNotEmpty)
                        FeedbackAttachments(
                          draft: draft,
                          onRemove: state.editable
                              ? (id) =>
                                    apply(() => controller.removeAttachment(id))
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
                    FeedbackInputPanel(
                      editable: state.editable,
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
                            onChanged: (v) => apply(
                              () =>
                                  controller.update(draft.copyWith(contact: v)),
                            ),
                            decoration: feedbackInputDecoration(
                              context,
                              s.feedbackContact,
                              hint: demo
                                  ? s.feedbackDemoContact
                                  : s.feedbackContactHint,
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
                    overview: true,
                    inactiveBorder:
                        Theme.of(context).brightness == Brightness.dark
                        ? AppColors.commentInputDarkEdge
                        : null,
                    verticalPadding: 8,
                    title: s.feedbackEnvironment,
                    subtitle: demo
                        ? s.feedbackDemoEnvironment
                        : s.feedbackEnvironmentHint,
                    leading: const SettingsIcon(
                      glyph: AppGlyph.mobile,
                      tone: AppIconTone.violet,
                    ),
                    value: draft.includeEnvironment,
                    onChanged: state.editable
                        ? (v) => apply(
                            () => controller.update(
                              draft.copyWith(includeEnvironment: v),
                            ),
                          )
                        : null,
                  ),
                ),
                if (failed) FeedbackError(failure: state.failure!, demo: demo),
                FilledButton(
                  key: const ValueKey('feedback-submit'),
                  style: FilledButton.styleFrom(
                    textStyle: const TextStyle(
                      fontFamily: 'Noto Sans SC',
                      fontSize: 14,
                      height: 20 / 14,
                      fontWeight: FontWeight(440),
                    ),
                  ),
                  onPressed: state.canSubmit
                      ? () => apply(() {
                          FocusScope.of(context).unfocus();
                          controller.submit();
                        })
                      : null,
                  child: Text(
                    state.submitting
                        ? (demo ? s.feedbackDemoSending : s.feedbackSending)
                        : failed
                        ? (demo ? s.feedbackDemoRetry : s.feedbackRetry)
                        : (demo ? s.feedbackDemoSubmit : s.feedbackSubmit),
                  ),
                ),
                if (state.busy)
                  TextButton(
                    onPressed: () => apply(controller.cancel),
                    child: Text(
                      state.picking ? s.feedbackPicking : s.feedbackCancel,
                    ),
                  ),
                if (!demo && state.failure == FeedbackFailure.unavailable) ...[
                  Text(
                    s.feedbackManualHint,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppActionColors.of(context).onSoft,
                    ),
                    onPressed: () => apply(
                      () => openSettingsLink(
                        context,
                        ref,
                        Uri.https(
                          'github.com',
                          '/$projectOwner/$projectName/issues/new',
                        ),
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
