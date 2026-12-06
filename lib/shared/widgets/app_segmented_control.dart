import 'package:material_ui/material_ui.dart';

/// Compact selection that reflows instead of truncating large text.
class AppSegmentedControl<T> extends StatelessWidget {
  const AppSegmentedControl({
    required this.options,
    required this.value,
    required this.onChanged,
    super.key,
  });

  final Map<T, String> options;
  final T value;
  final ValueChanged<T>? onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final style = theme.textTheme.bodySmall!.copyWith(fontSize: 12);
    return LayoutBuilder(
      builder: (context, constraints) {
        var minimum = 48.0;
        for (final label in options.values) {
          final text = TextPainter(
            text: TextSpan(text: label, style: style),
            textDirection: Directionality.of(context),
            textScaler: MediaQuery.textScalerOf(context),
          )..layout();
          if (text.width + 24 > minimum) minimum = text.width + 24;
          text.dispose();
        }
        final vertical = minimum * options.length > constraints.maxWidth;
        final buttons = [
          for (final entry in options.entries)
            Semantics(
              checked: value == entry.key,
              inMutuallyExclusiveGroup: true,
              child: TextButton(
                style: TextButton.styleFrom(
                  minimumSize: const Size(48, 48),
                  padding: const EdgeInsets.all(6),
                  foregroundColor: value == entry.key
                      ? colors.primary
                      : colors.onSurfaceVariant,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: onChanged == null
                    ? null
                    : () => onChanged!(entry.key),
                child: Container(
                  width: double.infinity,
                  alignment: Alignment.center,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: value == entry.key
                        ? colors.primaryContainer
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    entry.value,
                    textAlign: TextAlign.center,
                    style: style.copyWith(
                      color: onChanged == null
                          ? colors.onSurface.withValues(alpha: .38)
                          : value == entry.key
                          ? colors.onPrimaryContainer
                          : colors.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
            ),
        ];
        return DecoratedBox(
          decoration: BoxDecoration(
            color: colors.surfaceContainerLow,
            borderRadius: BorderRadius.circular(12),
          ),
          child: vertical
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: buttons,
                )
              : Row(
                  children: [
                    for (final button in buttons) Expanded(child: button),
                  ],
                ),
        );
      },
    );
  }
}
