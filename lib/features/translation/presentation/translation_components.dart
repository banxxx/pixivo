import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../app/theme/app_theme.dart';
import '../../../shared/theme/app_press.dart';
import '../../../shared/theme/collection_style.dart';
import '../../../shared/theme/settings_theme.dart';
import '../../../shared/widgets/app_sheet_close_button.dart';
import '../../../shared/widgets/app_frosted_modal_surface.dart';
import '../../../shared/widgets/app_glyph.dart';
import '../domain/translation_configuration.dart';

String protocolLabel(TranslationProtocol protocol) => switch (protocol) {
  TranslationProtocol.chatCompletions => 'OpenAI · Chat Completions',
  TranslationProtocol.responses => 'OpenAI Responses',
  TranslationProtocol.anthropic => 'Anthropic Messages',
  TranslationProtocol.gemini => 'Google Gemini',
};
String translationFailureLabel(
  BuildContext context,
  TranslationFailure failure,
) {
  final l = context.l10n;
  return switch (failure) {
    TranslationFailure.invalid => l.translationInvalid,
    TranslationFailure.unsupported => l.translationUnsupported,
    TranslationFailure.authentication => l.translationAuthFailure,
    TranslationFailure.permission => l.translationPermission,
    TranslationFailure.modelMissing => l.translationMissing,
    TranslationFailure.rateLimited => l.translationRate,
    TranslationFailure.network => l.translationNetwork,
    TranslationFailure.timeout => l.translationTimeout,
    TranslationFailure.emptyReply => l.translationEmptyReply,
    TranslationFailure.malformed => l.translationMalformed,
    TranslationFailure.storage => l.translationStorage,
    TranslationFailure.conflict => l.translationConflict,
    TranslationFailure.unknown => l.translationUnknown,
    TranslationFailure.cancelled => l.translationCancelled,
  };
}

class TranslationNote extends StatelessWidget {
  const TranslationNote(this.text, {this.error = false, super.key});
  final String text;
  final bool error;
  @override
  Widget build(BuildContext context) => Text(
    text,
    style: TextStyle(
      fontSize: 12,
      height: 1.5,
      color: error
          ? Theme.of(context).colorScheme.error
          : Theme.of(context).colorScheme.onSurfaceVariant,
    ),
  );
}

class TranslationButton extends StatelessWidget {
  const TranslationButton(
    this.label, {
    required this.onPressed,
    this.primary = true,
    this.accent = false,
    super.key,
  });
  final String label;
  final VoidCallback? onPressed;
  final bool primary, accent;
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final actions = AppActionColors.of(context);
    return TextButton(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        minimumSize: const Size(48, 48),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        foregroundColor: primary
            ? actions.onFill
            : accent
            ? actions.onSoft
            : colors.onSurface,
        backgroundColor: primary
            ? actions.fill
            : accent
            ? actions.soft
            : CollectionStyle.panel(context),
        disabledBackgroundColor: CollectionStyle.raised(context),
        disabledForegroundColor: colors.outline,
        textStyle: Theme.of(context).textTheme.bodyMedium!.copyWith(
          fontSize: 14,
          height: 20 / 14,
          fontWeight: FontWeight.w400,
        ),
      ).withoutPressOverlay(),
      child: Text(label, textAlign: TextAlign.center),
    );
  }
}

class TranslationRow extends StatelessWidget {
  const TranslationRow(
    this.title,
    this.subtitle, {
    this.onTap,
    this.trailing,
    this.height = 72,
    this.padding = 16,
    this.verticalPadding = 8,
    super.key,
  });
  final String title, subtitle;
  final VoidCallback? onTap;
  final Widget? trailing;
  final double height, padding, verticalPadding;
  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    child: ConstrainedBox(
      constraints: BoxConstraints(minHeight: height),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: padding,
          vertical: verticalPadding,
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    style: const TextStyle(fontSize: 15, height: 23 / 15),
                  ),
                  if (subtitle.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    TranslationNote(subtitle),
                  ],
                ],
              ),
            ),
            if (trailing != null) ...[
              const SizedBox(width: 12),
              trailing!,
            ] else if (onTap != null) ...[
              const SizedBox(width: 12),
              AppGlyphIcon(
                AppGlyph.chevronRight,
                size: 20,
                color: AppColors.commentMutedIconFor(
                  Theme.of(context).brightness,
                ),
              ),
            ],
          ],
        ),
      ),
    ),
  );
}

