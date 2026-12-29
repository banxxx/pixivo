import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_theme.dart';
import '../theme/collection_style.dart';

/// Y1 empty states share layout and retain scrolling at large text sizes.
class ConnectionEmptyState extends StatelessWidget {
  const ConnectionEmptyState({
    required this.icon,
    required this.title,
    required this.message,
    required this.primaryLabel,
    required this.secondaryLabel,
    required this.onPrimary,
    required this.onSecondary,
    this.busy = false,
    this.titleLineHeight = 1.3,
    this.showSecondary = true,
    this.titleWeight = FontWeight.w700,
    this.horizontalPadding = 32,
    this.primaryKey,
    required this.keyPrefix,
    super.key,
  });

  final Widget icon;
  final String title, message, primaryLabel, secondaryLabel, keyPrefix;
  final VoidCallback? onPrimary, onSecondary;
  final bool busy;
  final double titleLineHeight;
  final bool showSecondary;
  final FontWeight titleWeight;
  final double horizontalPadding;
  final Key? primaryKey;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final actions = AppActionColors.of(context);
    final large = MediaQuery.textScalerOf(context).scale(14) > 21;
    return Center(
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: large && horizontalPadding > 12 ? 12 : horizontalPadding,
          vertical: 16,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              key: ValueKey('$keyPrefix-icon'),
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: CollectionStyle.raised(context),
                shape: BoxShape.circle,
              ),
              child: IconTheme(
                data: IconThemeData(color: colors.onSurfaceVariant, size: 28),
                child: Center(child: icon),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              title,
              key: ValueKey('$keyPrefix-title'),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 18,
                height: titleLineHeight,
                fontWeight: titleWeight,
                color: colors.onSurface,
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: Text(
                message,
                key: ValueKey('$keyPrefix-body'),
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 10,
                  height: 1.6,
                  color: colors.onSurfaceVariant,
                ),
              ),
            ),
            const SizedBox(height: 12),
            Opacity(
              opacity: !busy && onPrimary == null ? .45 : 1,
              child: SizedBox(
                width: 220,
                child: FilledButton(
                  key: primaryKey ?? ValueKey('$keyPrefix-primary'),
                  style: CollectionStyle.button(context, size: 14).copyWith(
                    backgroundColor: WidgetStatePropertyAll(actions.fill),
                    foregroundColor: WidgetStatePropertyAll(actions.onFill),
                  ),
                  onPressed: busy ? null : onPrimary,
                  child: busy
                      ? SizedBox.square(
                          dimension: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: actions.onFill,
                          ),
                        )
                      : Text(primaryLabel, textAlign: TextAlign.center),
                ),
              ),
            ),
            if (showSecondary) ...[
              const SizedBox(height: 12),
              SizedBox(
                width: 220,
                child: FilledButton.tonal(
                  key: ValueKey('$keyPrefix-secondary'),
                  style: CollectionStyle.button(
                    context,
                    size: 14,
                    secondary: true,
                  ),
                  onPressed: onSecondary,
                  child: Text(secondaryLabel, textAlign: TextAlign.center),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
