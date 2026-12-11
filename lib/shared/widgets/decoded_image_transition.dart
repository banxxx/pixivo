import 'package:material_ui/material_ui.dart';

import 'app_image_placeholder.dart';
import 'image_motion_visibility.dart';

/// Created only after a decoded frame. Identity belongs to the parent Image.
class DecodedImageTransition extends StatefulWidget {
  const DecodedImageTransition({
    required this.child,
    required this.synchronous,
    required this.placeholder,
    super.key,
  });
  final Widget child;
  final Widget placeholder;
  final bool synchronous;

  @override
  State<DecodedImageTransition> createState() => _DecodedImageTransitionState();
}

class _DecodedImageTransitionState extends State<DecodedImageTransition> {
  late bool _finished = widget.synchronous;

  void _finish() {
    if (mounted && !_finished) setState(() => _finished = true);
  }

  @override
  Widget build(BuildContext context) => _finished
      ? widget.child
      : ImageMotionVisibility(
          builder: (context, animate) => _Fade(
            animate: animate,
            placeholder: widget.placeholder,
            onFinished: _finish,
            child: widget.child,
          ),
        );
}

class _Fade extends StatefulWidget {
  const _Fade({
    required this.animate,
    required this.child,
    required this.placeholder,
    required this.onFinished,
  });
  final bool animate;
  final Widget child;
  final Widget placeholder;
  final VoidCallback onFinished;

  @override
  State<_Fade> createState() => _FadeState();
}

class _FadeState extends State<_Fade> with SingleTickerProviderStateMixin {
  AnimationController? _fade;
  bool _finishQueued = false;

  void _finished() {
    if (_finishQueued) return;
    _finishQueued = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.onFinished();
    });
  }

  @override
  void initState() {
    super.initState();
    if (widget.animate) {
      _fade =
          AnimationController(vsync: this, duration: AppImagePlaceholder.fade)
            ..addStatusListener((status) {
              if (status == AnimationStatus.completed) _finished();
            });
      _fade!.forward();
    } else {
      _finished();
    }
  }

  @override
  void didUpdateWidget(_Fade oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.animate) {
      _fade?.dispose();
      _fade = null;
      _finished();
    }
    // Completion or reduced motion is terminal for this decoded image.
  }

  @override
  Widget build(BuildContext context) {
    final fade = _fade;
    if (fade == null) return widget.child;
    return AnimatedBuilder(
      animation: fade,
      builder: (context, child) => fade.isCompleted
          ? child!
          : Stack(
              fit: StackFit.expand,
              children: [
                widget.placeholder,
                Opacity(
                  opacity: Curves.easeOut.transform(fade.value),
                  child: child,
                ),
              ],
            ),
      child: widget.child,
    );
  }

  @override
  void dispose() {
    _fade?.dispose();
    super.dispose();
  }
}
