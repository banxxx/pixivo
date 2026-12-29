import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../app/theme/app_theme.dart';
import '../../../shared/widgets/app_glyph.dart';
import '../domain/ugoira.dart';

String ugoiraClock(int milliseconds) {
  final tenths = milliseconds ~/ 100;
  return '${tenths ~/ 600}:${(tenths ~/ 10 % 60).toString().padLeft(2, '0')}.${tenths % 10}';
}

/// Visual sampling only: all buttons and timeline seeks still use source frames.
List<int> ugoiraTickFrames(int count, int current) {
  if (count <= 1) return [0];
  final length = math.min(20, count);
  final indices = List.generate(
    length,
    (i) => (i * (count - 1) / (length - 1)).round(),
  );
  if (!indices.contains(current)) {
    var nearest = 1;
    for (var i = 2; i < length - 1; i++) {
      if ((indices[i] - current).abs() < (indices[nearest] - current).abs()) {
        nearest = i;
      }
    }
    indices[nearest] = current;
    indices.sort();
  }
  return indices;
}

class UgoiraControls extends StatelessWidget {
  const UgoiraControls({
    required this.clip,
    required this.position,
    required this.playing,
    required this.loop,
    required this.speed,
    required this.onPlay,
    required this.onSeek,
    required this.onLoop,
    required this.onSpeed,
    required this.footer,
    super.key,
  });
  final UgoiraClip clip;
  final int position;
  final bool playing, loop;
  final double speed;
  final VoidCallback? onPlay, onLoop, onSpeed;
  final ValueChanged<int>? onSeek;
  final Widget footer;

