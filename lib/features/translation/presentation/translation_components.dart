import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/theme/app_press.dart';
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
    return TextButton(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        minimumSize: const Size(48, 48),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        foregroundColor: primary
            ? colors.onPrimary
            : accent
            ? colors.primary
            : colors.onSurface,
        backgroundColor: primary
            ? colors.primary
            : accent
            ? colors.primary.withValues(alpha: .08)
            : colors.brightness == Brightness.light
            ? const Color(0xFFF6F7F9)
            : colors.surfaceContainer,
        textStyle: Theme.of(context).textTheme.bodyMedium!
            .copyWith(fontSize: 14, height: 20 / 14),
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
                size: 16,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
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
    final colors = Theme.of(context).colorScheme;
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
          decoration: InputDecoration(
            hintText: hint,
            filled: true,
            fillColor: colors.brightness == Brightness.light
                ? const Color(0xFFF6F7F9)
                : colors.surfaceContainer,
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 14,
            ),
            suffixIcon: suffix,
            suffixIconConstraints: const BoxConstraints(
              minHeight: 48,
              minWidth: 48,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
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
    return Padding(
      padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
      child: SizedBox(
        key: const ValueKey('translation-sheet'),
        height: math.min(height, available),
        child: AppFrostedModalSurface(
          sheet: true,
          child: Column(
            children: [
              SizedBox(
                height: 20,
                child: Padding(
                  padding: const EdgeInsets.only(top: 12, bottom: 4),
                  child: Center(
                    child: Container(
                      width: 36,
                      height: 4,
                      decoration: BoxDecoration(
                        color: colors.onSurfaceVariant.withValues(alpha: .5),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                ),
              ),
              Padding(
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
                              style: const TextStyle(
                                fontSize: 24,
                                height: 35 / 24,
                              ),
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
                      IconButton(
                        tooltip: context.l10n.translationClose,
                        onPressed: onClose,
                        padding: const EdgeInsets.all(6),
                        icon: Container(
                          width: 36,
                          height: 36,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: colors.brightness == Brightness.light
                                ? const LinearGradient(
                                    colors: [
                                      Color(0xADFFFFFF),
                                      Color(0x61F8FAFD),
                                    ],
                                    begin: Alignment(-.57, -.82),
                                    end: Alignment(.57, .82),
                                  )
                                : null,
                            border: Border.all(
                              color: colors.brightness == Brightness.light
                                  ? const Color(0xE6FFFFFF)
                                  : colors.outlineVariant,
                              width: .75,
                            ),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0x17232D41),
                                offset: Offset(0, 2),
                                blurRadius: 6,
                              ),
                            ],
                          ),
                          child: AppGlyphIcon(
                            AppGlyph.close,
                            size: 18,
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: children,
                  ),
                ),
              ),
              if (footer != null)
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    20,
                    12,
                    20,
                    math.max(media.padding.bottom - 2, 16),
                  ),
                  child: SizedBox(width: double.infinity, child: footer!),
                )
              else
                SizedBox(height: math.max(media.padding.bottom, 16)),
            ],
          ),
        ),
      ),
    );
  }
}
