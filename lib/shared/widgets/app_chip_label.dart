import 'package:material_ui/material_ui.dart';

/// A single choice in a filter group. The label may wrap independently of
/// its hit target, so large text can use more than one line.
class AppFilterOption extends StatelessWidget {
  const AppFilterOption({
    required this.label,
    required this.selected,
    required this.onTap,
    required this.buttonKey,
    this.trailingGap = 0,
    this.selectedBorder,
    this.selectedWeight = FontWeight.w600,
    super.key,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final Key buttonKey;
  final double trailingGap;
  final Color? selectedBorder;
  final FontWeight selectedWeight;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Semantics(
      enabled: onTap != null,
      selected: selected,
      inMutuallyExclusiveGroup: true,
      button: true,
      child: InkWell(
        key: buttonKey,
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
          child: Padding(
            padding: EdgeInsetsDirectional.only(end: trailingGap),
            child: Center(
              widthFactor: 1,
              heightFactor: 1,
              child: AppChipLabel(
                selected: selected,
                selectedBorder: selectedBorder,
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 11,
                    height: 16 / 11,
                    fontWeight: selected ? selectedWeight : FontWeight.w400,
                    color: onTap == null
                        ? Theme.of(context).disabledColor
                        : selected
                        ? colors.primary
                        : colors.onSurfaceVariant,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Material chips paint a canvas behind their ink. Leave both transparent so
/// only the smaller label paints a background, even over frosted sheets.
class AppChipWrap extends StatelessWidget {
  const AppChipWrap({required this.children, this.runSpacing = 4, super.key});

  final List<Widget> children;
  final double runSpacing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Theme(
      data: theme.copyWith(
        canvasColor: Colors.transparent,
        chipTheme: theme.chipTheme.copyWith(
          backgroundColor: Colors.transparent,
          selectedColor: Colors.transparent,
          secondarySelectedColor: Colors.transparent,
          disabledColor: Colors.transparent,
          side: BorderSide.none,
          shape: const StadiumBorder(),
          labelPadding: EdgeInsets.zero,
          padding: EdgeInsets.zero,
        ),
      ),
      child: Wrap(
        spacing: 6,
        runSpacing: runSpacing,
        runAlignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: children,
      ),
    );
  }
}

/// Compact visual inside a transparent Material chip's padded tap target.
class AppChipLabel extends StatelessWidget {
  const AppChipLabel({
    required this.child,
    this.selected = false,
    this.horizontalPadding = 12,
    this.selectedBorder,
    super.key,
  });

  final Widget child;
  final bool selected;
  final double horizontalPadding;
  final Color? selectedBorder;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: ShapeDecoration(
        shape: StadiumBorder(
          side: selected && selectedBorder != null
              ? BorderSide(color: selectedBorder!)
              : BorderSide.none,
        ),
        color: selected ? colors.primaryContainer : colors.surfaceContainerLow,
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          horizontalPadding,
          3,
          horizontalPadding,
          5,
        ),
        child: child,
      ),
    );
  }
}
