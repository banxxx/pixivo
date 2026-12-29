import 'package:material_ui/material_ui.dart';

import '../theme/app_motion.dart';
import '../theme/app_surfaces.dart';
import 'app_button.dart';

Future<T?> showAppBottomSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool isDismissible = true,
  bool enableDrag = true,
  bool showDragHandle = true,
  Color? backgroundColor,
  Color? barrierColor,
}) => showModalBottomSheet<T>(
  context: context,
  builder: builder,
  useRootNavigator: true,
  useSafeArea: true,
  isScrollControlled: true,
  showDragHandle: showDragHandle,
  backgroundColor: backgroundColor,
  isDismissible: isDismissible,
  enableDrag: enableDrag,
  barrierColor: barrierColor ?? AppSurfaces.of(context).scrim,
  sheetAnimationStyle: AppMotion.of(context).modalStyle(context),
);

Future<T?> showAppDialog<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool barrierDismissible = true,
  bool useSafeArea = true,
  Color? barrierColor,
}) => showDialog<T>(
  context: context,
  builder: builder,
  useRootNavigator: true,
  useSafeArea: useSafeArea,
  barrierDismissible: barrierDismissible,
  barrierColor: barrierColor ?? AppSurfaces.of(context).scrim,
  animationStyle: AppMotion.of(context).modalStyle(context),
);

/// Labels and the eventual business operation remain owned by the caller.
Future<bool> showAppConfirmation({
  required BuildContext context,
  required String title,
  required String message,
  required String confirmLabel,
  required String cancelLabel,
  bool destructive = false,
}) async =>
    await showAppDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: Text(title),
        content: Text(message),
        actions: [
          AppButton(
            variant: AppButtonVariant.text,
            onPressed: () => Navigator.pop(context, false),
            child: Text(cancelLabel),
          ),
          AppButton(
            variant: destructive
                ? AppButtonVariant.danger
                : AppButtonVariant.primary,
            onPressed: () => Navigator.pop(context, true),
            child: Text(confirmLabel),
          ),
        ],
      ),
    ) ??
    false;
