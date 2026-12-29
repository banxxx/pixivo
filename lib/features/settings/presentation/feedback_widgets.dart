import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../app/theme/app_theme.dart';
import '../../../shared/theme/app_icon_palette.dart';
import '../../../shared/theme/app_press.dart';
import '../../../shared/widgets/app_frosted_modal_surface.dart';
import '../../../shared/widgets/app_glyph.dart';
import '../../../shared/widgets/app_sheet_close_button.dart';
import '../../../shared/widgets/app_surface.dart';
import '../domain/feedback.dart';

String feedbackCategoryLabel(BuildContext context, FeedbackCategory category) =>
    switch (category) {
      FeedbackCategory.problem => context.l10n.feedbackProblem,
      FeedbackCategory.suggestion => context.l10n.feedbackSuggestion,
      FeedbackCategory.other => context.l10n.feedbackOther,
    };

class FeedbackFieldLabel extends StatelessWidget {
  const FeedbackFieldLabel(this.label, {super.key});
  final String label;
  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: Text(
      label,
      style: TextStyle(
        fontSize: 13,
        height: 19 / 13,
        fontWeight: const FontWeight(440),
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      ),
    ),
  );
}

InputDecoration feedbackInputDecoration(
  BuildContext context,
  String label, {
  String? hint,
}) => InputDecoration(
  hintText: hint,
  semanticCounterText: label,
  hintStyle: TextStyle(
    fontSize: 13,
    color: Theme.of(context).colorScheme.onSurfaceVariant,
  ),
  contentPadding: const EdgeInsets.all(16),
  isDense: true,
  filled: false,
  border: InputBorder.none,
  enabledBorder: InputBorder.none,
  focusedBorder: InputBorder.none,
  disabledBorder: InputBorder.none,
);

/// Include the character counter inside the field's focus outline.
class FeedbackInputPanel extends StatelessWidget {
  const FeedbackInputPanel({
    required this.editable,
    required this.child,
    super.key,
  });
  final bool editable;
  final Widget child;
  @override
  Widget build(BuildContext context) => Focus(
    canRequestFocus: false,
    child: Builder(
      builder: (context) {
        final dark = Theme.of(context).brightness == Brightness.dark;
        final focused = Focus.of(context).hasFocus && editable;
        return AppSurface.frosted(
          fill: dark ? const Color(0xE62B3340) : null,
          edge: focused
              ? BorderSide(
                  color: AppActionColors.of(context).onSoft,
                  width: 1.5,
                )
              : dark
              ? const BorderSide(color: AppColors.commentInputDarkEdge)
              : null,
          showBorder: dark || focused,
          child: child,
        );
      },
    ),
  );
}

