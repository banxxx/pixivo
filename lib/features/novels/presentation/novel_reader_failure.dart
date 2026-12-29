import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/theme/app_press.dart';
import '../../../core/errors/app_failure.dart';
import '../../../shared/widgets/app_glyph.dart';
import '../application/novel_providers.dart';
import '../application/novel_reader_scope.dart';
import '../domain/novel.dart';
import '../domain/novel_reading.dart';
import 'novel_reader_controls.dart';
import 'novel_widgets.dart';

/// Pending and failed body reads retain a header and request-scoped actions.
class NovelReaderFailure extends ConsumerStatefulWidget {
  const NovelReaderFailure({
    required this.novel,
    required this.request,
    required this.theme,
    super.key,
  });
  final Novel novel;
  final AsyncValue<NovelDocument> request;
  final NovelTheme theme;

  @override
  ConsumerState<NovelReaderFailure> createState() => _NovelReaderFailureState();
}

class _NovelReaderFailureState extends ConsumerState<NovelReaderFailure> {
  late final NovelReaderScope _scope;
  bool _acted = false;

  @override
  void initState() {
    super.initState();
    _scope = ref.read(novelReaderScopeProvider);
  }

  bool get _canAct =>
      mounted &&
      !_acted &&
      ModalRoute.of(context)?.isCurrent == true &&
      ref.read(novelReaderScopeProvider) == _scope &&
      ref.read(novelGateProvider(widget.novel)) == null &&
      identical(
        ref.read(novelDocumentProvider(widget.novel.id)),
        widget.request,
      );

  void _retry() {
    if (!_canAct || widget.request.isLoading || !widget.request.hasError) {
      return;
    }
    setState(() => _acted = true);
    ref.invalidate(novelDocumentProvider(widget.novel.id));
  }

  void _back() {
    if (!_canAct) return;
    setState(() => _acted = true);
    context.pushReplacement('/novels/${widget.novel.id}');
  }

  @override
  Widget build(BuildContext context) => Theme(
    data: novelReaderTheme(context, widget.theme, statusPage: true),
    child: Builder(
      builder: (context) {
        final s = context.l10n, colors = Theme.of(context).colorScheme;
        final buttonText = readerText(
          context,
          14,
          weight: FontWeight.w400,
        ).copyWith(height: 20 / 14);
        final note = switch (widget.request.error) {
          AppFailure(kind: AppFailureKind.network || AppFailureKind.timeout) =>
            null,
          final error => novelFailureLabel(error),
        };
        return PopScope(
          canPop: false,
          onPopInvokedWithResult: (didPop, result) {
            if (!didPop) _back();
          },
          child: Scaffold(
            appBar: AppBar(
              key: const ValueKey('reader-error-header'),
              toolbarHeight: 52,
              leadingWidth: 48,
              titleSpacing: 0,
              title: Padding(
                padding: const EdgeInsets.only(right: 16),
                child: SizedBox(
                  width: double.infinity,
                  child: Text(
                    widget.novel.title,
                    key: const ValueKey('reader-error-title'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: readerText(
                      context,
                      17,
                      weight: FontWeight.w400,
                    ).copyWith(height: 25 / 17),
                  ),
                ),
              ),
              leading: IconButton(
                key: const ValueKey('reader-error-back'),
                tooltip: s.back,
                onPressed: _acted ? null : _back,
                icon: Padding(
                  padding: const EdgeInsets.only(left: 6),
                  child: AppGlyphIcon(
                    AppGlyph.chevronLeft,
                    size: 22,
                    color: colors.onSurface,
                  ),
                ),
              ),
            ),
            body: SafeArea(
              child: widget.request.isLoading
                  ? const Center(
                      key: ValueKey('reader-body-loading'),
                      child: CircularProgressIndicator(),
                    )
                  : ReaderStatus(
                      key: const ValueKey('reader-body-error'),
                      refined: true,
                      title: s.readerBodyFailed,
                      message: s.readerBodyFailureHint(widget.novel.title),
                      icon: AppGlyph.circleAlert,
                      note: note,
                      actions: [
                        FilledButton(
                          key: const ValueKey('reader-body-retry'),
                          style: FilledButton.styleFrom(textStyle: buttonText),
                          onPressed: _acted ? null : _retry,
                          child: Text(
                            s.readerReload,
                            key: const ValueKey('reader-body-retry-text'),
                          ),
                        ),
                        TextButton(
                          key: const ValueKey('reader-body-detail'),
                          style: TextButton.styleFrom(
                            backgroundColor: colors.surfaceContainerLow,
                            foregroundColor: colors.onSurface,
                            minimumSize: const Size(48, 48),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                            textStyle: buttonText,
                          ).withoutPressOverlay(),
                          onPressed: _acted ? null : _back,
                          child: Text(
                            s.readerBackDetail,
                            key: const ValueKey('reader-body-detail-text'),
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        );
      },
    ),
  );
}
