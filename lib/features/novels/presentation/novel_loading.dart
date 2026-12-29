import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/widgets/app_loading.dart';

class NovelListSkeleton extends StatelessWidget {
  const NovelListSkeleton({this.horizontalPadding = 16, super.key});
  final double horizontalPadding;

  @override
  Widget build(BuildContext context) => AppSkeleton(
    label: context.l10n.novelListLoading,
    child: Padding(
      padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
      child: Column(
        children: [
          for (var i = 0; i < 5; i++)
            SizedBox(
              key: ValueKey('novel-skeleton-row-$i'),
              height: 96,
              child: Row(
                children: [
                  AppSkeletonBlock(
                    key: ValueKey('novel-skeleton-cover-$i'),
                    width: 56,
                    height: 76,
                    radius: 6,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        AppSkeletonBlock(
                          key: ValueKey('novel-skeleton-title-$i'),
                          width: [110.0, 53.0, 53.0, 27.0, 110.0][i],
                        ),
                        const SizedBox(height: 3),
                        AppSkeletonBlock(
                          width: [26.0, 30.0, 20.0, 20.0, 26.0][i],
                        ),
                        const SizedBox(height: 3),
                        const Row(
                          children: [
                            _SkeletonTag(),
                            SizedBox(width: 5),
                            _SkeletonTag(),
                          ],
                        ),
                        const SizedBox(height: 3),
                        const AppSkeletonBlock(width: 71),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  const AppSkeletonBlock(width: 12),
                ],
              ),
            ),
        ],
      ),
    ),
  );
}

class _SkeletonTag extends StatelessWidget {
  const _SkeletonTag();
  @override
  Widget build(BuildContext context) => const AppSkeletonBlock(
    width: 33,
    height: 18,
    radius: 999,
    surface: true,
    child: Center(child: AppSkeletonBlock(width: 19)),
  );
}

class NovelOtherWorksSkeleton extends StatelessWidget {
  const NovelOtherWorksSkeleton({this.fullPage = false, super.key});
  final bool fullPage;

  @override
  Widget build(BuildContext context) {
    Widget card(int i) => AppSkeletonBlock(
      key: ValueKey('novel-others-skeleton-card-$i'),
      height: 72,
      radius: 12,
      surface: true,
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Row(
          children: [
            AppSkeletonBlock(
              key: ValueKey('novel-others-skeleton-cover-$i'),
              width: 40,
              height: 56,
              surface: fullPage,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const AppSkeletonBlock(width: 44),
                  const SizedBox(height: 2),
                  AppSkeletonBlock(width: i == 0 ? 57 : 62),
                ],
              ),
            ),
          ],
        ),
      ),
    );
    return AppSkeleton(
      label: context.l10n.novelOtherWorksLoading,
      child: LayoutBuilder(
        builder: (context, c) => c.maxWidth < 300
            ? Column(children: [card(0), const SizedBox(height: 8), card(1)])
            : Row(
                children: [
                  Expanded(child: card(0)),
                  const SizedBox(width: 8),
                  Expanded(child: card(1)),
                ],
              ),
      ),
    );
  }
}

class NovelChapterSkeleton extends StatelessWidget {
  const NovelChapterSkeleton({super.key});
  @override
  Widget build(BuildContext context) => AppSkeleton(
    label: context.l10n.novelChaptersLoading,
    child: Column(
      children: [
        for (var i = 0; i < 3; i++) ...[
          if (i > 0) const SizedBox(height: 2),
          SizedBox(
            key: ValueKey('novel-chapter-skeleton-$i'),
            height: 38,
            child: const Padding(
              padding: EdgeInsets.symmetric(horizontal: 8),
              child: Row(
                children: [
                  AppSkeletonBlock(width: 13),
                  SizedBox(width: 10),
                  Flexible(child: AppSkeletonBlock(width: 104)),
                  SizedBox(width: 10),
                  AppSkeletonBlock(width: 33),
                  SizedBox(width: 10),
                  AppSkeletonBlock(width: 13, height: 13),
                ],
              ),
            ),
          ),
        ],
      ],
    ),
  );
}

