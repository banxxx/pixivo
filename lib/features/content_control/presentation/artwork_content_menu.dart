import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../artworks/domain/artwork.dart';
import 'content_report_sheet.dart';

class ArtworkContentMenu extends StatelessWidget {
  const ArtworkContentMenu({required this.artwork, super.key});
  final Artwork artwork;
  @override
  Widget build(BuildContext context) => IconButton(
    key: const ValueKey('artwork-content-menu'),
    tooltip: context.l10n.artworkContentMenuTooltip,
    icon: const Icon(Icons.more_horiz),
    onPressed: () => showContentReportSheet(context, artwork: artwork),
  );
}
