import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../../app/theme/app_theme.dart';
import '../../domain/artwork.dart';

/// Only category labels can use a page-specific ink (e.g. latest works).
class ArtworkTypeBadge extends StatelessWidget {
  const ArtworkTypeBadge({
    required this.label,
    this.generated = false,
    this.softType = false,
    this.typeForeground,
    this.typeWeight = FontWeight.w400,
    this.radius = 4,
    super.key,
  });

  final String label;
  final bool generated, softType;
  final Color? typeForeground;
  final FontWeight typeWeight;
  final double radius;

  static String? labelFor(
    BuildContext context,
    ArtworkKind kind, {
    required bool generated,
  }) {
    final l = context.l10n;
    if (generated) return l.latestAiBadge;
    return switch (kind) {
      ArtworkKind.illustration => l.illustrations,
      ArtworkKind.manga => l.manga,
      ArtworkKind.ugoira => l.displayAnimation,
      ArtworkKind.unknown => null,
    };
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppActionColors.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.fromLTRB(5, 1, 5, 2),
      decoration: BoxDecoration(
        color: generated || softType ? colors.soft : AppColors.illustration,
        borderRadius: BorderRadius.circular(radius),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 9,
          height: 13 / 9,
          fontWeight: generated ? FontWeight.w600 : typeWeight,
          color: generated || softType
              ? colors.onSoft
              : typeForeground ??
                    (dark ? AppColors.darkBackground : Colors.white),
        ),
      ),
    );
  }
}
