import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../artworks/domain/artwork_detail.dart';
import '../../artworks/domain/artwork_page.dart';
import '../application/download_controller.dart';
import '../domain/download_models.dart';
import 'download_labels.dart';

final class DownloadOptions {
  const DownloadOptions({
    required this.quality,
    required this.format,
    required this.fromPage,
    required this.toPage,
  });

  final DownloadQuality quality;
  final DownloadFormat format;
  final int fromPage;
  final int toPage;
}

Future<DownloadOptions?> showDownloadOptions(
  BuildContext context, {
  required ArtworkDetail detail,
  int currentPage = 0,
  DownloadQuality initialQuality = DownloadQuality.original,
}) => showModalBottomSheet<DownloadOptions>(
  context: context,
  useRootNavigator: true,
  isScrollControlled: true,
  useSafeArea: true,
  showDragHandle: true,
  builder: (context) => DownloadOptionsSheet(
    detail: detail,
    currentPage: currentPage,
    initialQuality: initialQuality,
  ),
);

enum _PageRange { all, current, custom }

class DownloadOptionsSheet extends StatefulWidget {
  const DownloadOptionsSheet({
    required this.detail,
    this.currentPage = 0,
    this.initialQuality = DownloadQuality.original,
    super.key,
  });

  final ArtworkDetail detail;
  final int currentPage;
  final DownloadQuality initialQuality;

  @override
  State<DownloadOptionsSheet> createState() => _DownloadOptionsSheetState();
}

class _DownloadOptionsSheetState extends State<DownloadOptionsSheet> {
  late final Map<int, ArtworkPage> _pages;
  late final int _count;
  late final TextEditingController _from;
  late final TextEditingController _to;
  late DownloadQuality _quality;
  DownloadFormat _format = DownloadFormat.jpeg;
  _PageRange _range = _PageRange.all;

  @override
  void initState() {
    super.initState();
    _pages = {for (final page in widget.detail.pages) page.index: page};
    if (_pages.isEmpty) {
      _pages[0] = ArtworkPage(index: 0, images: widget.detail.artwork.images);
    }
    _count = math.max(
      widget.detail.artwork.pageCount ?? 1,
      _pages.keys.reduce(math.max) + 1,
    );
    _from = TextEditingController(text: '1');
    _to = TextEditingController(text: '$_count');
    _quality = widget.initialQuality;
  }

  int? get _first => switch (_range) {
    _PageRange.all => 0,
    _PageRange.current => widget.currentPage,
    _PageRange.custom => (int.tryParse(_from.text.trim()) ?? 0) - 1,
  };

  int? get _last => switch (_range) {
    _PageRange.all => _count - 1,
    _PageRange.current => widget.currentPage,
    _PageRange.custom => (int.tryParse(_to.text.trim()) ?? 0) - 1,
  };

  bool get _validRange {
    final first = _first;
    final last = _last;
    return first != null &&
        last != null &&
        first >= 0 &&
        last < _count &&
        first <= last;
  }

  List<DownloadQuality> get _qualities {
    if (!_validRange) return const [];
    return DownloadQuality.values.where((quality) {
      for (var index = _first!; index <= _last!; index++) {
        final page = _pages[index];
        if (page == null || imageForDownload(page.images, quality) == null) {
          return false;
        }
      }
      return true;
    }).toList();
  }

  void _updateRange(_PageRange value) => setState(() {
    _range = value;
  });

