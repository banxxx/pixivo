import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/widgets/app_glyph.dart';
import '../domain/ugoira.dart';

/// Keeps two decoded images; timings use the cumulative original delays.
class UgoiraFramePlayer extends StatefulWidget {
  const UgoiraFramePlayer({
    required this.clip,
    this.active = true,
    this.autoplay = false,
    this.footer = const SizedBox.shrink(),
    this.chooseSpeed,
    super.key,
  });
  final bool autoplay;
  final UgoiraClip clip;
  final bool active;
  final Widget footer;
  final Future<void> Function(double, ValueChanged<double>)? chooseSpeed;
  @override
  State<UgoiraFramePlayer> createState() => _UgoiraFramePlayerState();
}

class _UgoiraFramePlayerState extends State<UgoiraFramePlayer>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final Ticker _ticker;
  final _cache = <int, ui.Image>{};
  int _position = 0;
  int _base = 0;
  int _desired = 0;
  int _generation = 0;
  bool _playing = false;
  bool _decoding = false;
  bool _foreground = true;
  bool _failed = false;
  bool _reduceMotion = false;
  double _speed = 1;
  bool _loop = true;
  bool _interacted = false;

  bool get _active => widget.active && _foreground;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _foreground =
        WidgetsBinding.instance.lifecycleState == null ||
        WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;
    _ticker = createTicker((elapsed) {
      final elapsedPosition =
          _base + (elapsed.inMicroseconds / 1000 * _speed).round();
      final duration = widget.clip.metadata.durationMs;
      final position = _loop
          ? elapsedPosition % duration
          : math.min(elapsedPosition, duration - 1);
      setState(() {
        _position = position;
        if (!_loop && elapsedPosition >= duration) _pause();
      });
      _request(widget.clip.metadata.frameAt(position));
    });
    _request(0);
    if (widget.autoplay && _active) {
      _playing = true;
      _ticker.start();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduce = MediaQuery.disableAnimationsOf(context);
    if (reduce && !_reduceMotion) _pause();
    _reduceMotion = reduce;
  }

  @override
  void didUpdateWidget(covariant UgoiraFramePlayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.autoplay && !widget.autoplay) _pause();
    if (!identical(oldWidget.clip, widget.clip)) {
      _pause();
      _clear();
      _position = _base = _desired = 0;
      _speed = 1;
      _loop = true;
      _failed = false;
    }
    if (!_active) {
      _pause();
    } else {
      _request(widget.clip.metadata.frameAt(_position));
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    if (!_foreground) {
      _pause();
      _clear();
    } else {
      _request(widget.clip.metadata.frameAt(_position));
    }
    if (mounted) setState(() {});
  }

  void _pause() {
    _ticker.stop();
    _base = _position;
    _playing = false;
  }

  void _toggle() => setState(() {
    _interacted = true;
    if (_playing) {
      _pause();
    } else {
      if (!_loop && _position == widget.clip.metadata.durationMs - 1) {
        _position = 0;
      }
      _base = _position;
      _playing = true;
      _ticker.start();
    }
  });

  void _seek(int position) => setState(() {
    _interacted = true;
    _pause();
    _position = _base = position.clamp(0, widget.clip.metadata.durationMs - 1);
    _request(widget.clip.metadata.frameAt(_position));
  });

  Future<void> _chooseSpeed() async {
    _pause();
    setState(() {});
    await widget.chooseSpeed?.call(_speed, (value) {
      if (!mounted || !const [.5, .75, 1.0, 1.5, 2.0].contains(value)) return;
      setState(() {
        _pause();
        _speed = value;
      });
    });
  }

  void _clear() {
    _generation++;
    for (final image in _cache.values) {
      image.dispose();
    }
    _cache.clear();
  }

  void _request(int index) {
    _desired = index;
    if (!_decoding && _active && !_failed) unawaited(_decode());
  }

  Future<void> _decode() async {
    _decoding = true;
    final generation = _generation;
    try {
      while (mounted && _active && generation == _generation) {
        final next = (_desired + 1) % widget.clip.frames.length;
        final index = !_cache.containsKey(_desired) ? _desired : next;
        if (_cache.containsKey(index)) break;
        final ratio = math.min(
          1.0,
          UgoiraLimits.previewDimension /
              math.max(widget.clip.width, widget.clip.height),
        );
        final codec = await ui.instantiateImageCodec(
          widget.clip.frames[index],
          targetWidth: math.max(1, (widget.clip.width * ratio).round()),
          allowUpscaling: false,
        );
        ui.Image? image;
        try {
          image = (await codec.getNextFrame()).image;
        } finally {
          codec.dispose();
        }
        if (!mounted || !_active || generation != _generation) {
          image.dispose();
          break;
        }
        _cache[index] = image;
        while (_cache.length > 2) {
          final oldest = _cache.keys.firstWhere(
            (key) => key != _desired && key != index,
          );
          _cache.remove(oldest)!.dispose();
        }
        setState(() {});
      }
    } catch (_) {
      if (mounted && generation == _generation) {
        setState(() {
          _failed = true;
          _pause();
        });
      }
    } finally {
      _decoding = false;
      if (mounted && _active && generation != _generation && !_failed) {
        _request(_desired);
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _ticker.dispose();
    _clear();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final metadata = widget.clip.metadata;
    final index = metadata.frameAt(_position);
    final image = _cache[index];
    final ready = _active && !_failed;
    final s = context.l10n;
    final text = Theme.of(context).textTheme.bodySmall!
        .copyWith(fontSize: 10, height: 1.4, color: const Color(0xffadb4bf));
    Widget stage() => ColoredBox(
      key: const ValueKey('ugoira-stage'),
      color: const Color(0xff0b0c0e),
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (_failed)
            Center(
              child: TextButton(
                key: const ValueKey('ugoira-frame-retry'),
                onPressed: () => setState(() {
                  _failed = false;
                  _request(index);
                }),
                child: Text(s.ugoiraFramePlayerChild),
              ),
            )
          else
            GestureDetector(
              onTap: ready ? _toggle : null,
              child: RawImage(
                key: const ValueKey('ugoira-frame'),
                image: image,
                fit: BoxFit.contain,
              ),
            ),
          if (!_playing && !_failed)
            Center(
              child: IconButton.filled(
                key: const ValueKey('ugoira-stage-play'),
                tooltip: s.ugoiraFramePlayerLabel,
                style: IconButton.styleFrom(
                  backgroundColor: const Color(0x26ffffff),
                  minimumSize: const Size(56, 56),
                ),
                onPressed: ready ? _toggle : null,
                icon: const Icon(Icons.play_arrow, color: Colors.white),
              ),
            ),
          if (!_playing && _interacted && !_failed)
            Positioned(
              left: 16,
              right: 16,
              bottom: 11,
              child: IgnorePointer(
                child: Container(
                  key: const ValueKey('ugoira-paused-hint'),
                  constraints: const BoxConstraints(minHeight: 48),
                  alignment: Alignment.centerLeft,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xff1f2430),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    s.ugoiraPausedHint,
                    style: text.copyWith(fontSize: 12, color: Colors.white),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
    final controls = Container(
      key: const ValueKey('ugoira-controls'),
      decoration: const BoxDecoration(
        color: Color(0xff111214),
        border: Border(top: BorderSide(color: Color(0x1affffff))),
      ),
      padding: EdgeInsets.fromLTRB(
        8,
        8,
        8,
        math.max(12, MediaQuery.paddingOf(context).bottom),
      ),
      child: DefaultTextStyle(
        style: text,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                IconButton.filled(
                  key: const ValueKey('ugoira-play'),
                  style: IconButton.styleFrom(
                    backgroundColor: const Color(0xff2f6bff),
                    foregroundColor: Colors.white,
                  ),
                  tooltip: _playing
                      ? s.downloadsPageChild11
                      : s.ugoiraFramePlayerLabel,
                  onPressed: ready ? _toggle : null,
                  icon: Icon(_playing ? Icons.pause : Icons.play_arrow),
                ),
                Flexible(
                  child: Text(
                    '${(_position / 1000).toStringAsFixed(1)} / ${(metadata.durationMs / 1000).toStringAsFixed(1)} s',
                    key: const ValueKey('ugoira-time'),
                  ),
                ),
                Expanded(
                  child: Slider(
                    key: const ValueKey('ugoira-position'),
                    activeColor: const Color(0xff2f6bff),
                    inactiveColor: const Color(0xff343a46),
                    value: _position.toDouble(),
                    min: 0,
                    max: (metadata.durationMs - 1).toDouble(),
                    semanticFormatterCallback: (v) =>
                        s.ugoiraFramePlayerSemanticFormatterCallback(
                          (v / 1000).toStringAsFixed(1),
                        ),
                    onChanged: ready ? (v) => _seek(v.round()) : null,
                  ),
                ),
                IconButton(
                  key: const ValueKey('ugoira-loop'),
                  tooltip: _loop ? s.ugoiraLoop : s.ugoiraOnce,
                  isSelected: _loop,
                  onPressed: ready
                      ? () => setState(() => _loop = !_loop)
                      : null,
                  icon: AppGlyphIcon(
                    AppGlyph.repeat,
                    size: 18,
                    color: _loop ? Colors.white : Colors.white38,
                  ),
                ),
                TextButton(
                  key: const ValueKey('ugoira-speed'),
                  style: TextButton.styleFrom(
                    minimumSize: const Size(48, 48),
                    padding: EdgeInsets.zero,
                  ),
                  onPressed: ready && widget.chooseSpeed != null
                      ? _chooseSpeed
                      : null,
                  child: Text(
                    '${_speed == _speed.roundToDouble() ? _speed.toInt() : _speed}×',
                    style: text.copyWith(color: Colors.white),
                  ),
                ),
              ],
            ),
            Row(
              children: [
                IconButton(
                  key: const ValueKey('ugoira-previous-frame'),
                  tooltip: s.ugoiraPreviousFrame,
                  onPressed: ready && index > 0
                      ? () => _seek(metadata.startOf(index - 1))
                      : null,
                  icon: const Icon(Icons.skip_previous, size: 18),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        s.ugoiraFramePlayerChildren(
                          '${index + 1}',
                          '${metadata.frames.length}',
                        ),
                        key: const ValueKey('ugoira-frame-index'),
                      ),
                      Text('${metadata.frames[index].delayMs} ms'),
                    ],
                  ),
                ),
                Text('${widget.clip.width} × ${widget.clip.height}'),
                IconButton(
                  key: const ValueKey('ugoira-next-frame'),
                  tooltip: s.ugoiraNextFrame,
                  onPressed: ready && index < metadata.frames.length - 1
                      ? () => _seek(metadata.startOf(index + 1))
                      : null,
                  icon: const Icon(Icons.skip_next, size: 18),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 0, 8, 4),
              child: Text(
                '${s.ugoiraFormatTitle}  GIF · ${metadata.frames.length}',
              ),
            ),
            widget.footer,
          ],
        ),
      ),
    );
    return Semantics(
      container: true,
      explicitChildNodes: true,
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxHeight < 480 ||
              MediaQuery.textScalerOf(context).scale(12) > 18) {
            return SingleChildScrollView(
              child: Column(
                children: [
                  SizedBox(
                    height: math.max(180, constraints.maxHeight * .55),
                    width: double.infinity,
                    child: stage(),
                  ),
                  controls,
                ],
              ),
            );
          }
          return Column(
            children: [
              Expanded(child: stage()),
              controls,
            ],
          );
        },
      ),
    );
  }
}
