import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:photo_view/photo_view.dart';
import 'package:photo_view/photo_view_gallery.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../application/download_action_scope.dart';
import '../application/download_controller.dart';
import '../domain/download_models.dart';
import 'download_labels.dart';

class DownloadViewerPage extends ConsumerStatefulWidget {
  const DownloadViewerPage({
    required this.jobId,
    this.localOnly = false,
    super.key,
  });
  final String jobId;
  final bool localOnly;

  @override
  ConsumerState<DownloadViewerPage> createState() => _DownloadViewerPageState();
}

class _DownloadViewerPageState extends ConsumerState<DownloadViewerPage> {
  List<LocalDownloadPage> _pages = const [];
  bool _loading = true;
  int _index = 0;
  int _generation = 0;

  @override
  void initState() {
    super.initState();
    scheduleMicrotask(_open);
  }

  @override
  void didUpdateWidget(covariant DownloadViewerPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.jobId != oldWidget.jobId) unawaited(_open());
  }

  Future<void> _open() async {
    if (!mounted) return;
    final scope = ref.read(downloadActionScopeProvider);
    final generation = ++_generation;
    setState(() {
      _loading = true;
      _pages = const [];
      _index = 0;
    });
    final pages = await ref
        .read(downloadControllerProvider.notifier)
        .openJob(widget.jobId);
    if (!mounted ||
        generation != _generation ||
        scope != ref.read(downloadActionScopeProvider)) {
      return;
    }
    setState(() {
      _pages = pages;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(downloadActionScopeProvider, (_, _) => unawaited(_open()));
    final state = ref.watch(downloadControllerProvider);
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        leading: BackButton(
          color: Colors.white,
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go(
                widget.localOnly ? '/downloads?offline=true' : '/downloads',
              );
            }
          },
        ),
        title: Text(
          _pages.isEmpty
              ? context.l10n.downloadViewerPageTitle
              : context.l10n.downloadViewerPageTitle2(
                  (_pages[_index].index + 1).toString(),
                  (_index + 1).toString(),
                  (_pages.length).toString(),
                ),
          style: const TextStyle(color: Colors.white),
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: Colors.white))
          : _pages.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      context.l10n.downloadViewerPageChildren,
                      style: TextStyle(color: Colors.white),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      state.error == null
                          ? context.l10n.downloadViewerPageChildren2
                          : downloadFailureLabel(state.error!),
                      style: const TextStyle(color: Colors.white70),
                      textAlign: TextAlign.center,
                    ),
                    TextButton(
                      onPressed: _open,
                      child: Text(context.l10n.downloadViewerPageChild),
                    ),
                  ],
                ),
              ),
            )
          : PhotoViewGallery.builder(
              key: ValueKey((widget.jobId, _generation)),
              itemCount: _pages.length,
              onPageChanged: (index) => setState(() => _index = index),
              builder: (context, index) => PhotoViewGalleryPageOptions(
                imageProvider: FileImage(File.fromUri(_pages[index].uri)),
                semanticLabel: context.l10n.downloadViewerPageSemanticLabel(
                  (_pages[index].index + 1).toString(),
                ),
                minScale: PhotoViewComputedScale.contained,
                initialScale: PhotoViewComputedScale.contained,
                maxScale: PhotoViewComputedScale.covered * 3,
                errorBuilder: (_, _, _) => Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        context.l10n.downloadViewerPageChildren3,
                        style: TextStyle(color: Colors.white),
                      ),
                      TextButton(
                        onPressed: _open,
                        child: Text(context.l10n.downloadViewerPageChild),
                      ),
                    ],
                  ),
                ),
              ),
            ),
    );
  }
}