class TranslationField extends StatelessWidget {
  const TranslationField({
    required this.label,
    required this.controller,
    this.onChanged,
    this.obscure = false,
    this.suffix,
    this.hint,
    this.enabled = true,
    this.fieldKey,
    super.key,
  });
  final String label;
  final TextEditingController controller;
  final ValueChanged<String>? onChanged;
  final bool obscure, enabled;
  final Widget? suffix;
  final String? hint;
  final Key? fieldKey;
  @override
  Widget build(BuildContext context) {
    final accent = AppActionColors.of(context).onSoft;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TranslationNote(label),
        const SizedBox(height: 6),
        TextField(
          key: fieldKey,
          controller: controller,
          onChanged: onChanged,
          enabled: enabled,
          obscureText: obscure,
          autocorrect: false,
          enableSuggestions: false,
          enableIMEPersonalizedLearning: false,
          keyboardType: TextInputType.text,
          style: const TextStyle(fontSize: 14, height: 20 / 14),
          cursorColor: accent,
          decoration: SettingsTheme.field(context).copyWith(
            hintText: hint,
            suffixIcon: suffix,
            suffixIconConstraints: const BoxConstraints(
              minHeight: 48,
              minWidth: 48,
            ),
          ),
        ),
      ],
    );
  }
}

class TranslationSheet extends StatelessWidget {
  const TranslationSheet({
    required this.title,
    required this.subtitle,
    required this.height,
    required this.children,
    required this.onClose,
    this.footer,
    super.key,
  });
  final String title, subtitle;
  final double height;
  final List<Widget> children;
  final VoidCallback? onClose;
  final Widget? footer;
  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final colors = Theme.of(context).colorScheme;
    final available =
        media.size.height - media.padding.top - media.viewInsets.bottom;
    final header = SizedBox(
      height: 20,
      child: Padding(
        padding: const EdgeInsets.only(top: 12, bottom: 4),
        child: Center(
          child: Container(
            width: 36,
            height: 4,
            decoration: BoxDecoration(
              color: AppColors.commentMutedIconFor(colors.brightness),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        ),
      ),
    );
    final heading = Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(fontSize: 24, height: 35 / 24),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 10,
                      height: 1.4,
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            AppSheetCloseButton(
              elevatedFrost: true,
              tooltip: context.l10n.translationClose,
              onPressed: onClose,
            ),
          ],
        ),
      ),
    );
    final form = Padding(
      key: const ValueKey('translation-sheet-form'),
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    );
    final bottom = footer != null
        ? Padding(
            padding: EdgeInsets.fromLTRB(
              20,
              12,
              20,
              math.max(media.padding.bottom, 16),
            ),
            child: SizedBox(width: double.infinity, child: footer!),
          )
        : SizedBox(height: math.max(media.padding.bottom, 16));
    return Padding(
      padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
      child: SizedBox(
        key: const ValueKey('translation-sheet'),
        height: math.max(0, math.min(height, available)),
        child: AppFrostedModalSurface(
          sheet: true,
          elevatedFrost: true,
          child: LayoutBuilder(
            builder: (context, constraints) {
              // Keep an editable viewport when a keyboard and enlarged heading
              // would otherwise squeeze the form out of the sheet.
              final scale = media.textScaler.scale(14) / 14;
              final scrollAll = constraints.maxHeight < 120 + 64 * scale;
              final scrollHeading = constraints.maxHeight < 240 + 110 * scale;
              // Keep the scrollable and the keyed form mounted as the keyboard
              // opens so focused fields retain their composing range and cursor.
              return Column(
                children: [
                  if (!scrollAll) header,
                  if (!scrollHeading) heading,
                  Expanded(
                    child: SingleChildScrollView(
                      child: Column(
                        children: [
                          if (scrollAll) header,
                          if (scrollHeading) heading,
                          form,
                          if (scrollAll) bottom,
                        ],
                      ),
                    ),
                  ),
                  if (!scrollAll) bottom,
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
