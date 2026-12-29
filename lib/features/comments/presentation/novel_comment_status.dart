import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../core/errors/app_failure.dart';
import '../../../shared/widgets/app_glyph.dart';
import 'comment_sheet.dart';
import 'comment_labels.dart';

class NovelCommentStatus extends StatelessWidget {
  const NovelCommentStatus({
    required this.error,
    required this.onRetry,
    super.key,
  });
  final AppFailure? error;
  final Future<void> Function() onRetry;
  @override
  Widget build(BuildContext context) {
    final l = context.l10n, colors = Theme.of(context).colorScheme;
    return LayoutBuilder(
      builder: (_, box) => RefreshIndicator(
        onRefresh: onRetry,
        child: SingleChildScrollView(
          key: const ValueKey('nc-status-scroll'),
          physics: const AlwaysScrollableScrollPhysics(),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: box.maxHeight,
              minWidth: box.maxWidth,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(
                      color: colors.surfaceContainerHighest,
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: AppGlyphIcon(
                        AppGlyph.commentMessage,
                        size: 28,
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    error == null ? l.ncEmptyTitle : l.ncErrorTitle,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 18,
                      height: 1.45,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    error == null
                        ? l.ncEmptyBody
                        : {
                            AppFailureKind.network,
                            AppFailureKind.timeout,
                          }.contains(error!.kind)
                        ? l.ncErrorBody
                        : commentFailureLabel(error),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 10,
                      height: 1.4,
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                  if (error != null) ...[
                    const SizedBox(height: 12),
                    SizedBox(
                      width: 220,

                      child: FilledButton(
                        key: const ValueKey('nc-reload'),
                        style: novelCommentActionStyle(context),
                        onPressed: onRetry,
                        child: Text(l.ncReload),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
