import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_theme.dart';
import 'app_glyph.dart';

/// The artwork owns the tap and selected semantics, including gated covers.
class ArtworkSelectionMark extends StatelessWidget {
  const ArtworkSelectionMark({required this.selected, super.key});
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final actions = AppActionColors.of(context);
    return IgnorePointer(
      child: Container(
        width: 24,
        height: 24,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: selected ? actions.fill : const Color(0x33101419),
          border: Border.all(color: Colors.white, width: 1.5),
          boxShadow: const [BoxShadow(blurRadius: 3, color: Color(0x30000000))],
        ),
        child: selected
            ? AppGlyphIcon(AppGlyph.check, size: 14, color: actions.onFill)
            : null,
      ),
    );
  }
}
