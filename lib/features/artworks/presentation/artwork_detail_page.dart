import 'dart:async';

import 'artwork_detail_content.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../core/errors/app_failure.dart';
import '../../../shared/theme/collection_style.dart';
import '../../../shared/widgets/app_glyph.dart';
import '../../../shared/widgets/page_header.dart';
import '../../history/application/history_controller.dart';
import '../../content_control/application/content_control_providers.dart';
import '../../content_control/presentation/artwork_content_guard.dart';
import '../../content_control/presentation/artwork_sensitive_dialog.dart';
import '../application/artwork_account_scope.dart';
import '../application/artwork_providers.dart';
import '../domain/artwork_detail.dart';
import 'widgets/artwork_login_message.dart';
import 'widgets/artwork_state_page.dart';

class ArtworkDetailPage extends ConsumerStatefulWidget {
  const ArtworkDetailPage({required this.artworkId, super.key});

  final String artworkId;

  @override
  ConsumerState<ArtworkDetailPage> createState() => _ArtworkDetailPageState();
}

class _ArtworkDetailPageState extends ConsumerState<ArtworkDetailPage> {
  (ArtworkAccountScope, String)? _recordedVisit;
  (ArtworkAccountScope, String)? _promptedSensitive;

  void _requestSensitiveConfirmation(ArtworkDetail detail) {
    final identity = (ref.read(artworkAccountScopeProvider), detail.artwork.id);
    if (_promptedSensitive == identity) return;
    _promptedSensitive = identity;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted ||
          ModalRoute.of(context)?.isCurrent != true ||
          identity.$1 != ref.read(artworkAccountScopeProvider) ||
          widget.artworkId != detail.artwork.id ||
          ref.read(artworkContentGateProvider(detail.artwork)) !=
              ArtworkContentGate.sensitive) {
        return;
      }
      final result = await showSensitiveArtworkDialog(
        context,
        ref,
        detail.artwork,
        leaveLabel: artworkStateCanPop(context)
            ? context.l10n.contentBackPrevious
            : context.l10n.contentBrowseRecommended,
      );
      if (mounted &&
          result == false &&
          identity.$1 == ref.read(artworkAccountScopeProvider)) {
        leaveArtworkState(context);
      }
    });
  }

  void _recordDisplayedArtwork(ArtworkDetail detail) {
    final scope = ref.read(artworkAccountScopeProvider);
    final visit = (scope, detail.artwork.id);
    if (ModalRoute.of(context)?.isCurrent == false || _recordedVisit == visit) {
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted ||
          ModalRoute.of(context)?.isCurrent == false ||
          _recordedVisit == visit ||
          scope != ref.read(artworkAccountScopeProvider) ||
          widget.artworkId != detail.artwork.id) {
        return;
      }
      _recordedVisit = visit;
      unawaited(
        ref
            .read(historyControllerProvider.notifier)
            .recordArtwork(detail.artwork),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final artworkId = widget.artworkId;
    final artwork = ref.watch(artworkProvider(artworkId));
    return artwork.when(
      skipLoadingOnRefresh: artwork.hasValue,
      loading: () => ArtworkStateScaffold(
        body: const Center(child: CircularProgressIndicator()),
      ),
      error: (error, stackTrace) {
        if (error is AppFailure &&
            (error.kind == AppFailureKind.notFound ||
                error.kind == AppFailureKind.permissionDenied)) {
          return ArtworkStateScaffold(
            onInfo: () => showArtworkUnavailableInfo(context),
            body: ArtworkUnavailableContent(
              artworkId: artworkId,
              kind: error.kind,
            ),
          );
        }
        final l = context.l10n;
        final (icon, hint) = switch (error is AppFailure ? error.kind : null) {
          AppFailureKind.network => (
            AppGlyph.wifiOff,
            l.commentLabelsCommentFailureLabel5,
          ),
          AppFailureKind.timeout => (
            AppGlyph.clock3,
            l.serviceNovelTimeoutBody,
          ),
          AppFailureKind.serviceUnavailable => (
            AppGlyph.cloudOff,
            l.commentLabelsCommentFailureLabel7,
          ),
          AppFailureKind.rateLimited => (AppGlyph.timer, l.failureRateLimited),
          _ => (AppGlyph.circleAlert, null),
        };
        final message = requiresArtworkLogin(error)
            ? const ArtworkLoginMessage()
            : PageMessage(
                glyph: icon,
                title: l.artworkDetailPageTitle3,
                message: hint,
                action: TextButton(
                  onPressed: () => ref.invalidate(artworkProvider(artworkId)),
                  child: Text(l.retry),
                ),
              );
        return ArtworkStateScaffold(
          body: SafeArea(
            top: false,
            child: Column(
              children: [
                Expanded(child: message),
                if (!artworkStateCanPop(context))
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: SizedBox(
                      width: 220,
                      child: TextButton(
                        style: CollectionStyle.button(
                          context,
                          secondary: true,
                          size: 14,
                        ),
                        onPressed: () => leaveArtworkState(context),
                        child: Text(
                          l.contentBrowseRecommended,
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
      data: (item) {
        final gate = ref.watch(artworkContentGateProvider(item.artwork));
        if (gate != null) {
          if (gate == ArtworkContentGate.sensitive) {
            _requestSensitiveConfirmation(item);
          }
          return ArtworkStateScaffold(
            body: Column(
              children: [
                Expanded(
                  child: ArtworkContentGuard(
                    artwork: item.artwork,
                    child: const SizedBox.shrink(),
                  ),
                ),
                if (!artworkStateCanPop(context))
                  SafeArea(
                    top: false,
                    child: TextButton(
                      onPressed: () => leaveArtworkState(context),
                      child: Text(context.l10n.contentBrowseRecommended),
                    ),
                  ),
              ],
            ),
          );
        }
        _promptedSensitive = null;
        _recordDisplayedArtwork(item);
        return ArtworkDetailContent(detail: item);
      },
    );
  }
}
