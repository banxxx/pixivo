import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../domain/ugoira.dart';

/// Keeps two decoded images; timings use the cumulative original delays.
class UgoiraFramePlayer extends StatefulWidget {
  const UgoiraFramePlayer({
    required this.clip,
    this.active = true,
    this.autoplay = false,
    super.key,
  });
  final bool autoplay;
  final UgoiraClip clip;
  final bool active;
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

  bool get _active => widget.active && _foreground;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _foreground =
        WidgetsBinding.instance.lifecycleState == null ||
        WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;
    _ticker = createTicker((elapsed) {
      final position =
          (_base + elapsed.inMilliseconds) % widget.clip.metadata.durationMs;
      setState(() => _position = position);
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
      _failed = false;
    }
    if (!_active) {
      _pause();
      _clear();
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
    return Column(
      children: [
        Container(
          color: Colors.black,
          height: (MediaQuery.sizeOf(context).height * .48).clamp(140, 480),
          width: double.infinity,
          child: _failed
              ? Center(
                  child: TextButton(
                    onPressed: () => setState(() {
                      _failed = false;
                      _request(index);
                    }),
                    child: Text(context.l10n.ugoiraFramePlayerChild),
                  ),
                )
              : RawImage(
                  key: const ValueKey('ugoira-frame'),
                  image: image,
                  fit: BoxFit.contain,
                ),
        ),
        Slider(
          key: const ValueKey('ugoira-position'),
          value: _position.toDouble(),
          min: 0,
          max: (metadata.durationMs - 1).toDouble(),
          semanticFormatterCallback: (value) =>
              context.l10n.ugoiraFramePlayerSemanticFormatterCallback(
                ((value / 1000).toStringAsFixed(1)).toString(),
              ),
          onChanged: !_active
              ? null
              : (value) => setState(() {
                  _pause();
                  _position = _base = value.round();
                  _request(metadata.frameAt(_position));
                }),
        ),
        Wrap(
          spacing: 12,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            FilledButton.icon(
              key: const ValueKey('ugoira-play'),
              onPressed: !_active || _failed
                  ? null
                  : () => setState(() {
                      if (_playing) {
                        _pause();
                      } else {
                        _base = _position;
                        _playing = true;
                        _ticker.start();
                      }
                    }),
              icon: Icon(_playing ? Icons.pause : Icons.play_arrow),
              label: Text(
                _playing
                    ? context.l10n.downloadsPageChild11
                    : context.l10n.ugoiraFramePlayerLabel,
              ),
            ),
            Text(
              context.l10n.ugoiraFramePlayerChildren(
                (index + 1).toString(),
                (metadata.frames.length).toString(),
              ),
            ),
            Text(
              context.l10n.ugoiraFramePlayerChildren2(
                ((_position / 1000).toStringAsFixed(1)).toString(),
                ((metadata.durationMs / 1000).toStringAsFixed(1)).toString(),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
