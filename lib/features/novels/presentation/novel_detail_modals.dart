import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../app/theme/app_theme.dart';
import '../../../shared/theme/artwork_action_theme.dart';
import '../../../shared/theme/collection_style.dart';
import '../../../shared/widgets/app_sheet_close_button.dart';
import '../../../shared/widgets/app_frosted_modal_surface.dart';
import '../../../shared/widgets/app_modal.dart';
import '../../../shared/widgets/app_action_feedback.dart';
import '../../auth/application/auth_providers.dart';
import '../../auth/application/auth_state.dart';
import '../../auth/application/login_recovery.dart';
import '../../auth/presentation/login_recovery_dialog.dart';
import '../../content_control/application/content_control_providers.dart';
import '../application/novel_action_scope.dart';
import '../application/novel_providers.dart';
import '../domain/novel.dart';

class NovelModalGuard extends ConsumerStatefulWidget {
  const NovelModalGuard({required this.novel, required this.child, super.key});
  final Novel novel;
  final Widget child;
  @override
  ConsumerState<NovelModalGuard> createState() => _NovelModalGuardState();
}

class _NovelModalGuardState extends ConsumerState<NovelModalGuard> {
  late final _scope = ref.read(novelActionScopeProvider);
  bool _closing = false;
  @override
  Widget build(BuildContext context) {
    final stale =
        _scope != ref.watch(novelActionScopeProvider) ||
        ref.watch(novelGateProvider(widget.novel)) != null;
    if (stale && !_closing) {
      _closing = true;
      final route = ModalRoute.of(context);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || route == null || !route.isActive) return;
        if (route.isCurrent) {
          Navigator.of(context).pop();
        } else {
          Navigator.of(context).removeRoute(route);
        }
      });
    }
    return stale ? const SizedBox.shrink() : widget.child;
  }
}

Future<void> requestNovelLogin(
  BuildContext context,
  WidgetRef ref,
  Novel novel,
) async {
  if (ref.read(authStateProvider).phase == AuthPhase.requiresLogin &&
      novel.visible &&
      novel.xRestrict == 0 &&
      GoRouter.of(context).routerDelegate.currentConfiguration.uri.path ==
          '/novels/${Uri.encodeComponent(novel.id)}') {
    await _recoverNovelLogin(context, ref, novel);
    return;
  }
  final scope = ref.read(novelActionScopeProvider);
  final result = await showAppDialog<bool>(
    context: context,
    barrierColor: ArtworkActionTheme.scrim(context),
    useSafeArea: false,
    builder: (_) => NovelModalGuard(
      novel: novel,
      child: const ArtworkActionTheme(child: NovelLoginDialog()),
    ),
  );
  if (result == true &&
      context.mounted &&
      scope == ref.read(novelActionScopeProvider) &&
      ref.read(novelGateProvider(novel)) == null) {
    await context.push(
      Uri(
        path: '/login',
        queryParameters: {'next': '/novels/${Uri.encodeComponent(novel.id)}'},
      ).toString(),
    );
  }
}

Future<void> _recoverNovelLogin(
  BuildContext context,
  WidgetRef ref,
  Novel novel,
) async {
  final router = GoRouter.of(context);
  final location = router.routerDelegate.currentConfiguration.uri.path;
  // Recovery can retain only an already readable public detail on its own route.
  if (location != '/novels/${Uri.encodeComponent(novel.id)}' ||
      !novel.visible ||
      novel.xRestrict != 0 ||
      ref.read(novelGateProvider(novel)) != null) {
    return;
  }
  final container = ProviderScope.containerOf(context);
  final controller = container.read(loginRecoveryProvider.notifier);
  final id = controller.begin(location);
  if (id == null) return;
  final messenger = ScaffoldMessenger.maybeOf(context);
  final l = context.l10n;
  final route = ModalRoute.of(context);
  final repositorySubscription = container.listen(novelRepositoryProvider, (
    old,
    next,
  ) {
    if (!identical(old, next)) controller.invalidate();
  });
  final gateSubscription = container.listen(novelGateProvider(novel), (
    _,
    next,
  ) {
    if (next != null && next != ArtworkContentGate.restoring) {
      scheduleMicrotask(() {
        if (route?.isActive == true &&
            identical(container.read(loginRecoveryProvider)?.id, id)) {
          controller.invalidate();
        }
      });
    }
  });
  // A route change ends this lease and cancels only its own pending transaction.
  void checkLocation() {
    if (router.routerDelegate.currentConfiguration.uri.path != location) {
      controller.invalidate();
    }
  }

  router.routerDelegate.addListener(checkLocation);
  try {
    final result = await showAppDialog<LoginRecoveryPhase>(
      context: context,
      barrierColor: ArtworkActionTheme.scrim(context),
      useSafeArea: false,
      barrierDismissible: false,
      builder: (_) => LoginRecoveryDialog(recoveryId: id),
    );
    final recovery = container.read(loginRecoveryProvider);
    final account = container.read(authStateProvider);
    final valid =
        identical(recovery?.id, id) &&
        controller.retains(location, account) &&
        route?.isCurrent == true &&
        router.routerDelegate.currentConfiguration.uri.path == location;
    if (valid &&
        {
          LoginRecoveryPhase.cancelled,
          LoginRecoveryPhase.completed,
        }.contains(result)) {
      // Let the account-scoped global feedback cleanup finish before publishing.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          // The initiating button can be rebuilt while the route stays active.
          if (messenger == null ||
              !messenger.mounted ||
              route?.isCurrent != true ||
              container.read(authStateProvider).accountEpoch !=
                  account.accountEpoch ||
              router.routerDelegate.currentConfiguration.uri.path != location) {
            return;
          }
          presentAppActionFeedback(
            messenger,
            appActionFeedback(
              backgroundColor: AppActionFeedback.surface(messenger.context),
              margin: const EdgeInsets.fromLTRB(16, 0, 16, 5),
              message: result == LoginRecoveryPhase.cancelled
                  ? l.loginRecoveryCancelled
                  : l.loginRecoveryCompleted,
            ),
          );
        });
        WidgetsBinding.instance.scheduleFrame();
      });
    }
  } finally {
    repositorySubscription.close();
    gateSubscription.close();
    router.routerDelegate.removeListener(checkLocation);
    controller.finish(id);
  }
}

