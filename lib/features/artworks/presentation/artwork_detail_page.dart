import 'dart:async';

import 'artwork_detail_content.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../core/errors/app_failure.dart';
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
      loading: () => ArtworkStateScaffold(
        body: const Center(child: CircularProgressIndicator()),
      ),
      error: (error, stackTrace) {
        if (requiresArtworkLogin(error)) {
          return ArtworkStateScaffold(body: const ArtworkLoginMessage());
        }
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
        return ArtworkStateScaffold(
          body: PageMessage(
            title: context.l10n.artworkDetailPageTitle3,
            action: Wrap(
              alignment: WrapAlignment.center,
              children: [
                TextButton(
                  onPressed: () => ref.invalidate(artworkProvider(artworkId)),
                  child: Text(context.l10n.retry),
                ),
                if (!artworkStateCanPop(context))
                  TextButton(
                    onPressed: () => leaveArtworkState(context),
                    child: Text(context.l10n.contentBrowseRecommended),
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
