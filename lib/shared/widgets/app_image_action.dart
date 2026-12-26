import 'package:material_ui/material_ui.dart';

import '../theme/app_press.dart';
import 'app_loading.dart';

/// A compact image toolbar action with a full 48px touch target.
class AppImageAction extends StatelessWidget {
  const AppImageAction({
    required this.label,
    required this.tooltip,
    required this.icon,
    required this.onPressed,
    this.busy = false,
    this.onLongPress,
    super.key,
  });

  final String label, tooltip;
  final Widget icon;
  final bool busy;
  final VoidCallback? onPressed, onLongPress;

  @override
  Widget build(BuildContext context) => Tooltip(
    message: tooltip,
    triggerMode: TooltipTriggerMode.manual,
    child: TextButton(
      onPressed: busy ? null : onPressed,
      onLongPress: busy ? null : onLongPress,
      style: TextButton.styleFrom(
        minimumSize: const Size(48, 48),
        padding: const EdgeInsets.fromLTRB(2, 11, 2, 0),
        foregroundColor: Colors.white,
        disabledForegroundColor: Colors.white38,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ).withoutPressOverlay(),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (busy)
            const AppInlineProgress(size: 20, onDark: true)
          else
            Opacity(
              opacity: onPressed == null ? .5 : 1,
              child: SizedBox.square(dimension: 20, child: icon),
            ),
          const SizedBox(height: 4),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 9,
              height: 13 / 9,
              fontWeight: FontWeight.w400,
              color: onPressed == null && !busy
                  ? Colors.white38
                  : Colors.white60,
            ),
          ),
        ],
      ),
    ),
  );
}