  @override
  void dispose() {
    _from.dispose();
    _to.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final qualities = _qualities;
    final valid = _validRange && qualities.contains(_quality);
    final theme = Theme.of(context);
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        20,
        4,
        20,
        20 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            context.l10n.downloadOptionsSheetChildren,
            style: theme.textTheme.titleLarge,
          ),
          const SizedBox(height: 4),
          Text(
            context.l10n.downloadOptionsSheetChildren2,
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: 20),
          Text(
            context.l10n.downloadOptionsSheetChildren3,
            style: theme.textTheme.titleSmall,
          ),
          const SizedBox(height: 8),
          if (_count == 1)
            Text(context.l10n.downloadOptionsSheetChildren4)
          else ...[
            Wrap(
              spacing: 8,
              children: [
                ChoiceChip(
                  label: Text(context.l10n.all),
                  selected: _range == _PageRange.all,
                  onSelected: (_) => _updateRange(_PageRange.all),
                ),
                ChoiceChip(
                  label: Text(context.l10n.downloadOptionsSheetLabel),
                  selected: _range == _PageRange.current,
                  onSelected: (_) => _updateRange(_PageRange.current),
                ),
                ChoiceChip(
                  label: Text(context.l10n.downloadOptionsSheetLabel2),
                  selected: _range == _PageRange.custom,
                  onSelected: (_) => _updateRange(_PageRange.custom),
                ),
              ],
            ),
            if (_range == _PageRange.custom) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      key: const ValueKey('download-from-page'),
                      controller: _from,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: InputDecoration(
                        labelText: context.l10n.downloadOptionsSheetLabelText,
                        hintText: '1–$_count',
                      ),
                      onChanged: (_) => setState(() {}),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: TextField(
                      key: const ValueKey('download-to-page'),
                      controller: _to,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: InputDecoration(
                        labelText: context.l10n.downloadOptionsSheetLabelText2,
                        hintText: '1–$_count',
                      ),
                      onChanged: (_) => setState(() {}),
                    ),
                  ),
                ],
              ),
            ],
          ],
          const SizedBox(height: 20),
          Text(
            context.l10n.downloadOptionsSheetChildren5,
            style: theme.textTheme.titleSmall,
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final quality in qualities)
                ChoiceChip(
                  label: Text(downloadQualityLabel(quality)),
                  selected: _quality == quality,
                  onSelected: (_) => setState(() => _quality = quality),
                ),
            ],
          ),
          const SizedBox(height: 20),
          Text(
            context.l10n.downloadOptionsSheetChildren6,
            style: theme.textTheme.titleSmall,
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final format in [
                DownloadFormat.jpeg,
                DownloadFormat.png,
                DownloadFormat.webp,
              ])
                ChoiceChip(
                  label: Text(downloadFormatLabel(format)),
                  selected: _format == format,
                  onSelected: (_) => setState(() => _format = format),
                ),
            ],
          ),
          const SizedBox(height: 8),
          if (_format == DownloadFormat.jpeg)
            Text(
              context.l10n.downloadOptionsSheetChildren7,
              style: theme.textTheme.bodySmall,
            ),
          const SizedBox(height: 20),
          if (!_validRange)
            Text(
              context.l10n.downloadOptionsSheetChildren8((_count).toString()),
              style: TextStyle(color: theme.colorScheme.error),
            )
          else if (qualities.isEmpty)
            Text(
              context.l10n.downloadOptionsSheetChildren9,
              style: TextStyle(color: theme.colorScheme.error),
            )
          else if (!qualities.contains(_quality))
            Text(
              context.l10n.storageMissingQuality(
                downloadQualityLabel(_quality),
              ),
              key: const ValueKey('download-missing-quality'),
              style: TextStyle(color: theme.colorScheme.error),
            )
          else
            Text(
              context.l10n.downloadOptionsSheetChildren10(
                (_last! - _first! + 1).toString(),
              ),
            ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              key: const ValueKey('download-confirm'),
              onPressed: !valid
                  ? null
                  : () => Navigator.pop(
                      context,
                      DownloadOptions(
                        quality: _quality,
                        format: _format,
                        fromPage: _first!,
                        toPage: _last!,
                      ),
                    ),
              child: Text(context.l10n.downloadOptionsSheetChild),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            context.l10n.downloadOptionsSheetChildren11,
            style: theme.textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}
