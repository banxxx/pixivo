import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_theme.dart';
import '../theme/app_press.dart';

/// Compact selection that reflows instead of truncating large text.
class AppSegmentedControl<T> extends StatelessWidget {
  const AppSegmentedControl({
    required this.options,
    required this.value,
    required this.onChanged,
    this.compact = false,
    this.compactMinimumOptionWidth = 48,
    this.compactTrackHeight = 36,
    this.filledSelection = false,
    this.outlinedSelection = false,
    super.key,
  });

  final Map<T, String> options;
  final T value;
  final ValueChanged<T>? onChanged;

  /// A 36px track inside a 48px target. Callers can use 4px layout gaps to
  /// retain the design's 10px visual gaps without shrinking touch targets.
  final bool compact;

  /// Draw the selected compact option with the primary action colors.
  final bool filledSelection;

  /// Subtle selection with an outline on dark compact tracks.
  final bool outlinedSelection;

  /// Narrow numeric choices can retain the design width; targets remain 48 high.
  final double compactMinimumOptionWidth;
  final double compactTrackHeight;

  @override
  Widget build(BuildContext context) {
    if (compact) {
      return _CompactSegments(
        options: options,
        value: value,
        onChanged: onChanged,
        minimumOptionWidth: compactMinimumOptionWidth,
        trackHeight: compactTrackHeight,
        filledSelection: filledSelection,
        outlinedSelection: outlinedSelection,
      );
    }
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
            MergeSemantics(
              child: Semantics(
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
                  ).withoutPressOverlay(),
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

class _CompactSegments<T> extends StatelessWidget {
  const _CompactSegments({
    required this.options,
    required this.value,
    required this.onChanged,
    required this.minimumOptionWidth,
    required this.trackHeight,
    required this.filledSelection,
    required this.outlinedSelection,
  });
  final Map<T, String> options;
  final T value;
  final ValueChanged<T>? onChanged;

  final double minimumOptionWidth;
  final double trackHeight;
  final bool filledSelection;
  final bool outlinedSelection;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final style = Theme.of(context).textTheme.bodySmall!
        .copyWith(fontSize: 12, height: 1.5);
    return LayoutBuilder(
      builder: (context, constraints) {
        var minimumWidth = minimumOptionWidth;
        var visualHeight = trackHeight;
        for (final label in options.values) {
          final painter = TextPainter(
            text: TextSpan(
              text: label,
              style: style.copyWith(fontWeight: FontWeight.w600),
            ),
            textDirection: Directionality.of(context),
            textScaler: MediaQuery.textScalerOf(context),
          )..layout();
          final horizontalPadding = minimumOptionWidth < 48 ? 8 : 20;
          if (painter.width + horizontalPadding > minimumWidth) {
            minimumWidth = painter.width + horizontalPadding;
          }
          if (painter.height + 12 > visualHeight) {
            visualHeight = painter.height + 12;
          }
          painter.dispose();
        }
        final vertical =
            minimumWidth * options.length + 2 * (options.length + 1) >
            constraints.maxWidth;
        final hitHeight = visualHeight < 48 ? 48.0 : visualHeight;
        final enabled = onChanged != null;
        final actions = AppActionColors.of(context);
        final inactive = filledSelection
            ? colors.surface
            : colors.brightness == Brightness.light
            ? const Color(0xFFF6F7F9)
            : colors.surfaceContainerLow;
        final selected = filledSelection
            ? actions.fill
            : colors.brightness == Brightness.light
            ? Color.alphaBlend(
                colors.primary.withValues(alpha: .10),
                colors.surface,
              )
            : colors.primaryContainer;
        final outlined =
            outlinedSelection &&
            !filledSelection &&
            colors.brightness == Brightness.dark;
        final buttons = [
          for (final entry in options.entries)
            MergeSemantics(
              child: Semantics(
                checked: entry.key == value,
                inMutuallyExclusiveGroup: true,
                child: SizedBox(
                  height: hitHeight,
                  child: TextButton(
                    style: TextButton.styleFrom(
                      padding: EdgeInsets.zero,
                      minimumSize: Size(minimumOptionWidth, hitHeight),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    onPressed: enabled ? () => onChanged!(entry.key) : null,
                    child: Container(
                      width: double.infinity,
                      height: visualHeight - 4,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: entry.key == value ? selected : null,
                        border: outlined && enabled && entry.key == value
                            ? Border.all(color: actions.onSoft, width: .75)
                            : null,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        entry.value,
                        textAlign: TextAlign.center,
                        style: style.copyWith(
                          fontWeight: entry.key == value
                              ? (outlinedSelection
                                    ? FontWeight.w400
                                    : FontWeight.w600)
                              : FontWeight.w400,
                          color: entry.key == value
                              ? (filledSelection
                                    ? actions.onFill
                                    : outlinedSelection
                                    ? actions.onSoft
                                    : colors.primary)
                              : colors.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ];
        return Opacity(
          opacity: enabled ? 1 : .45,
          child: vertical
              ? DecoratedBox(
                  decoration: BoxDecoration(
                    color: inactive,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(2),
                    child: Column(children: buttons),
                  ),
                )
              : SizedBox(
                  height: hitHeight,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Container(
                        height: visualHeight,
                        decoration: BoxDecoration(
                          color: inactive,
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 2),
                        child: Row(
                          children: [
                            for (var i = 0; i < buttons.length; i++) ...[
                              if (i != 0) const SizedBox(width: 2),
                              Expanded(child: buttons[i]),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
        );
      },
    );
  }
}
