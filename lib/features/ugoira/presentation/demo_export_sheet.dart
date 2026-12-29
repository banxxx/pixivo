import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/widgets/app_modal.dart';
import '../../downloads/presentation/demo_queue_page.dart';
import '../../../app/theme/app_theme.dart';
import '../../../shared/theme/collection_style.dart';
import '../domain/ugoira.dart';
import 'ugoira_sheets.dart';

enum _Step { settings, encoding, space, done }

/// Presented inside the player's existing account and work guard.
class DemoExportSheet extends StatefulWidget {
  const DemoExportSheet({required this.clip, super.key});
  final UgoiraClip clip;
  @override
  State<DemoExportSheet> createState() => _DemoExportSheetState();
}

class _DemoExportSheetState extends State<DemoExportSheet>
    with WidgetsBindingObserver {
  String format = 'GIF';
  _Step step = _Step.settings;
  bool freed = false, confirming = false, saved = false;
  int progress = 0;
  Timer? timer;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused &&
        step == _Step.encoding &&
        !confirming) {
      timer?.cancel();
      setState(() => step = _Step.settings);
    }
  }

  void _run() {
    timer?.cancel();
    setState(() {
      step = _Step.encoding;
      progress = 0;
    });
    timer = Timer.periodic(const Duration(milliseconds: 150), (tick) {
      if (confirming || ModalRoute.isCurrentOf(context) != true) {
        return;
      }
      setState(() {
        progress++;
        if (progress == 10) {
          tick.cancel();
          step = freed ? _Step.done : _Step.space;
        }
      });
    });
  }

  Future<void> _close() async {
    if (confirming || ModalRoute.isCurrentOf(context) != true) {
      return;
    }
    if (step != _Step.encoding) {
      Navigator.pop(context);
      return;
    }
    setState(() => confirming = true);
    final cancel = await showAppDialog<bool>(
      context: context,
      useSafeArea: false,
      barrierColor: Colors.transparent,
      builder: (_) => const UgoiraCancelDialog(),
    );
    if (!mounted) {
      return;
    }
    setState(() => confirming = false);
    if (cancel == true) {
      timer?.cancel();
      setState(() => step = _Step.settings);
    }
  }

  Future<void> _save() async {
    if (await requestSampleAlbum(context) && mounted) {
      setState(() => saved = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n, clip = widget.clip;
    final details = l.ugoiraExportDuration(
      '${clip.frames.length}',
      (clip.metadata.durationMs / 1000).toStringAsFixed(2),
    );
    Widget line(String title, String value) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: ugoiraText(
              context,
              12,
            ).copyWith(fontWeight: FontWeight.w500),
          ),
          const SizedBox(height: 3),
          Text(value, style: ugoiraText(context, 11, secondary: true)),
        ],
      ),
    );
    return PopScope(
      canPop: step != _Step.encoding,
      onPopInvokedWithResult: (popped, _) {
        if (!popped) {
          _close();
        }
      },
      child: Offstage(
        offstage: confirming,
        child: UgoiraSheet(
          key: const ValueKey('demo-export-sheet'),
          title: switch (step) {
            _Step.settings => l.ugoiraExportTitle,
            _Step.encoding => l.ugoiraExportingTitle,
            _Step.done => l.ugoiraExportComplete,
            _Step.space => l.ugoiraExportFailed,
          },
          subtitle: l.sampleExportNote,
          height: switch (step) {
            _Step.settings => 440,
            _Step.encoding => 286,
            _ => 270,
          },
          onClose: _close,
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 10),
              if (step == _Step.settings) ...[
                Text(l.ugoiraFormatTitle, style: ugoiraText(context, 12)),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final f in ['GIF', 'WebP', 'MP4'])
                      ChoiceChip(
                        key: ValueKey('demo-format-$f'),
                        selected: f == format,
                        showCheckmark: false,
                        label: Text(
                          f,
                          style: TextStyle(
                            fontSize: 12,
                            color: f == format
                                ? AppActionColors.of(context).onSoft
                                : Theme.of(context)
                                      .colorScheme
                                      .onSurfaceVariant,
                          ),
                        ),
                        selectedColor: AppActionColors.of(context).soft,
                        backgroundColor: CollectionStyle.panel(context),
                        shape: const StadiumBorder(),
                        side: f == format && CollectionStyle.dark(context)
                            ? BorderSide(
                                color: AppActionColors.of(context).onSoft,
                              )
                            : BorderSide.none,
                        onSelected: (_) => setState(() => format = f),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                line(l.ugoiraDimensionTitle, '${clip.width} × ${clip.height}'),
                const SizedBox(height: 12),
                line(l.ugoiraDurationTitle, details),
                const SizedBox(height: 12),
                if (format == 'GIF')
                  Text(
                    l.ugoiraTimingHint,
                    style: ugoiraText(context, 10, secondary: true),
                  ),
              ] else if (step == _Step.encoding) ...[
                line('$format · ${progress * 10}%', details),
                LinearProgressIndicator(
                  value: progress / 10,
                  color: AppActionColors.of(context).onSoft,
                  backgroundColor: CollectionStyle.raised(context),
                ),
              ] else if (step == _Step.space)
                line('$format · ${l.sampleDisk}', l.sampleRetryAfterFree)
              else
                line(
                  '$format · $details',
                  saved ? l.sampleSaved : l.sampleEncoded,
                ),
            ],
          ),
          footer: UgoiraActions(
            children: switch (step) {
              _Step.settings => [
                UgoiraAction(
                  label: l.cancel,
                  primary: false,
                  onPressed: _close,
                ),
                UgoiraAction(
                  key: const ValueKey('demo-export-start'),
                  label: '${l.sampleSimulate} $format',
                  onPressed: _run,
                ),
              ],
              _Step.encoding => [
                UgoiraAction(
                  key: const ValueKey('demo-export-cancel'),
                  label: l.ugoiraCancelExport,
                  primary: false,
                  onPressed: _close,
                ),
              ],
              _Step.space => [
                UgoiraAction(
                  label: l.sampleFormat,
                  primary: false,
                  onPressed: () => setState(() => step = _Step.settings),
                ),
                UgoiraAction(
                  key: const ValueKey('demo-export-retry'),
                  label: '${l.sampleFree} · ${l.retry}',
                  onPressed: () {
                    freed = true;
                    _run();
                  },
                ),
              ],
              _Step.done => [
                UgoiraAction(
                  label: l.ugoiraBackPlayer,
                  primary: false,
                  onPressed: _close,
                ),
                UgoiraAction(
                  key: const ValueKey('demo-export-album'),
                  label: saved ? l.done : l.sampleAlbum,
                  onPressed: saved ? _close : _save,
                ),
              ],
            },
          ),
        ),
      ),
    );
  }
}
