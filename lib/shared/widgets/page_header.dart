import 'package:material_ui/material_ui.dart';

import '../theme/app_layout.dart';
import '../theme/app_press.dart';
import '../theme/collection_style.dart';
import 'app_glyph.dart';

class PageHeader extends StatelessWidget {
  const PageHeader({
    required this.title,
    this.subtitle,
    this.trailing,
    super.key,
  });

  final String title;
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppLayout.of(context).pageInset,
        14,
        AppLayout.of(context).gap,
        12,
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    title,
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    subtitle!,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ],
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

enum MessagePlacement { page, section, inline, footer }

/// Use page for an empty viewport, section for a module and inline for
/// feedback alongside content that is still usable.
class PageMessage extends StatelessWidget {
  const PageMessage({
    required this.title,
    this.message,
    this.action,
    this.glyph,
    this.placement = MessagePlacement.page,
    this.foregroundColor,
    super.key,
  });

  final String title;
  final String? message;
  final Widget? action;
  final AppGlyph? glyph;
  final MessagePlacement placement;
  final Color? foregroundColor;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final muted = foregroundColor ?? colors.onSurfaceVariant;
    final large = MediaQuery.textScalerOf(context).scale(14) > 21;
    final page = placement == MessagePlacement.page;
    final mark =
        glyph ?? (action == null ? AppGlyph.infoOutline : AppGlyph.circleAlert);
    final primary = page && foregroundColor == null;
    final labelStyle = Theme.of(context).textTheme.labelLarge!.copyWith(
      fontSize: page || placement == MessagePlacement.section ? 14 : 12,
      height: 1.45,
      fontWeight: FontWeight.w600,
    );
    final button = action is! TextButton
        ? action
        : TextButtonTheme(
            data: TextButtonThemeData(
              style: primary
                  ? CollectionStyle.button(
                      context,
                      size: 14,
                    ).copyWith(textStyle: WidgetStatePropertyAll(labelStyle))
                  : TextButton.styleFrom(
                      minimumSize: const Size(48, 48),
                      foregroundColor: foregroundColor ?? colors.primary,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 6,
                      ),
                      textStyle: labelStyle,
                    ).withoutPressOverlay(),
            ),
            child: primary ? SizedBox(width: 220, child: action) : action!,
          );
    if (placement == MessagePlacement.inline) {
      final label = Row(
        children: [
          AppGlyphIcon(mark, size: 16, color: muted),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              [title, ?message].join('\n'),
              style: TextStyle(fontSize: 11, height: 17 / 11, color: muted),
            ),
          ),
        ],
      );
      return Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        constraints: const BoxConstraints(minHeight: 52),
        padding: EdgeInsets.symmetric(
          horizontal: 12,
          vertical: large || button == null ? 8 : 2,
        ),
        decoration: BoxDecoration(
          color: CollectionStyle.panel(context),
          borderRadius: BorderRadius.circular(10),
        ),
        child: large
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisSize: MainAxisSize.min,
                children: [label, ?button],
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(flex: 3, child: label),
                  if (button != null) ...[
                    const SizedBox(width: 8),
                    Flexible(flex: 2, child: button),
                  ],
                ],
              ),
      );
    }
    if (placement == MessagePlacement.footer) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        child: Wrap(
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 6,
          children: [
            Text(
              [title, ?message].join('\n'),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 11,
                height: 1.5,
                color: mark == AppGlyph.circleAlert ? colors.error : muted,
              ),
            ),
            ?button,
          ],
        ),
      );
    }
    final icon = AppGlyphIcon(mark, size: 28, color: muted);
    final content = Padding(
      padding: EdgeInsets.symmetric(
        horizontal: !page || large ? 16 : 32,
        vertical: 16,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (primary)
            Container(
              width: 64,
              height: 64,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: CollectionStyle.raised(context),
                shape: BoxShape.circle,
              ),
              child: icon,
            )
          else
            icon,
          SizedBox(height: page ? 12 : 10),
          Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: page ? 18 : 12,
              height: page ? 26 / 18 : 17 / 12,
              fontWeight: page ? FontWeight.w700 : FontWeight.w400,
              color: page ? foregroundColor ?? colors.onSurface : muted,
            ),
          ),
          if (message != null) ...[
            SizedBox(height: page ? 12 : 6),
            Text(
              message!,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 10, height: 1.6, color: muted),
            ),
          ],
          if (button != null) ...[SizedBox(height: page ? 12 : 4), button],
        ],
      ),
    );
    return Center(
      child: page
          ? SingleChildScrollView(primary: false, child: content)
          : content,
    );
  }
}