class NovelDetailSkeleton extends StatelessWidget {
  const NovelDetailSkeleton({super.key});
  @override
  Widget build(BuildContext context) => AppSkeleton(
    label: context.l10n.novelDetailLoading,
    child: ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const AppSkeletonBlock(
              key: ValueKey('novel-detail-skeleton-cover'),
              width: 96,
              height: 128,
              radius: 6,
              surface: true,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(
                    height: 17,
                    child: Row(
                      children: [
                        Flexible(child: AppSkeletonBlock(width: 89)),
                        SizedBox(width: 6),
                        AppSkeletonBlock(
                          width: 31,
                          height: 17,
                          surface: true,
                          child: Center(child: AppSkeletonBlock(width: 19)),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 5),
                  const AppSkeletonBlock(width: 102),
                  const SizedBox(height: 5),
                  const Row(
                    children: [
                      AppSkeletonBlock(width: 24, height: 24, radius: 12),
                      SizedBox(width: 5),
                      AppSkeletonBlock(width: 29),
                      SizedBox(width: 5),
                      AppSkeletonBlock(width: 12),
                      SizedBox(width: 5),
                      Flexible(child: AppSkeletonBlock(width: 37)),
                    ],
                  ),
                  const SizedBox(height: 5),
                  Wrap(
                    spacing: 5,
                    runSpacing: 5,
                    children: [
                      for (var i = 0; i < 3; i++)
                        const AppSkeletonBlock(
                          width: 37,
                          height: 17,
                          radius: 999,
                          surface: true,
                          child: Center(child: AppSkeletonBlock(width: 23)),
                        ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  Wrap(
                    spacing: 10,
                    runSpacing: 4,
                    children: [
                      for (final width in [19.0, 19.0, 15.0])
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const AppSkeletonBlock(width: 12),
                            const SizedBox(width: 3),
                            AppSkeletonBlock(width: width),
                          ],
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        const AppSkeletonBlock(key: ValueKey('novel-detail-skeleton-caption')),
        const SizedBox(height: 8),
        const AppSkeletonBlock(
          key: ValueKey('novel-detail-skeleton-series'),
          height: 50,
          radius: 16,
          surface: true,
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 19),
            child: Row(
              children: [
                AppSkeletonBlock(width: 16, height: 16),
                SizedBox(width: 17),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      AppSkeletonBlock(width: 104),
                      SizedBox(height: 1),
                      AppSkeletonBlock(width: 114),
                    ],
                  ),
                ),
                AppSkeletonBlock(width: 19),
                SizedBox(width: 20),
                AppSkeletonBlock(width: 14, height: 14),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        const SizedBox(
          height: 16,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppSkeletonBlock(width: 27),
              SizedBox(width: 6),
              AppSkeletonBlock(width: 33),
              Spacer(),
              AppSkeletonBlock(width: 37),
            ],
          ),
        ),
        const SizedBox(height: 2),
        const NovelChapterSkeleton(),
        const SizedBox(height: 10),
        const Row(
          children: [
            AppSkeletonBlock(width: 66),
            Spacer(),
            AppSkeletonBlock(width: 37),
          ],
        ),
        const SizedBox(height: 6),
        const NovelOtherWorksSkeleton(fullPage: true),
        const SizedBox(height: 10),
        const Row(
          children: [
            AppSkeletonBlock(width: 43),
            Spacer(),
            AppSkeletonBlock(width: 37),
          ],
        ),
        const SizedBox(height: 5),
        const Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppSkeletonBlock(width: 24, height: 24, radius: 12),
            SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppSkeletonBlock(width: 28),
                  SizedBox(height: 1),
                  AppSkeletonBlock(width: 163),
                ],
              ),
            ),
          ],
        ),
      ],
    ),
  );
}

class NovelDetailSkeletonBottom extends StatelessWidget {
  const NovelDetailSkeletonBottom({super.key});
  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Container(
      key: const ValueKey('novel-detail-skeleton-bottom'),
      decoration: BoxDecoration(
        color: Theme.of(context).brightness == Brightness.dark
            ? Theme.of(context).colorScheme.surfaceContainerLow
            : const Color(0xFFF6F7F9),
        border: Border(
          top: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
        ),
      ),
      padding: EdgeInsets.fromLTRB(
        16,
        2,
        16,
        MediaQuery.paddingOf(context).bottom,
      ),
      child: SizedBox(
        height: 50,
        child: Row(
          children: [
            for (var i = 0; i < 3; i++) ...[
              if (i > 0) const SizedBox(width: 16),
              const Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  AppSkeletonBlock(width: 19, height: 19),
                  SizedBox(height: 2),
                  AppSkeletonBlock(width: 19),
                ],
              ),
            ],
            const Spacer(),
            const SizedBox(
              width: 116,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  AppSkeletonBlock(width: 16, height: 16),
                  SizedBox(width: 7),
                  AppSkeletonBlock(width: 53),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
