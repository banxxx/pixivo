import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_theme.dart';
import '../domain/manga_translation.dart';
import '../domain/manga_typesetting.dart';

/// The bundled fonts' vertical forms still need device qualification.
final mangaTypesetterProvider = Provider<MangaTypesetter>(
  (ref) => const MangaTypesetter(),
);

final class MangaGlyphRun {
  const MangaGlyphRun(this.text, this.offset);
  final String text;
  final Offset offset;
}

final class MangaTextPlan {
  const MangaTextPlan({
    this.fallback,
    this.fontSize = 12,
    this.vertical = false,
    this.runs = const [],
  });
  final MangaLayoutFallback? fallback;
  final double fontSize;
  final bool vertical;
  final List<MangaGlyphRun> runs;
  bool get readable => fallback == null;
}

/// Deterministic bounded layout. Unsupported writing systems retain their source.
final class MangaTypesetter {
  const MangaTypesetter({this.verticalEnabled = false});
  final bool verticalEnabled;
  static const punctuation = {
    '。': '︒',
    '、': '︑',
    '，': '︐',
    '！': '！',
    '？': '？',
    '「': '﹁',
    '」': '﹂',
    '『': '﹃',
    '』': '﹄',
    '（': '︵',
    '）': '︶',
    '：': '︓',
    '；': '︔',
  };

  bool supportsVertical(
    MangaTranslationRegion region,
    MangaLanguage language,
  ) =>
      verticalEnabled &&
      {
        MangaLanguage.simplifiedChinese,
        MangaLanguage.traditionalChinese,
        MangaLanguage.japanese,
      }.contains(language) &&
      region.translated.characters.every((glyph) {
        if (punctuation.containsKey(glyph)) return true;
        if (glyph.runes.length != 1) return false;
        final code = glyph.runes.single;
        return (code >= 0x3400 && code <= 0x9fff) ||
            (code >= 0x3041 && code <= 0x3096) ||
            (code >= 0x30a1 && code <= 0x30fa);
      });

  MangaTextPlan plan(
    MangaTranslationRegion region,
    MangaLanguage language,
    Size size,
    MangaLayoutOptions options, {
    double minimumFontSize = 12,
  }) {
    if (!region.valid || !region.canOverlay) {
      return const MangaTextPlan(
        fallback: MangaLayoutFallback.unsafeBackground,
      );
    }
    if (!size.width.isFinite ||
        !size.height.isFinite ||
        size.width <= 4 ||
        size.height <= 4 ||
        !minimumFontSize.isFinite ||
        minimumFontSize < 12) {
      return const MangaTextPlan(fallback: MangaLayoutFallback.tooSmall);
    }
    final vertical =
        options.mode == MangaLayoutMode.vertical ||
        (options.mode == MangaLayoutMode.automatic &&
            region.direction == MangaTextDirection.vertical &&
            supportsVertical(region, language));
    if (vertical && !supportsVertical(region, language)) {
      return const MangaTextPlan(
        fallback: MangaLayoutFallback.unsupportedVertical,
      );
    }
    final available = Size(size.width - 4, size.height - 4);
    for (
      var font = math.max(17.0, minimumFontSize);
      font >= minimumFontSize;
      font -= .5
    ) {
      if (vertical) {
        final cell = font * 1.4;
        final rows = (available.height / cell).floor();
        if (rows < 1) continue;
        final glyphs = region.translated.characters.toList();
        final columns = (glyphs.length / rows).ceil();
        if (columns * cell > available.width) continue;
        final runs = <MangaGlyphRun>[];
        for (var i = 0; i < glyphs.length; i++) {
          final column = i ~/ rows;
          final visualColumn = options.columns == MangaColumnOrder.rightToLeft
              ? columns - 1 - column
              : column;
          runs.add(
            MangaGlyphRun(
              punctuation[glyphs[i]] ?? glyphs[i],
              Offset(
                (size.width - columns * cell) / 2 + visualColumn * cell,
                (size.height - math.min(rows, glyphs.length) * cell) / 2 +
                    (i % rows) * cell,
              ),
            ),
          );
        }
        return MangaTextPlan(fontSize: font, vertical: true, runs: runs);
      }
      final painter = _text(region.translated, font, available.width);
      // Avoid breaking a word into isolated letters in very narrow bubbles.
      if (language == MangaLanguage.english &&
          painter.minIntrinsicWidth > available.width + .01) {
        painter.dispose();
        continue;
      }
      final fits =
          painter.height <= available.height &&
          painter.computeLineMetrics().every(
            (l) => l.width <= available.width + .01,
          );
      final offset = Offset(2, (size.height - painter.height) / 2);
      painter.dispose();
      if (fits) {
        return MangaTextPlan(
          fontSize: font,
          runs: [MangaGlyphRun(region.translated, offset)],
        );
      }
    }
    return const MangaTextPlan(fallback: MangaLayoutFallback.tooSmall);
  }

