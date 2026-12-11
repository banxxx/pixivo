import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

/// Gates decoration only. Image requests and decoding never depend on this.
class ImageMotionVisibility extends StatefulWidget {
  const ImageMotionVisibility({required this.builder, super.key});

  final Widget Function(BuildContext context, bool animate) builder;

  @override
  State<ImageMotionVisibility> createState() => _ImageMotionVisibilityState();
}

class _ImageMotionVisibilityState extends State<ImageMotionVisibility>
    with WidgetsBindingObserver {
  final _probeKey = GlobalKey();
  final _positions = <ScrollPosition>{};
  bool _visible = true;
  bool _queued = false;
  bool _resumed = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final state = WidgetsBinding.instance.lifecycleState;
    _resumed = state == null || state == AppLifecycleState.resumed;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    for (final position in _positions) {
      position.removeListener(_scheduleVisibility);
    }
    _positions.clear();
    context.visitAncestorElements((element) {
      if (element is StatefulElement && element.state is ScrollableState) {
        _positions.add((element.state as ScrollableState).position);
      }
      return true;
    });
    for (final position in _positions) {
      position.addListener(_scheduleVisibility);
    }
    _scheduleVisibility();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final resumed = state == AppLifecycleState.resumed;
    if (_resumed != resumed) setState(() => _resumed = resumed);
  }

  void _scheduleVisibility() {
    if (_queued) return;
    _queued = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _queued = false;
      if (!mounted) return;
      final box = _probeKey.currentContext?.findRenderObject();
      if (box is! RenderBox || !box.attached || !box.hasSize) return;
      var visible = box.size.isEmpty == false;
      var rect = MatrixUtils.transformRect(
        box.getTransformTo(null),
        Offset.zero & box.size,
      );
      rect = rect.intersect(Offset.zero & MediaQuery.sizeOf(context));
      RenderObject child = box;
      for (var parent = box.parent; parent != null; parent = parent.parent) {
        if (parent is RenderOffstage && parent.offstage) visible = false;
        final clip = parent.describeApproximatePaintClip(child);
        if (clip != null) {
          rect = rect.intersect(
            MatrixUtils.transformRect(parent.getTransformTo(null), clip),
          );
        }
        child = parent;
      }
      visible = visible && !rect.isEmpty;
      if (_visible != visible) setState(() => _visible = visible);
    });
  }

  @override
  Widget build(BuildContext context) {
    final animate =
        !MediaQuery.disableAnimationsOf(context) &&
        TickerMode.valuesOf(context).enabled &&
        (ModalRoute.isCurrentOf(context) ?? true) &&
        _resumed &&
        _visible;
    return _VisibilityProbe(
      key: _probeKey,
      onGeometry: _scheduleVisibility,
      child: widget.builder(context, animate),
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    for (final position in _positions) {
      position.removeListener(_scheduleVisibility);
    }
    super.dispose();
  }
}

class _VisibilityProbe extends SingleChildRenderObjectWidget {
  const _VisibilityProbe({
    required this.onGeometry,
    required super.child,
    super.key,
  });

  final VoidCallback onGeometry;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderVisibilityProbe(onGeometry);

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderVisibilityProbe renderObject,
  ) {
    renderObject.onGeometry = onGeometry;
  }
}

class _RenderVisibilityProbe extends RenderProxyBox {
  _RenderVisibilityProbe(this.onGeometry);
  VoidCallback onGeometry;

  @override
  void performLayout() {
    super.performLayout();
    onGeometry();
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    super.paint(context, offset);
    onGeometry();
  }
}
