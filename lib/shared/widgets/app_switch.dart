import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_motion.dart';

/// The design's 44×26 track keeps a separate 48×48 interaction target.
class AppSwitch extends StatefulWidget {
  const AppSwitch({
    required this.value,
    required this.onChanged,
    this.semanticLabel,
    this.disabledOpacity,
    this.mutedWhenDisabled = false,
    this.compact = false,
    this.alignTrackToEnd = false,
    this.inactiveBorder,
    this.trackPadding,
    super.key,
  });

  final bool value;
  final ValueChanged<bool>? onChanged;
  final String? semanticLabel;

  /// Optional opacity for the entire disabled control, including its thumb.
  final double? disabledOpacity;

  /// Preserve the selected thumb position while muting a temporarily paused
  /// setting, such as information suppressed by image-only mode.
  final bool mutedWhenDisabled;
  final bool compact;
  final bool alignTrackToEnd;
  final Color? inactiveBorder;
  final EdgeInsetsGeometry? trackPadding;

  @override
  State<AppSwitch> createState() => _AppSwitchState();
}

class _AppSwitchState extends State<AppSwitch> {
  bool _focused = false;
  bool _highlight = false;
  bool _hovered = false;
  double _dragDistance = 0;

  void _toggle() => widget.onChanged?.call(!widget.value);

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final enabled = widget.onChanged != null;
    final outlined =
        !widget.value &&
        (enabled || widget.disabledOpacity != null) &&
        widget.inactiveBorder != null;
    final motion = AppMotion.of(context);
    final duration = motion.resolve(context, motion.feedback);
    final inactive = colors.brightness == Brightness.light
        ? const Color(0xFFEDF0F5)
        : colors.surfaceContainerHighest;
    final track = widget.value && (enabled || !widget.mutedWhenDisabled)
        ? colors.primary
        : inactive;
    return Semantics(
      label: widget.semanticLabel,
      toggled: widget.value,
      enabled: enabled,
      focusable: enabled,
      focused: _focused,
      onTap: enabled ? _toggle : null,
      child: FocusableActionDetector(
        enabled: enabled,
        includeFocusSemantics: false,
        mouseCursor: enabled
            ? SystemMouseCursors.click
            : SystemMouseCursors.basic,
        shortcuts: const {
          SingleActivator(LogicalKeyboardKey.space): ActivateIntent(),
          SingleActivator(LogicalKeyboardKey.enter): ActivateIntent(),
        },
        actions: {
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              _toggle();
              return null;
            },
          ),
        },
        onFocusChange: (value) => setState(() => _focused = value),
        onShowFocusHighlight: (value) => setState(() => _highlight = value),
        onShowHoverHighlight: (value) => setState(() => _hovered = value),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          excludeFromSemantics: true,
          onTap: enabled ? _toggle : null,
          onHorizontalDragStart: !enabled ? null : (_) => _dragDistance = 0,
          onHorizontalDragUpdate: !enabled
              ? null
              : (details) => _dragDistance += details.primaryDelta ?? 0,
          onHorizontalDragEnd: !enabled
              ? null
              : (details) {
                  final speed = _dragDistance.abs() >= 6
                      ? _dragDistance
                      : details.primaryVelocity ?? 0;
                  if (speed == 0) return;
                  final next = Directionality.of(context) == TextDirection.rtl
                      ? speed < 0
                      : speed > 0;
                  if (next != widget.value) widget.onChanged!(next);
                },
          child: Opacity(
            opacity: !enabled ? widget.disabledOpacity ?? 1 : 1,
            child: SizedBox(
              width: 48,
              height: 48,
              child: Center(
                child: AnimatedContainer(
                  duration: duration,
                  curve: motion.curve,
                  width: widget.compact ? 38 : 48,
                  height: widget.compact ? 24 : 30,
                  padding:
                      widget.trackPadding ??
                      (widget.alignTrackToEnd
                          ? const EdgeInsetsDirectional.only(start: 4)
                          : const EdgeInsets.all(2)),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(17),
                    border: Border.all(
                      color: enabled && _highlight
                          ? colors.primary
                          : Colors.transparent,
                      width: 2,
                      strokeAlign: BorderSide.strokeAlignOutside,
                    ),
                    color: enabled && _hovered
                        ? colors.primary.withValues(alpha: .08)
                        : null,
                  ),
                  child: AnimatedContainer(
                    duration: duration,
                    curve: motion.curve,
                    padding: EdgeInsets.all(widget.compact || outlined ? 2 : 3),
                    decoration: BoxDecoration(
                      border: outlined
                          ? Border.all(
                              color: widget.inactiveBorder!,
                              strokeAlign: BorderSide.strokeAlignInside,
                            )
                          : null,
                      color: enabled || widget.disabledOpacity != null
                          ? track
                          : track.withValues(alpha: .45),
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: AnimatedAlign(
                      duration: duration,
                      curve: motion.curve,
                      alignment: widget.value
                          ? AlignmentDirectional.centerEnd
                          : AlignmentDirectional.centerStart,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color:
                              widget.value &&
                                  (enabled || !widget.mutedWhenDisabled)
                              ? colors.onPrimary
                              : Colors.white,
                          shape: BoxShape.circle,
                        ),
                        child: SizedBox.square(
                          dimension: widget.compact ? 16 : 20,
                        ),
                      ),
                    ),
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
