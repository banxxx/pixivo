import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/widgets/app_glyph.dart';
import '../../search/presentation/search_novel_results.dart';
import '../../search/presentation/search_style.dart';
import '../domain/novel.dart';
import 'novel_browse_page.dart';
import 'novel_connection_recovery_notice.dart';

class NovelRecommendationsPage extends StatelessWidget {
  const NovelRecommendationsPage({super.key});
  @override
  Widget build(BuildContext context) => Theme(
    data: searchTheme(context),
    child: Scaffold(
      appBar: AppBar(
        toolbarHeight: 52,
        leadingWidth: 48,
        titleSpacing: 0,
        centerTitle: false,
        leading: IconButton(
          key: const ValueKey('nd-more-back'),
          tooltip: context.l10n.back,
          onPressed: () =>
              context.canPop() ? context.pop() : context.go('/novels'),
          icon: const AppGlyphIcon(AppGlyph.chevronLeft, size: 22),
        ),
        title: Text(
          context.l10n.novelDiscoveryTitle,
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
        ),
      ),
      body: Stack(
        children: [
          SafeArea(
            top: false,
            child: NovelFeedList(
              moreLabelSize: 10,
              query: const NovelQuery(),
              itemBuilder: (_, novel) => SearchNovelRow.discovery(novel: novel),
            ),
          ),
          NovelConnectionRecoveryNotice(
            query: const NovelQuery(),
            buttonKey: const ValueKey('novel-recommended-connection-refresh'),
          ),
        ],
      ),
    ),
  );
}
