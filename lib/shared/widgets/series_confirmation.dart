import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../app/theme/app_theme.dart';
import '../theme/collection_style.dart';
import 'app_frosted_modal_surface.dart';
import 'app_glyph.dart';

/// Only the presentation is shared. The host checks the series and account scope.
class SeriesConfirmation extends StatelessWidget {
  const SeriesConfirmation({
    required this.keyPrefix,
    required this.login,
    required this.title,
    required this.description,
    required this.confirmLabel,
    super.key,
  });
  final String keyPrefix, title, description, confirmLabel;
  final bool login;
  @override
  Widget build(BuildContext context) {
    final actions = AppActionColors.of(context);
    final safe = MediaQuery.viewPaddingOf(context);
    final large = MediaQuery.textScalerOf(context).scale(14) > 21;
    Widget action(bool yes) => SizedBox(
      width: double.infinity,
      child: FilledButton(
        key: ValueKey(yes ? '$keyPrefix-confirm' : '$keyPrefix-cancel'),
        onPressed: () => Navigator.pop(context, yes),
        style: CollectionStyle.button(
          context,
          secondary: !yes,
          destructive: yes && !login,
          size: 14,
        ),
        child: Text(
          yes ? confirmLabel : context.l10n.cancel,
          textAlign: TextAlign.center,
        ),
      ),
    );
    final content = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: login
                ? actions.soft
                : CollectionStyle.warningSurface(context),
            borderRadius: BorderRadius.circular(16),
          ),
          alignment: Alignment.center,
          child: login
              ? Icon(Icons.help_outline, color: actions.onSoft, size: 22)
              : AppGlyphIcon(
                  AppGlyph.triangleAlert,
                  color: CollectionStyle.warning(context),
                  size: 22,
                ),
        ),
        const SizedBox(height: 16),
        Text(
          title,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 20,
            height: 1.45,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 16),
        Text(
          description,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 13,
            height: 1.6,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
    return Padding(
      padding: EdgeInsets.symmetric(vertical: math.max(safe.top, safe.bottom)),
      child: Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        constraints: const BoxConstraints(maxWidth: 340),
        insetPadding: const EdgeInsets.symmetric(horizontal: 25, vertical: 24),
        child: AppFrostedModalSurface(
          elevatedFrost: true,
          child: large
              ? Padding(
                  key: ValueKey('$keyPrefix-confirm-dialog'),
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(child: SingleChildScrollView(child: content)),
                      const SizedBox(height: 16),
                      action(false),
                      const SizedBox(height: 12),
                      action(true),
                    ],
                  ),
                )
              : SingleChildScrollView(
                  child: ConstrainedBox(
                    key: ValueKey('$keyPrefix-confirm-dialog'),
                    constraints: const BoxConstraints(minHeight: 300),
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          content,
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              Expanded(child: action(false)),
                              const SizedBox(width: 12),
                              Expanded(child: action(true)),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
        ),
      ),
    );
  }
}
