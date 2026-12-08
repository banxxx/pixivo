import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../application/novel_favorites_providers.dart';
import '../application/novel_tag_job.dart';
import 'novel_favorites_widgets.dart';
import 'novel_tag_components.dart';

class NovelTagProgressPage extends ConsumerWidget {
  const NovelTagProgressPage({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n,
        c = Theme.of(context).colorScheme,
        s = ref.watch(novelTagJobProvider),
        controller = ref.read(novelTagJobProvider.notifier);
    final large = MediaQuery.textScalerOf(context).scale(14) > 21;
    void back() =>
        context.go('/novels/bookmarks/tags?visibility=${s.visibility.name}');
    return PopScope(
      canPop: !s.busy,
      child: Scaffold(
        appBar: novelTagsHeader(
          context,
          title: l.ntTitle,
          back: s.busy ? null : back,
        ),
        bottomNavigationBar: s.started
            ? Container(
                key: const ValueKey('nt-job-bottom'),
                padding: EdgeInsets.fromLTRB(
                  16,
                  4,
                  16,
                  MediaQuery.paddingOf(context).bottom,
                ),
                child: SizedBox(
                  height: large ? 76 : 48,
                  child: s.busy
                      ? FilledButton(
                          key: const ValueKey('nt-stop'),
                          onPressed: s.stopRequested
                              ? null
                              : controller.stopAfterCurrent,
                          child: Text(
                            s.stopRequested ? l.ntStopping : l.ntStop,
                          ),
                        )
                      : Row(
                          children: [
                            Expanded(
                              child: TextButton(
                                key: const ValueKey('nt-job-done'),
                                onPressed: back,
                                child: Text(l.done),
                              ),
                            ),
                            if (s.unresolved)
                              Expanded(
                                child: FilledButton(
                                  key: const ValueKey('nt-job-retry'),
                                  onPressed: controller.retry,
                                  child: Text(
                                    s.uncertain
                                        ? l.nfVerify
                                        : l.ntRetryRemaining,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                ),
                              ),
                          ],
                        ),
                ),
              )
            : null,
        body: s.entries.isEmpty
            ? NovelFavoriteStatus(
                title: l.ntJobEmpty,
                message: l.ntEmptyHint,
                action: l.done,
                onAction: back,
              )
            : Column(
                children: [
                  NovelTagRange(value: s.visibility),
                  const NovelTagBanner(),
                  Padding(
                    key: const ValueKey('nt-job-summary'),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        l.ntProgress(
                          s.tag,
                          s.results.length.toString(),
                          s.entries.length.toString(),
                        ),
                        style: TextStyle(
                          fontSize: 10,
                          color: c.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      children: [
                        if (s.busy) ...[
                          const SizedBox(height: 20),
                          Text(
                            l.ntProgress(
                              s.tag,
                              s.results.length.toString(),
                              s.entries.length.toString(),
                            ),
                            style: const TextStyle(fontSize: 13),
                          ),
                          const SizedBox(height: 14),
                          LinearProgressIndicator(
                            value: s.results.length / s.entries.length,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            l.nfOnlyLoaded,
                            style: const TextStyle(fontSize: 10),
                          ),
                        ] else ...[
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            child: Text(
                              s.remaining.isEmpty
                                  ? l.ntSuccess(s.added.length.toString())
                                  : l.ntResult(
                                      s.added.length.toString(),
                                      s.remaining.length.toString(),
                                    ),
                              key: const ValueKey('nt-job-result'),
                              style: TextStyle(
                                fontSize: 11,
                                color: s.remaining.isEmpty
                                    ? c.primary
                                    : c.error,
                              ),
                            ),
                          ),
                          if (s.uncertain)
                            Text(
                              l.ntUncertain,
                              style: const TextStyle(fontSize: 11),
                            ),
                          if (s.unresolved && !s.uncertain)
                            TextButton(
                              key: const ValueKey('nt-dismiss-known'),
                              onPressed: () {
                                if (controller.dismissKnownFailures()) back();
                              },
                              child: Text(
                                l.ntDismissKnown,
                                textAlign: TextAlign.center,
                                style: const TextStyle(fontSize: 10),
                              ),
                            ),
                          for (final n in s.entries.where(
                            (n) => s.remaining.contains(n.id),
                          )) ...[
                            if (favoriteRevoked(s.errors[n.id]))
                              Padding(
                                key: ValueKey('nt-restricted-${n.id}'),
                                padding: const EdgeInsets.all(24),
                                child: Text(l.nfHidden),
                              )
                            else
                              NovelFavoriteRow(
                                novel: n,
                                onOpen: null,
                                onEdit: null,
                              ),
                            Text(
                              s.results[n.id] == NovelTagOutcome.full
                                  ? l.ntFullItem
                                  : s.results[n.id] == NovelTagOutcome.uncertain
                                  ? l.ntUncertain
                                  : s.results[n.id] == null
                                  ? l.ntNotStarted
                                  : l.nfFailure,
                              style: TextStyle(
                                fontSize: 10,
                                color: c.onSurfaceVariant,
                              ),
                            ),
                            const Divider(height: 1),
                          ],
                        ],
                      ],
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