  static TextPainter _text(
    String text,
    double font,
    double width, {
    Color ink = const Color(0xff161616),
  }) => TextPainter(
    text: TextSpan(
      text: text,
      style: TextStyle(
        fontFamily: 'Noto Sans SC',
        fontFamilyFallback: const ['Noto Sans JP'],
        fontSize: font,
        height: 1.4,
        color: ink,
      ),
    ),
    textDirection: TextDirection.ltr,
    textAlign: TextAlign.center,
  )..layout(minWidth: width, maxWidth: width);
}

class MangaRegionPaint extends CustomPainter {
  const MangaRegionPaint(
    this.plan,
    this.background, {
    this.paintBackground = true,
  });
  final bool paintBackground;
  final MangaTextPlan plan;
  final int background;
  @override
  void paint(Canvas canvas, Size size) {
    if (!plan.readable) return;
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    final paper = Color(0xff000000 | background);
    if (paintBackground) {
      canvas.drawRect(Offset.zero & size, Paint()..color = paper);
    }
    final ink = paper.computeLuminance() < .21
        ? AppColors.commentDarkText
        : const Color(0xff161616);
    for (final run in plan.runs) {
      final painter = MangaTypesetter._text(
        run.text,
        plan.fontSize,
        plan.vertical ? plan.fontSize * 1.4 : size.width - 4,
        ink: ink,
      );
      painter.paint(canvas, run.offset);
      painter.dispose();
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(MangaRegionPaint oldDelegate) =>
      oldDelegate.plan != plan ||
      oldDelegate.background != background ||
      oldDelegate.paintBackground != paintBackground;
}

Rect mangaRegionRect(MangaTranslationRegion r, Size size) => Rect.fromLTWH(
  r.x * size.width,
  r.y * size.height,
  r.width * size.width,
  r.height * size.height,
);

Rect mangaRegionTouchRect(Rect rect, Size page) {
  final width = math.max(48.0, rect.width).clamp(0.0, page.width);
  final height = math.max(48.0, rect.height).clamp(0.0, page.height);
  return Rect.fromLTWH(
    (rect.center.dx - width / 2).clamp(0.0, page.width - width),
    (rect.center.dy - height / 2).clamp(0.0, page.height - height),
    width,
    height,
  );
}

/// A synthetic page layer, in image coordinates so the source and translated
/// text share the exact same zoom, clipping and reading position.
class MangaSampleDialogue extends StatelessWidget {
  const MangaSampleDialogue({
    required this.regions,
    required this.typesetter,
    super.key,
  });
  final List<MangaTranslationRegion> regions;
  final MangaTypesetter typesetter;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: LayoutBuilder(
      builder: (_, box) {
        final size = box.biggest;
        return Stack(
          children: [
            for (final region in regions)
              ..._bubble(region, mangaRegionRect(region, size)),
          ],
        );
      },
    ),
  );

  List<Widget> _bubble(MangaTranslationRegion region, Rect rect) {
    final plan = typesetter.plan(
      region,
      MangaLanguage.japanese,
      rect.size,
      const MangaLayoutOptions(),
    );
    return [
      Positioned.fromRect(
        rect: rect.inflate(9),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border.all(color: const Color(0xff202125), width: 1.4),
            borderRadius: BorderRadius.circular(25),
          ),
        ),
      ),
      Positioned.fromRect(
        rect: rect,
        child: plan.readable
            ? CustomPaint(
                painter: MangaRegionPaint(
                  plan,
                  0xffffff,
                  paintBackground: false,
                ),
              )
            : FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  region.original,
                  textScaler: TextScaler.noScaling,
                  style: const TextStyle(
                    fontFamily: 'Noto Sans JP',
                    color: Color(0xff161616),
                  ),
                ),
              ),
      ),
    ];
  }
}

