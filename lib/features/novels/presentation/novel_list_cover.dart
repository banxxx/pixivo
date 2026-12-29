import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/widgets/app_glyph.dart';
import '../../../shared/widgets/app_image.dart';
import '../../discover/presentation/ranking_colors.dart';

/// Use only for a visible novel or an explicitly withheld cover.
class NovelListCover extends StatelessWidget {
  const NovelListCover({
    required this.uri,
    this.minDecodeWidth = 168,
    super.key,
  });
  final Uri? uri;
  final int minDecodeWidth;

  @override
  Widget build(BuildContext context) {
    final source = uri;
    if (source == null) return _placeholder(context);
    return AppImage(
      uri: source,
      minDecodeWidth: minDecodeWidth,
      stateBuilder: (context, child, phase, retry) =>
          phase == AppImagePhase.missing ? _placeholder(context) : child,
    );
  }

  Widget _placeholder(BuildContext context) {
    final colors = rankingColors(context);
    return Semantics(
      image: true,
      label: context.l10n.imageUnavailable,
      child: ColoredBox(
        color: colors.surfaceContainerLow,
        child: Center(
          child: AppGlyphIcon(
            AppGlyph.book,
            size: 22,
            color: colors.rankingMuted,
          ),
        ),
      ),
    );
  }
}
