import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/widgets/app_glyph.dart';
import '../../../shared/widgets/app_modal.dart';
import '../../downloads/presentation/download_labels.dart';
import '../application/about_providers.dart';
import '../domain/app_release.dart';
import 'system_dialog_components.dart';

class ReleaseUpdateDialog extends ConsumerStatefulWidget {
  const ReleaseUpdateDialog({required this.release, super.key});
  final AppRelease release;
  @override
  ConsumerState<ReleaseUpdateDialog> createState() => _ReleaseDialogState();
}

class _ReleaseDialogState extends ConsumerState<ReleaseUpdateDialog> {
  bool _opening = false, _failed = false;
  Object _operation = Object();
  bool get _active => mounted && ModalRoute.of(context)?.isCurrent == true;

  @override
  void didUpdateWidget(covariant ReleaseUpdateDialog oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.release, widget.release)) _reset();
  }

  void _reset() {
    _operation = Object();
    _opening = false;
    _failed = false;
  }

  Future<void> _open() async {
    if (!_active || _opening) return;
    final route = ModalRoute.of(context)!;
    final release = widget.release;
    final launcher = ref.read(externalLinkLauncherProvider);
    final operation = _operation = Object();
    setState(() {
      _opening = true;
      _failed = false;
    });
    var opened = false;
    try {
      final url = trustedReleaseUri(release.url.toString());
      if (url != null && url.pathSegments.last == release.tag) {
        opened = await launcher(url);
      }
    } catch (_) {
      /* The inline action owns retry feedback. */
    }
    if (!mounted ||
        !identical(operation, _operation) ||
        !identical(release, widget.release) ||
        !identical(launcher, ref.read(externalLinkLauncherProvider)) ||
        !route.isActive) {
      return;
    }
    if (opened) {
      final navigator = Navigator.of(context);
      if (route.isCurrent) {
        navigator.pop();
      } else {
        navigator.removeRoute(route);
      }
      return;
    }
    setState(() {
      _opening = false;
      _failed = true;
    });
  }

  void _notes() {
    if (!_active) return;
    showAppBottomSheet<void>(
      context: context,
      builder: (context) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      context.l10n.releaseFullNotes,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  IconButton(
                    tooltip: context.l10n.close,
                    onPressed: () {
                      if (ModalRoute.of(context)?.isCurrent == true) {
                        Navigator.pop(context);
                      }
                    },
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              SelectableText(
                widget.release.notes.trim().isEmpty
                    ? context.l10n.releaseNoNotes
                    : widget.release.notes,
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(externalLinkLauncherProvider, (_, _) => setState(_reset));
    final s = context.l10n, colors = Theme.of(context).colorScheme;
    final release = widget.release, date = release.publishedAt;
    final operation = _operation;
    void apply(void Function() action) {
      if (_active &&
          identical(operation, _operation) &&
          identical(release, widget.release)) {
        action();
      }
    }

    final size = Theme.of(context).platform == TargetPlatform.android
        ? release.androidPackageBytes
        : null;
    final meta = [
      'Pixivo ${release.tag.replaceFirst(RegExp(r'^v'), '')}',
      if (size != null) downloadBytes(size),
      if (date != null)
        '${date.year.toString().padLeft(4, '0')}.${date.month.toString().padLeft(2, '0')}.${date.day.toString().padLeft(2, '0')}',
    ].join(' · ');
    final lines = release.notes
        .split('\n')
        .map((line) => line.replaceFirst(RegExp(r'^\s*[-*#]+\s*'), '').trim())
        .where((line) => line.isNotEmpty)
        .take(3)
        .toList();
    final large = MediaQuery.textScalerOf(context).scale(10) > 10.1;
    return SystemDialogFrame(
      name: 'release-dialog',
      width: 330,
      height: 350,
      padding: 20,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            key: const ValueKey('release-icon'),
            width: 56,
            height: 56,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: colors.primary,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Text(
              'P',
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 26,
                height: 31 / 26,
                fontWeight: FontWeight.w700,
                color: colors.onPrimary,
              ),
            ),
          ),
          const SizedBox(height: 9),
          SystemDialogTitle(s.releaseNewVersion),
          const SizedBox(height: 9),
          SizedBox(
            width: double.infinity,
            child: Text(
              meta,
              key: const ValueKey('release-meta'),
              style: TextStyle(
                fontSize: 10,
                height: 12 / 10,
                color: colors.onSurfaceVariant,
              ),
            ),
          ),
          const SizedBox(height: 9),
          // The full preview is one generous tap target, including the small link.
          Semantics(
            button: true,
            label: s.releaseFullNotes,
            child: InkWell(
              key: const ValueKey('release-notes-action'),
              onTap: () => apply(_notes),
              child: Column(
                children: [
                  Container(
                    key: const ValueKey('release-notes'),
                    width: double.infinity,
                    constraints: BoxConstraints(
                      minHeight: 90,
                      maxHeight: large ? double.infinity : 90,
                    ),
                    padding: const EdgeInsets.symmetric(
                      vertical: 10,
                      horizontal: 12,
                    ),
                    decoration: BoxDecoration(
                      color: colors.brightness == Brightness.light
                          ? const Color(0xFFF6F7F9)
                          : colors.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (lines.isEmpty)
                          Text(
                            s.releaseNoNotes,
                            style: TextStyle(
                              fontSize: 10,
                              height: 14 / 10,
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        for (var i = 0; i < lines.length; i++) ...[
                          if (i > 0) const SizedBox(height: 7),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Padding(
                                padding: const EdgeInsets.only(top: 2),
                                child: AppGlyphIcon(
                                  AppGlyph.check,
                                  size: 10,
                                  color: colors.primary,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  lines[i],
                                  maxLines: large ? null : 1,
                                  overflow: large
                                      ? null
                                      : TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 10,
                                    height: 18 / 10,
                                    color: colors.onSurfaceVariant,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 9),
                  Text(
                    s.releaseFullNotes,
                    style: TextStyle(
                      fontSize: 10,
                      height: 14 / 10,
                      color: colors.primary,
                    ),
                  ),
                  const SizedBox(height: 9),
                ],
              ),
            ),
          ),
          if (_failed || _opening) ...[
            Semantics(
              liveRegion: true,
              child: Text(
                _failed ? s.releaseOpenFailed : s.releaseOpening,
                key: const ValueKey('release-status'),
                style: const TextStyle(fontSize: 12, height: 1.5),
              ),
            ),
            const SizedBox(height: 12),
          ],
          SystemDialogActions(
            name: 'release',
            gap: 10,
            height: 48,
            fontSize: 12,
            cancelLabel: s.releaseLater,
            confirmLabel: _failed ? s.retry : s.releaseUpdateNow,
            confirmIcon: AppGlyphIcon(
              AppGlyph.download,
              size: 14,
              color: colors.onPrimary,
            ),
            onCancel: () => apply(() => Navigator.pop(context)),
            onConfirm: _opening ? null : () => apply(_open),
          ),
        ],
      ),
    );
  }
}