class MangaTranslationOverlay extends StatelessWidget {
  const MangaTranslationOverlay({
    required this.result,
    required this.typesetter,
    required this.options,
    required this.onRegion,
    required this.label,
    required this.onSize,
    this.selectedId,
    super.key,
  });
  final MangaTranslationResult result;
  final MangaTypesetter typesetter;
  final MangaLayoutOptions Function(MangaTranslationRegion) options;
  final ValueChanged<String> onRegion;
  final String Function(int) label;
  final ValueChanged<Size> onSize;
  final String? selectedId;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final size = Size(box.maxWidth, box.maxHeight);
      final actions = AppActionColors.of(context);
      onSize(size);
      final rects = result.regions
          .map((r) => mangaRegionRect(r, size))
          .toList();
      final touches = rects.map((r) => mangaRegionTouchRect(r, size)).toList();
      bool overlaps(List<Rect> rectangles, int i) => rectangles.indexed.any(
        (v) => v.$1 != i && v.$2.overlaps(rectangles[i]),
      );
      final plans = [
        for (var i = 0; i < result.regions.length; i++)
          typesetter.plan(
            result.regions[i],
            result.target,
            rects[i].size,
            options(result.regions[i]),
            minimumFontSize: MediaQuery.textScalerOf(context).scale(12),
          ),
      ];
      return Stack(
        key: ValueKey('manga-overlay-${result.page.index}'),
        children: [
          for (var i = 0; i < result.regions.length; i++) ...[
            if (!overlaps(rects, i))
              Positioned.fromRect(
                rect: rects[i],
                child: IgnorePointer(
                  child: CustomPaint(
                    painter: MangaRegionPaint(
                      plans[i],
                      result.regions[i].backgroundRgb ?? 0xffffff,
                    ),
                  ),
                ),
              ),
            if (!overlaps(touches, i) &&
                touches[i].width >= 48 &&
                touches[i].height >= 48)
              Positioned.fromRect(
                rect: touches[i],
                child: Semantics(
                  button: true,
                  label: label(i + 1),
                  child: GestureDetector(
                    key: ValueKey(
                      'manga-region-${result.page.index}-${result.regions[i].id}',
                    ),
                    behavior: HitTestBehavior.opaque,
                    onTap: () => onRegion(result.regions[i].id),
                    child: plans[i].readable
                        ? const SizedBox.expand()
                        : Align(
                            alignment: Alignment.topRight,
                            child: Container(
                              width: 24,
                              height: 24,
                              decoration: BoxDecoration(
                                color: actions.fill,
                                shape: BoxShape.circle,
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                '${i + 1}',
                                textScaler: TextScaler.noScaling,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: actions.onFill,
                                ),
                              ),
                            ),
                          ),
                  ),
                ),
              ),
          ],
          for (var i = 0; i < result.regions.length; i++)
            if (result.regions[i].id == selectedId)
              Positioned.fromRect(
                rect: rects[i],
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      border: Border.all(color: actions.fill, width: 2),
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
              ),
        ],
      );
    },
  );
}