  @override
  Widget build(BuildContext context) {
    final s = context.l10n, metadata = clip.metadata;
    final index = metadata.frameAt(position);
    final scale = MediaQuery.textScalerOf(context);
    final actions = AppActionColors.of(context);
    final numeric = Theme.of(context).textTheme.bodySmall!.copyWith(
      fontFamily: 'Inter',
      fontSize: 9,
      height: 11 / 9,
      fontWeight: FontWeight.w400,
      color: const Color(0xb3ffffff),
    );
    final label = numeric.copyWith(
      fontFamily: 'Noto Sans SC',
      height: 13 / 9,
      color: const Color(0x80ffffff),
    );
    final play = IconButton(
      key: const ValueKey('ugoira-play'),
      tooltip: playing ? s.downloadsPageChild11 : s.ugoiraFramePlayerLabel,
      onPressed: onPlay,
      padding: const EdgeInsets.all(7),
      constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
      icon: Container(
        key: const ValueKey('ugoira-play-visual'),
        width: 34,
        height: 34,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: onPlay == null ? const Color(0xff343a46) : actions.fill,
        ),
        alignment: Alignment.center,
        child: AppGlyphIcon(
          playing ? AppGlyph.pauseFilled : AppGlyph.playFilled,
          size: 16,
          color: actions.onFill,
        ),
      ),
    );
    final time = Text(
      '${ugoiraClock(position)} / ${ugoiraClock(metadata.durationMs)}',
      key: const ValueKey('ugoira-time'),
      style: numeric,
    );
    final timeline = SliderTheme(
      data: SliderTheme.of(context).copyWith(
        trackHeight: 4,
        activeTrackColor: actions.fill,
        inactiveTrackColor: const Color(0x26ffffff),
        disabledActiveTrackColor: const Color(0xff5b6474),
        disabledInactiveTrackColor: const Color(0x26ffffff),
        thumbShape: SliderComponentShape.noThumb,
        overlayShape: SliderComponentShape.noOverlay,
        trackShape: const RectangularSliderTrackShape(),
      ),
      child: Slider(
        key: const ValueKey('ugoira-position'),
        padding: EdgeInsets.zero,
        value: position.toDouble(),
        min: 0,
        max: (metadata.durationMs - 1).toDouble(),
        semanticFormatterCallback: (v) =>
            s.ugoiraFramePlayerSemanticFormatterCallback(
              (v / 1000).toStringAsFixed(1),
            ),
        onChanged: onSeek == null ? null : (v) => onSeek!(v.round()),
      ),
    );
    final repeat = IconButton(
      key: const ValueKey('ugoira-loop'),
      tooltip: loop ? s.ugoiraLoop : s.ugoiraOnce,
      isSelected: loop,
      onPressed: onLoop,
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
      icon: AppGlyphIcon(
        AppGlyph.repeat,
        key: const ValueKey('ugoira-loop-visual'),
        size: 15,
        color: loop ? Colors.white : Colors.white38,
      ),
    );
    final speedButton = TextButton(
      key: const ValueKey('ugoira-speed'),
      onPressed: onSpeed,
      style: TextButton.styleFrom(
        minimumSize: const Size(48, 48),
        padding: EdgeInsets.zero,
      ),
      child: Text(
        '${speed == speed.roundToDouble() ? speed.toInt() : speed}×',
        key: const ValueKey('ugoira-speed-text'),
        style: numeric.copyWith(
          fontSize: 10,
          height: 1.2,
          color: onSpeed == null ? Colors.white38 : Colors.white,
        ),
      ),
    );
    return Container(
      key: const ValueKey('ugoira-controls'),
      decoration: const BoxDecoration(
        color: Color(0xff111214),
        border: Border(top: BorderSide(color: Color(0x1affffff))),
      ),
      padding: EdgeInsets.fromLTRB(
        16 + MediaQuery.paddingOf(context).left,
        9,
        16 + MediaQuery.paddingOf(context).right,
        math.max(12, MediaQuery.paddingOf(context).bottom),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              if (scale.scale(12) > 18 || constraints.maxWidth < 310) {
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        play,
                        const SizedBox(width: 6),
                        Expanded(child: time),
                        repeat,
                        speedButton,
                      ],
                    ),
                    SizedBox(height: 48, child: timeline),
                  ],
                );
              }
              return Row(
                key: const ValueKey('ugoira-scrub-row'),
                children: [
                  play,
                  const SizedBox(width: 6),
                  time,
                  const SizedBox(width: 10),
                  Expanded(child: SizedBox(height: 48, child: timeline)),
                  repeat,
                  speedButton,
                ],
              );
            },
          ),
          Row(
            key: const ValueKey('ugoira-frame-row'),
            children: [
              IconButton(
                key: const ValueKey('ugoira-previous-frame'),
                tooltip: s.ugoiraPreviousFrame,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                onPressed: onSeek != null && index > 0
                    ? () => onSeek!(metadata.startOf(index - 1))
                    : null,
                icon: const Icon(Icons.skip_previous, size: 18),
              ),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(
                      height: 10,
                      width: double.infinity,
                      child: UgoiraFrameTicks(
                        count: metadata.frames.length,
                        current: index,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      spacing: 8,
                      runSpacing: 2,
                      children: [
                        Text(
                          s.ugoiraFrameInfo(
                            '${index + 1}',
                            '${metadata.frames.length}',
                            '${metadata.frames[index].delayMs}',
                          ),
                          key: const ValueKey('ugoira-frame-index'),
                          style: label,
                        ),
                        Text(
                          '${clip.width} × ${clip.height}',
                          key: const ValueKey('ugoira-resolution'),
                          style: numeric.copyWith(
                            color: const Color(0xb3ffffff),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              IconButton(
                key: const ValueKey('ugoira-next-frame'),
                tooltip: s.ugoiraNextFrame,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                onPressed: onSeek != null && index < metadata.frames.length - 1
                    ? () => onSeek!(metadata.startOf(index + 1))
                    : null,
                icon: const Icon(Icons.skip_next, size: 18),
              ),
            ],
          ),
          Row(
            key: const ValueKey('ugoira-formats'),
            children: [
              Text(s.ugoiraExportFormat, style: label),
              const SizedBox(width: 6),
              Container(
                key: const ValueKey('ugoira-gif-chip'),
                constraints: const BoxConstraints(minHeight: 17),
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 3,
                ),
                decoration: BoxDecoration(
                  color: actions.fill,
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Text(
                  'GIF',
                  style: numeric.copyWith(
                    fontWeight: FontWeight.w600,
                    color: actions.onFill,
                  ),
                ),
              ),
              const Spacer(),
              Text(
                s.ugoiraFrameCount('${metadata.frames.length}'),
                key: const ValueKey('ugoira-total-frames'),
                style: label.copyWith(color: const Color(0xb3ffffff)),
              ),
            ],
          ),
          footer,
        ],
      ),
    );
  }
}

class UgoiraFrameTicks extends StatelessWidget {
  const UgoiraFrameTicks({
    required this.count,
    required this.current,
    super.key,
  });
  final int count, current;
  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CustomPaint(
      key: const ValueKey('ugoira-frame-ticks'),
      painter: _TicksPainter(count, current, AppActionColors.of(context).fill),
    ),
  );
}

class _TicksPainter extends CustomPainter {
  const _TicksPainter(this.count, this.current, this.active);
  final Color active;
  final int count, current;
  @override
  void paint(Canvas canvas, Size size) {
    for (final frame in ugoiraTickFrames(count, current)) {
      final selected = frame == current;
      final width = selected ? 3.0 : 2.0, height = selected ? 10.0 : 6.0;
      final x = count == 1
          ? (size.width - width) / 2
          : frame / (count - 1) * (size.width - width);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x, (size.height - height) / 2, width, height),
          const Radius.circular(1),
        ),
        Paint()..color = selected ? active : const Color(0x33ffffff),
      );
    }
  }

  @override
  bool shouldRepaint(_TicksPainter old) =>
      count != old.count || current != old.current || active != old.active;
}