class NovelLoginDialog extends StatelessWidget {
  const NovelLoginDialog({super.key});
  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final safe = MediaQuery.viewPaddingOf(context);
    final large = MediaQuery.textScalerOf(context).scale(14) > 21;
    Widget action(bool confirm) => SizedBox(
      height: large ? 64 : 48,
      child: FilledButton(
        key: ValueKey(confirm ? 'novel-login-confirm' : 'novel-login-cancel'),
        onPressed: () => Navigator.pop(context, confirm),
        style: CollectionStyle.button(context, secondary: !confirm, size: 14),
        child: Text(confirm ? l.novelGoLogin : l.cancel),
      ),
    );
    return Padding(
      padding: EdgeInsets.symmetric(vertical: math.max(safe.top, safe.bottom)),
      child: Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        constraints: const BoxConstraints(maxWidth: 340),
        insetPadding: const EdgeInsets.symmetric(horizontal: 25, vertical: 24),
        child: AppFrostedModalSurface(
          elevatedFrost: true,
          child: SingleChildScrollView(
            child: ConstrainedBox(
              key: const ValueKey('novel-login-dialog'),
              constraints: const BoxConstraints(minHeight: 300),
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: AppActionColors.of(context).soft,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Icon(
                        Icons.help_outline,
                        color: AppActionColors.of(context).onSoft,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      l.novelBookmarkLoginTitle,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 20,
                        height: 1.45,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      l.novelBookmarkLoginBody,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13,
                        height: 1.6,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 16),
                    if (large) ...[
                      action(false),
                      const SizedBox(height: 12),
                      action(true),
                    ] else
                      Row(
                        children: [
                          Expanded(child: action(false)),
                          const SizedBox(width: 12),
                          Expanded(child: action(true)),
                        ],
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class NovelSheetShell extends StatelessWidget {
  const NovelSheetShell({
    required this.title,
    required this.subtitle,
    required this.body,
    required this.footer,
    this.bodyFooter,
    this.height = 504,
    this.collection = false,
    this.detailEditor = false,
    this.roomyHeader = false,
    this.compactTitle = false,
    this.closeEnabled = true,
    this.headerAction,
    super.key,
  });
  final String title, subtitle;
  final Widget body;
  final Widget? footer;
  final Widget? bodyFooter;
  final double height;
  final bool collection, compactTitle, closeEnabled;
  final bool roomyHeader, detailEditor;
  final Widget? headerAction;
  @override
  Widget build(BuildContext context) {
    final m = MediaQuery.of(context);
    final large = m.textScaler.scale(14) > 21;
    final editingCollection = collection && m.viewInsets.bottom > 0;
    final stackAction = detailEditor && (large || m.size.width < 350);
    final scrollFooter =
        bodyFooter != null &&
        m.size.height - m.viewInsets.bottom - m.padding.vertical <
            320 + m.textScaler.scale(12) * 8;
    final spacious = roomyHeader && !large && m.viewInsets.bottom == 0;
    final available = math.max(
      160.0,
      m.size.height - m.padding.top - m.viewInsets.bottom,
    );
    return Padding(
      padding: EdgeInsets.only(bottom: m.viewInsets.bottom),
      child: AppFrostedModalSurface(
        sheet: true,
        elevatedFrost: collection,
        child: SizedBox(
          width: double.infinity,
          height: math.min(large ? available : height, available),
          child: Column(
            children: [
              SizedBox(
                height: editingCollection ? 14 : 22,
                child: Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: collection
                          ? Theme.of(context).colorScheme.outlineVariant
                          : const Color(0xFFE1E4E8),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: spacious ? 10 : 0,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize:
                                  compactTitle ||
                                      editingCollection ||
                                      stackAction
                                  ? 17
                                  : 24,
                              height: 1.45,
                              fontWeight: collection && !detailEditor
                                  ? FontWeight.w400
                                  : FontWeight.w600,
                            ),
                          ),
                          if (spacious) const SizedBox(height: 12),
                          Text(
                            subtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 10,
                              height: 1.4,
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (!stackAction) ?headerAction,
                    AppSheetCloseButton(
                      elevatedFrost: collection,
                      buttonKey: const ValueKey('novel-sheet-close'),
                      tooltip: context.l10n.cancel,
                      onPressed: closeEnabled
                          ? () => Navigator.pop(context)
                          : null,
                    ),
                  ],
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: EdgeInsets.symmetric(
                    horizontal: roomyHeader ? 20 : 16,
                    vertical: 8,
                  ),
                  child: scrollFooter
                      ? Column(
                          children: [
                            body,
                            const SizedBox(height: 12),
                            bodyFooter!,
                          ],
                        )
                      : stackAction && headerAction != null
                      ? Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            body,
                            Align(
                              alignment: AlignmentDirectional.centerEnd,
                              child: headerAction,
                            ),
                          ],
                        )
                      : body,
                ),
              ),
              if (!scrollFooter && bodyFooter != null) bodyFooter!,
              if (footer != null)
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    roomyHeader ? 20 : 16,
                    4,
                    roomyHeader ? 20 : 16,
                    editingCollection ? 8 : math.max(34, m.padding.bottom),
                  ),
                  child: footer,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
