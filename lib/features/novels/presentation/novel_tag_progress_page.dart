import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../app/theme/app_theme.dart';
import '../../../shared/theme/collection_style.dart';
import '../../../shared/widgets/app_glyph.dart';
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
                          style: CollectionStyle.button(
                            context,
                            secondary: true,
                            size: 12,
                          ),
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
                              child: FilledButton(
                                style: CollectionStyle.button(
                                  context,
                                  secondary: s.unresolved,
                                  size: 12,
                                ),
                                key: const ValueKey('nt-job-done'),
                                onPressed: back,
                                child: Text(l.done),
                              ),
                            ),
                            if (s.unresolved) const SizedBox(width: 10),
                            if (s.unresolved)
                              Expanded(
                                child: FilledButton(
                                  style: CollectionStyle.button(
                                    context,
                                    size: 12,
                                  ),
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
                tags: true,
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
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            s.tag,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 10,
                              color: c.onSurfaceVariant,
                            ),
                          ),
                        ),
                        Text(
                          l.ntOrder,
                          style: TextStyle(
                            fontSize: 10,
                            color: c.onSurfaceVariant,
                          ),
                        ),
                      ],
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
                              s.processed.toString(),
                              s.entries.length.toString(),
                            ),
                            style: const TextStyle(fontSize: 13),
                          ),
                          const SizedBox(height: 14),
                          LinearProgressIndicator(
                            minHeight: 4,
                            borderRadius: BorderRadius.circular(2),
                            backgroundColor: CollectionStyle.raised(context),
                            color: AppActionColors.of(context).onSoft,
                            value: s.processed / s.entries.length,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            s.verifying ? l.ntVerifying : l.ntEditing,
                            style: TextStyle(
                              fontSize: 10,
                              color: c.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 16),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            child: Row(
                              children: [
                                AppGlyphIcon(
                                  AppGlyph.infoOutline,
                                  size: 15,
                                  color: c.onSurfaceVariant,
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    l.ntResumeHint,
                                    style: TextStyle(
                                      fontSize: 10,
                                      color: c.onSurfaceVariant,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ] else ...[
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            child: Row(
                              children: [
                                if (s.remaining.isNotEmpty) ...[
                                  AppGlyphIcon(
                                    AppGlyph.circleAlert,
                                    size: 14,
                                    color: CollectionStyle.warning(context),
                                  ),
                                  const SizedBox(width: 6),
                                ],
                                Expanded(
                                  child: Text(
                                    s.remaining.isEmpty
                                        ? l.ntSuccess(s.added.length.toString())
                                        : l.ntResult(
                                            s.added.length.toString(),
                                            s.remaining.length.toString(),
                                          ),
                                    key: const ValueKey('nt-job-result'),
                                    style: TextStyle(
                                      fontSize: 10,
                                      color: s.remaining.isEmpty
                                          ? AppActionColors.of(context).onSoft
                                          : CollectionStyle.warning(context),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (s.uncertain)
                            Text(
                              l.ntUncertain,
                              style: const TextStyle(fontSize: 11),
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
                                result: true,
                                novel: n,
                                onOpen: null,
                                onEdit: null,
                              ),
                            if (!favoriteRevoked(s.errors[n.id]))
                              Padding(
                                padding: const EdgeInsetsDirectional.only(
                                  start: 68,
                                  bottom: 6,
                                ),
                                child: Text(
                                  s.results[n.id] == NovelTagOutcome.full
                                      ? l.ntFullItem
                                      : s.results[n.id] ==
                                            NovelTagOutcome.uncertain
                                      ? l.ntUnconfirmed
                                      : s.results[n.id] == null
                                      ? l.ntNotStarted
                                      : l.ntNotAdded,
                                  style: TextStyle(
                                    fontSize: 10,
                                    color: c.onSurfaceVariant,
                                  ),
                                ),
                              ),
                            const Divider(height: 1),
                          ],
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