class FeedbackCategoryControl extends StatelessWidget {
  const FeedbackCategoryControl({
    required this.value,
    this.onChanged,
    super.key,
  });
  final FeedbackCategory value;
  final ValueChanged<FeedbackCategory>? onChanged;
  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    final accent = AppActionColors.of(context);
    final dark = c.brightness == Brightness.dark;
    return Column(
      key: const ValueKey('feedback-category'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FeedbackFieldLabel(context.l10n.feedbackType),
        const SizedBox(height: 6),
        LayoutBuilder(
          builder: (context, constraints) {
            // Only stretch the painted surfaces when wrapping is possible.
            final wrap =
                MediaQuery.textScalerOf(context).scale(12) * 4 + 8 >
                (constraints.maxWidth - 16) / 3;
            final row = Row(
              crossAxisAlignment: wrap
                  ? CrossAxisAlignment.stretch
                  : CrossAxisAlignment.center,
              children: [
                for (final category in FeedbackCategory.values) ...[
                  if (category.index > 0) const SizedBox(width: 8),
                  Expanded(
                    child: Semantics(
                      selected: category == value,
                      inMutuallyExclusiveGroup: true,
                      child: TextButton(
                        key: ValueKey('feedback-category-${category.name}'),
                        style: TextButton.styleFrom(
                          minimumSize: const Size(0, 36),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 4,
                            vertical: 8,
                          ),
                          tapTargetSize: MaterialTapTargetSize.padded,
                          side: dark && category == value
                              ? BorderSide(
                                  color: accent.onSoft == AppColors.darkAccent
                                      ? const Color(0xFF6E91CC)
                                      : accent.onSoft,
                                )
                              : BorderSide.none,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          backgroundColor: category == value
                              ? accent.soft
                              : c.brightness == Brightness.light
                              ? const Color(0xFFF3F5F8)
                              : c.surfaceContainerLow,
                          foregroundColor: category == value
                              ? accent.onSoft
                              : c.onSurfaceVariant,
                          textStyle: const TextStyle(
                            fontFamily: 'Noto Sans SC',
                            fontSize: 12,
                            height: 17 / 12,
                            fontWeight: FontWeight(440),
                          ),
                        ).withoutPressOverlay(),
                        onPressed: onChanged == null
                            ? null
                            : () => onChanged!(category),
                        child: Text(
                          feedbackCategoryLabel(context, category),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            );
            return wrap ? IntrinsicHeight(child: row) : row;
          },
        ),
      ],
    );
  }
}

class FeedbackSampleSheet extends StatelessWidget {
  const FeedbackSampleSheet({
    required this.samples,
    required this.selected,
    super.key,
  });
  final List<String> samples;
  final Set<String> selected;

  @override
  Widget build(BuildContext context) {
    final s = context.l10n, colors = Theme.of(context).colorScheme;
    void close([String? sample]) {
      if (ModalRoute.of(context)?.isCurrent == true) {
        Navigator.pop(context, sample);
      }
    }

    return AppFrostedModalSurface(
      elevatedFrost: true,
      sheet: true,
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      s.feedbackDemoChoose,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  AppSheetCloseButton(
                    elevatedFrost: true,
                    onPressed: () => close(),
                    tooltip: MaterialLocalizations.of(context)
                        .closeButtonTooltip,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  for (final (i, asset) in samples.indexed) ...[
                    if (i > 0) const SizedBox(width: 10),
                    Expanded(
                      child: Semantics(
                        label: s.feedbackDemoSample('${i + 1}'),
                        selected: selected.contains(asset),
                        button: true,
                        enabled: !selected.contains(asset),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(14),
                          child: AspectRatio(
                            aspectRatio: .82,
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                Image.asset(
                                  asset,
                                  fit: BoxFit.cover,
                                  excludeFromSemantics: true,
                                ),
                                if (selected.contains(asset))
                                  ColoredBox(
                                    color: Colors.black45,
                                    child: Center(
                                      child: CircleAvatar(
                                        radius: 15,
                                        backgroundColor: colors.primary,
                                        child: AppGlyphIcon(
                                          AppGlyph.feedbackCheck,
                                          size: 18,
                                          color: colors.onPrimary,
                                        ),
                                      ),
                                    ),
                                  ),
                                Material(
                                  color: Colors.transparent,
                                  child: InkWell(
                                    key: ValueKey('feedback-sample-$i'),
                                    onTap: selected.contains(asset)
                                        ? null
                                        : () => close(asset),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class FeedbackAttachments extends StatelessWidget {
  const FeedbackAttachments({required this.draft, this.onRemove, super.key});
  final FeedbackDraft draft;
  final ValueChanged<String>? onRemove;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
    child: Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (var i = 0; i < draft.attachments.length; i++)
          SizedBox(
            width: 92,
            child: Column(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Image.memory(
                    draft.attachments[i].bytes,
                    width: 80,
                    height: 64,
                    fit: BoxFit.cover,
                    semanticLabel: context.l10n.feedbackAttachmentLabel(
                      '${i + 1}',
                    ),
                    errorBuilder: (_, _, _) => const SizedBox(
                      width: 80,
                      height: 64,
                      child: Center(child: AppGlyphIcon(AppGlyph.image)),
                    ),
                  ),
                ),
                IconButton(
                  tooltip: context.l10n.feedbackAttachmentRemove('${i + 1}'),
                  onPressed: onRemove == null
                      ? null
                      : () => onRemove!(draft.attachments[i].id),
                  icon: const AppGlyphIcon(AppGlyph.close),
                ),
              ],
            ),
          ),
      ],
    ),
  );
}

class FeedbackError extends StatelessWidget {
  const FeedbackError({required this.failure, this.demo = false, super.key});
  final bool demo;
  final FeedbackFailure failure;
  @override
  Widget build(BuildContext context) {
    final s = context.l10n;
    final message = switch (failure) {
      FeedbackFailure.unavailable => s.feedbackUnavailable,
      FeedbackFailure.invalid => s.feedbackInvalid,
      FeedbackFailure.attachmentUnavailable => s.feedbackAttachmentUnavailable,
      FeedbackFailure.attachmentInvalid => s.feedbackAttachmentInvalid,
      FeedbackFailure.environmentUnavailable =>
        s.feedbackEnvironmentUnavailable,
      FeedbackFailure.rejected =>
        demo ? s.feedbackDemoRejected : s.feedbackRejected,
      FeedbackFailure.canceled =>
        demo ? s.feedbackDemoCanceled : s.feedbackCanceled,
      FeedbackFailure.unknown => s.feedbackUnknown,
    };
    final c = Theme.of(context).colorScheme;
    final color = c.brightness == Brightness.light
        ? const Color(0xFFC92A2A)
        : const Color(0xFFFF9AA1);
    return Semantics(
      liveRegion: true,
      child: Padding(
        key: const ValueKey('feedback-error'),
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 1),
              child: AppGlyphIcon(AppGlyph.circleAlert, size: 16, color: color),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                message,
                style: TextStyle(fontSize: 12, height: 1.5, color: color),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class FeedbackSuccessCard extends StatelessWidget {
  const FeedbackSuccessCard({
    required this.draft,
    this.demo = false,
    super.key,
  });
  final bool demo;
  final FeedbackDraft draft;
  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme, s = context.l10n;
    final green = AppIconPalette.of(context).tones[AppIconTone.green]!;
    return AppSurface.frosted(
      key: const ValueKey('feedback-receipt'),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 30),
        child: Column(
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: green.background,
                borderRadius: BorderRadius.circular(22),
              ),
              alignment: Alignment.center,
              child: AppGlyphIcon(
                AppGlyph.feedbackCheck,
                size: 30,
                color: green.foreground,
              ),
            ),
            const SizedBox(height: 18),
            Text(
              demo ? s.feedbackDemoSuccess : s.feedbackSuccess,
              style: const TextStyle(
                fontSize: 22,
                height: 32 / 22,
                fontWeight: FontWeight(460),
              ),
            ),
            const SizedBox(height: 18),
            Text(
              demo ? s.feedbackDemoThanks : s.feedbackThanks,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                height: 22 / 13,
                color: c.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 18),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: c.brightness == Brightness.light
                    ? const Color(0xFFF5F7FA)
                    : c.surfaceContainerLow,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    s.feedbackReceiptType(
                      feedbackCategoryLabel(context, draft.category),
                    ),
                    style: TextStyle(
                      fontSize: 12,
                      height: 17 / 12,
                      color: c.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    draft.description.trim().split('\n').first,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14,
                      height: 20 / 14,
                      fontWeight: FontWeight(440),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
