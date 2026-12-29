import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_theme.dart';
import 'app_press.dart';

class CollectionDialogActions extends StatelessWidget {
  const CollectionDialogActions({
    required this.cancel,
    required this.confirm,
    super.key,
  });

  final Widget cancel;
  final Widget confirm;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.textScalerOf(context).scale(14) > 21) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [cancel, const SizedBox(height: 8), confirm],
      );
    }
    return Row(
      children: [
        Expanded(child: cancel),
        const SizedBox(width: 10),
        Expanded(child: confirm),
      ],
    );
  }
}

/// Shared by saved items, their tag editor and local history.
abstract final class CollectionStyle {
  static bool dark(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark;
  static Color panel(BuildContext context) =>
      dark(context) ? AppColors.commentDarkSurface : const Color(0xFFF6F7F9);
  static Color raised(BuildContext context) => dark(context)
      ? AppColors.commentDarkRaisedSurface
      : const Color(0xFFEDF0F5);
  static Color scrim(BuildContext context) =>
      dark(context) ? const Color(0x40000000) : const Color(0x19171D2B);
  static Color danger(BuildContext context) =>
      dark(context) ? const Color(0xFFBA3041) : const Color(0xFFFF4D4F);
  static Color warning(BuildContext context) =>
      dark(context) ? const Color(0xFFFF929B) : const Color(0xFFC33140);
  static Color warningSurface(BuildContext context) =>
      dark(context) ? const Color(0xFF3B222C) : const Color(0xFFFDECEC);

  static ButtonStyle button(
    BuildContext context, {
    bool secondary = false,
    bool destructive = false,
    double size = 11,
  }) {
    final colors = Theme.of(context).colorScheme;
    final actions = AppActionColors.of(context);
    return FilledButton.styleFrom(
      backgroundColor: secondary
          ? panel(context)
          : destructive
          ? danger(context)
          : actions.fill,
      foregroundColor: secondary
          ? colors.onSurface
          : destructive
          ? Colors.white
          : actions.onFill,
      minimumSize: const Size(48, 48),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      textStyle: Theme.of(context).textTheme.labelLarge!
          .copyWith(fontSize: size, height: 1.45, fontWeight: FontWeight.w400),
    ).withoutPressOverlay();
  }

  static InputDecoration field(
    BuildContext context,
    String hint, {
    bool search = false,
    bool inset = false,
    bool clearable = false,
  }) {
    final edge = OutlineInputBorder(
      borderRadius: BorderRadius.circular(search && !inset ? 12 : 10),
      borderSide: dark(context) && !search
          ? const BorderSide(color: AppColors.commentInputDarkEdge)
          : BorderSide.none,
    );
    return InputDecoration(
      hintText: hint,
      isDense: true,
      filled: true,
      fillColor: search
          ? (inset ? panel(context) : raised(context))
          : dark(context)
          ? AppColors.commentInputDarkBackground
          : panel(context),
      contentPadding: EdgeInsets.fromLTRB(
        search ? 0 : 12,
        10,
        clearable ? 48 : 12,
        10,
      ),
      constraints: BoxConstraints(minHeight: search && inset ? 36 : 40),
      border: edge,
      enabledBorder: edge,
      disabledBorder: edge,
      focusedBorder: edge.copyWith(
        borderSide: BorderSide(color: AppActionColors.of(context).onSoft),
      ),
    );
  }
}
