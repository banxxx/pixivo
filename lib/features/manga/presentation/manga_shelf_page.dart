import 'package:material_ui/material_ui.dart';

import '../../reading_shelf/domain/shelf_entry.dart';
import '../../reading_shelf/presentation/reading_shelf_page.dart';

/// Preserve old links; both local media now share the local tab.
class MangaShelfPage extends StatelessWidget {
  const MangaShelfPage({
    this.initialNovels = false,
    this.initialTab,
    super.key,
  });
  final bool initialNovels;
  final ShelfTab? initialTab;
  @override
  Widget build(BuildContext context) =>
      ReadingShelfPage(initialTab: initialTab ?? ShelfTab.local);
}
