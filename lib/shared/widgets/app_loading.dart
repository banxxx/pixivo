import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

/// Decorative placeholders are announced once and never expose fake actions.
class AppSkeleton extends StatelessWidget {
  const AppSkeleton({required this.label, required this.child, super.key});
  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    liveRegion: true,
    label: label,
    child: ExcludeSemantics(child: child),
  );
}

/// Static by design: no repeating shimmer when motion is reduced.
class AppSkeletonBlock extends StatelessWidget {
  const AppSkeletonBlock({
    this.width,
    this.height = 12,
    this.radius = 4,
    this.surface = false,
    this.child,
    super.key,
  });
  final double? width;
  final double height, radius;
  final bool surface;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: theme.brightness == Brightness.dark
            ? (surface
                  ? theme.colorScheme.surfaceContainerLow
                  : theme.colorScheme.surfaceContainerHighest)
            : (surface ? const Color(0xFFF6F7F9) : const Color(0xFFEDF0F5)),
        borderRadius: BorderRadius.circular(radius),
      ),
      child: child,
    );
  }
}

enum AppListStatus { refreshing, retained, loadingMore, end }

class AppListStatusNotice extends StatelessWidget {
  const AppListStatusNotice(this.status, {super.key});
  final AppListStatus status;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final refreshing = status == AppListStatus.refreshing;
    final text = switch (status) {
      AppListStatus.refreshing => l.listRefreshing,
      AppListStatus.retained => l.listRefreshRetained,
      AppListStatus.loadingMore => l.listLoadingMore,
      AppListStatus.end => l.listReachedEnd,
    };
    return Semantics(
      liveRegion: status != AppListStatus.retained,
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: refreshing ? 36 : 40),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (refreshing) ...[
                ExcludeSemantics(
                  child: SizedBox.square(
                    dimension: 12,
                    child: MediaQuery.disableAnimationsOf(context)
                        ? Icon(
                            Icons.refresh,
                            size: 12,
                            color: Theme.of(context).colorScheme.primary,
                          )
                        : const CircularProgressIndicator(strokeWidth: 1.5),
                  ),
                ),
                const SizedBox(width: 6),
              ],
              Flexible(
                child: Text(
                  text,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: refreshing ? 9 : 10,
                    height: 1.6,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
