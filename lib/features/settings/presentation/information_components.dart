import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_theme.dart';
import '../../../shared/theme/app_layout.dart';
import '../../../shared/widgets/app_glyph.dart';
import 'settings_row.dart';
import 'settings_sections.dart';

class InformationScaffold extends StatelessWidget {
  const InformationScaffold({
    required this.title,
    required this.children,
    this.subtitle,
    this.gap = 20,
    this.gapAfterFirst,
    this.compactHeader = false,
    this.onBack,
    super.key,
  });
  final String title;
  final String? subtitle;
  final List<Widget> children;
  final double gap;
  final double? gapAfterFirst;
  final bool compactHeader;
  final VoidCallback? onBack;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      toolbarHeight: 52,
      leading: onBack != null || Navigator.of(context).canPop()
          ? IconButton(
              tooltip: MaterialLocalizations.of(context).backButtonTooltip,
              onPressed: onBack ?? () => Navigator.of(context).maybePop(),
              icon: const AppGlyphIcon(AppGlyph.chevronLeft, size: 22),
            )
          : null,
      actions: const [BrowseHomeAction()],
    ),
    body: SafeArea(
      top: false,
      child: SingleChildScrollView(
        key: const ValueKey('information-scroll'),
        padding: EdgeInsets.fromLTRB(
          AppLayout.of(context).panelInset,
          0,
          AppLayout.of(context).panelInset,
          30,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Column(
              key: const ValueKey('information-heading'),
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 28,
                      height: 41 / 28,
                      fontWeight: FontWeight(460),
                    ),
                  ),
                ),
                if (subtitle != null) ...[
                  SizedBox(height: compactHeader ? 3 : 4),
                  Text(
                    subtitle!,
                    style: TextStyle(
                      fontSize: 13,
                      height: (compactHeader ? 19 : 20) / 13,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ],
            ),
            for (final (i, child) in children.indexed) ...[
              SizedBox(height: i == 1 ? gapAfterFirst ?? gap : gap),
              child,
            ],
          ],
        ),
      ),
    ),
  );
}

class InformationLabel extends StatelessWidget {
  const InformationLabel(this.text, {super.key});
  final String text;
  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 20),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 13,
          height: 19 / 13,
          fontWeight: const FontWeight(440),
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
      ),
    ),
  );
}

/// Dense information rows keep their measured size, expanding for larger text.
class InformationRow extends StatelessWidget {
  const InformationRow({
    required this.title,
    required this.subtitle,
    required this.glyph,
    this.tone = AppIconTone.accent,
    this.value,
    this.onTap,
    this.external = false,
    this.height = 56,
    this.small = false,
    super.key,
  });
  final String title, subtitle;
  final String? value;
  final AppGlyph glyph;
  final AppIconTone tone;
  final VoidCallback? onTap;
  final bool external, small;
  final double height;
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final stackValue =
        MediaQuery.textScalerOf(context).scale(14) > 18 ||
        MediaQuery.sizeOf(context).width < 360 ||
        (value?.length ?? 0) > 16;
    final titleSize = small ? 12.0 : 14.0;
    final labels = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          title,
          style: TextStyle(
            fontFamily: small ? 'Inter' : null,
            fontSize: titleSize,
            height: (small ? 15 : 20) / titleSize,
            fontWeight: small ? FontWeight.w500 : const FontWeight(440),
          ),
        ),
        if (!small) const SizedBox(height: 1),
        Text(
          subtitle,
          style: TextStyle(
            fontFamily: small ? 'Inter' : null,
            fontSize: 11,
            height: (small ? 13 : 16) / 11,
            color: colors.onSurfaceVariant,
          ),
        ),
        if (stackValue && value != null)
          Text(
            value!,
            style: TextStyle(
              fontFamily: small ? 'Inter' : null,
              fontSize: small ? 10 : 12,
              height: small ? 1.3 : 17 / 12,
              color: colors.onSurfaceVariant,
            ),
          ),
      ],
    );
    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: height),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
          child: Row(
            children: [
              SettingsIcon(glyph: glyph, tone: tone),
              SizedBox(width: small ? 10 : 12),
              Expanded(child: labels),
              if (!stackValue && value != null) ...[
                const SizedBox(width: 12),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 110),
                  child: Text(
                    value!,
                    style: TextStyle(
                      fontFamily: small ? 'Inter' : null,
                      fontSize: small ? 10 : 12,
                      height: small ? 1.2 : 17 / 12,
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
              if (onTap != null && !small) ...[
                const SizedBox(width: 12),
                AppGlyphIcon(
                  external ? AppGlyph.externalLink : AppGlyph.chevronRight,
                  size: external ? 15 : 18,
                  color: AppColors.commentMutedIconFor(colors.brightness),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
