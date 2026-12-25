import 'package:material_ui/material_ui.dart';

import '../theme/app_press.dart';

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
    return Center(
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: horizontalPadding,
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
                color: colors.brightness == Brightness.light
                    ? const Color(0xFFEDF0F5)
                    : colors.surfaceContainerHighest,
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
            SizedBox(
              width: 220,
              child: FilledButton(
                key: primaryKey ?? ValueKey('$keyPrefix-primary'),
                style: FilledButton.styleFrom(
                  minimumSize: const Size(220, 48),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  textStyle: Theme.of(context).textTheme.labelLarge!
                      .copyWith(fontSize: 14, fontWeight: FontWeight.w600),
                ),
                onPressed: busy ? null : onPrimary,
                child: busy
                    ? const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(primaryLabel, textAlign: TextAlign.center),
              ),
            ),
            if (showSecondary) ...[
              const SizedBox(height: 12),
              SizedBox(
                width: 220,
                child: FilledButton.tonal(
                  key: ValueKey('$keyPrefix-secondary'),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(220, 48),
                    backgroundColor: colors.brightness == Brightness.light
                        ? const Color(0xFFF6F7F9)
                        : colors.surfaceContainerLow,
                    foregroundColor: colors.onSurface,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    textStyle: Theme.of(context).textTheme.labelLarge!
                        .copyWith(fontSize: 14, fontWeight: FontWeight.w600),
                  ).withoutPressOverlay(),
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
