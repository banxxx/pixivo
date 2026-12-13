import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/widgets/app_frosted_modal_surface.dart';
import '../../../shared/widgets/modal_action_session.dart';
import '../application/demo_draft_recovery.dart';

/// Stays inside the original route's lifetime, including on account changes.
class DemoDraftAction<T extends Object> extends ConsumerStatefulWidget {
  const DemoDraftAction({
    required this.target,
    required this.allowed,
    required this.suspend,
    required this.restore,
    this.session,
    super.key,
  });
  final Object target;
  final bool Function() allowed;
  final T Function() suspend;
  final ValueChanged<T> restore;
  final ModalActionSession? session;
  @override
  ConsumerState<DemoDraftAction<T>> createState() => _ActionState<T>();
}

class _ActionState<T extends Object> extends ConsumerState<DemoDraftAction<T>> {
  DemoDraftLease<T>? _lease;
  DialogRoute<DraftDecision>? _dialog;

  void _invalidate() {
    _lease?.clear();
    final route = _dialog;
    if (route == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (route.isActive) route.navigator?.removeRoute(route);
    });
  }

  @override
  void dispose() {
    _invalidate();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant DemoDraftAction<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.target != widget.target) _invalidate();
  }

  Future<void> _start() async {
    final source = ModalRoute.of(context);
    final owner = ref.read(demoDraftOwnerProvider);
    if (owner == null ||
        _lease != null ||
        source?.isCurrent != true ||
        !widget.allowed()) {
      return;
    }
    FocusManager.instance.primaryFocus?.unfocus();
    final session = widget.session;
    final navigator = Navigator.of(context);
    final expired = ValueNotifier(false);
    final lease = _lease = DemoDraftLease<T>(
      owner,
      widget.target,
      widget.suspend(),
      () => expired.value = true,
    );
    session?.beginPreview();
    final route = _dialog = DialogRoute<DraftDecision>(
      context: context,
      useSafeArea: false,
      barrierDismissible: false,
      barrierColor: const Color(0x660B0C0E),
      builder: (context) =>
          _RecoveryPrompt(expired: expired, clear: lease.clear),
    );
    try {
      final choice = await navigator.push(route);
      if (!mounted ||
          source?.isCurrent != true ||
          choice == null ||
          !identical(lease, _lease)) {
        return;
      }
      final lifecycle = WidgetsBinding.instance.lifecycleState;
      final draft = lease.take(
        choice,
        ref.read(demoDraftOwnerProvider),
        widget.target,
        allowed:
            (lifecycle == null || lifecycle == AppLifecycleState.resumed) &&
            widget.allowed(),
      );
      if (draft != null) widget.restore(draft);
    } finally {
      lease.clear();
      _dialog = null;
      _lease = null;
      session?.endPreview();
      // A dialog can still be animating out after its result is delivered.
      await route.completed;
      expired.dispose();
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(demoDraftOwnerProvider, (_, _) => _invalidate());
    if (ref.watch(demoDraftOwnerProvider) == null) {
      return const SizedBox.shrink();
    }
    return TextButton(
      key: const ValueKey('demo-expire'),
      onPressed: _start,
      style: TextButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 8),
        minimumSize: const Size(48, 48),
        textStyle: const TextStyle(fontFamily: 'Noto Sans SC', fontSize: 12),
      ),
      child: Text(context.l10n.demoExpiryAction),
    );
  }
}

class _RecoveryPrompt extends StatefulWidget {
  const _RecoveryPrompt({required this.expired, required this.clear});
  final ValueNotifier<bool> expired;
  final VoidCallback clear;
  @override
  State<_RecoveryPrompt> createState() => _RecoveryPromptState();
}

class _RecoveryPromptState extends State<_RecoveryPrompt> {
  Timer? _login;
  DraftDecision? _result;
  @override
  void initState() {
    super.initState();
    widget.expired.addListener(_expire);
  }

  void _expire() => _finish(DraftDecision.expired);
  void _finish(DraftDecision result) {
    _login?.cancel();
    widget.clear();
    setState(() {
      _login = null;
      _result = result;
    });
  }

  void _cancel() {
    _login?.cancel();
    setState(() => _login = null);
  }

  void _verify() {
    if (_login != null || _result != null) return;
    setState(
      () => _login = Timer(const Duration(milliseconds: 800), () {
        if (!mounted) return;
        if (ModalRoute.of(context)?.isCurrent != true) {
          _cancel();
          return;
        }
        Navigator.pop(context, DraftDecision.sameAccount);
      }),
    );
  }

  @override
  void dispose() {
    widget.expired.removeListener(_expire);
    _login?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.l10n, c = Theme.of(context).colorScheme;
    final waiting = _login != null, done = _result != null;
    final title = done
        ? s.demoDraftCleared
        : waiting
        ? s.demoLoggingIn
        : s.demoExpired;
    final message = switch (_result) {
      DraftDecision.otherAccount => s.demoOtherCleared,
      DraftDecision.expired => s.demoTimeoutCleared,
      _ => waiting ? s.demoCheckingOwner : s.demoDraftNote,
    };
    return PopScope(
      canPop: done,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          if (waiting) {
            _cancel();
          } else {
            Navigator.pop(context, DraftDecision.discard);
          }
        }
      },
      child: SafeArea(
        minimum: EdgeInsets.symmetric(
          vertical: MediaQuery.paddingOf(context).top,
        ),
        child: Dialog(
          backgroundColor: Colors.transparent,
          elevation: 0,
          constraints: const BoxConstraints(maxWidth: 340),
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 25,
            vertical: 24,
          ),
          child: AppFrostedModalSurface(
            child: SingleChildScrollView(
              child: ConstrainedBox(
                key: const ValueKey('demo-recovery-dialog'),
                constraints: const BoxConstraints(minHeight: 300),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 20, 24, 14),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                        child: Container(
                          height: 48,
                          width: 48,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(16),
                            color: c.brightness == Brightness.light
                                ? const Color(0xFFEAF0FF)
                                : c.primaryContainer,
                          ),
                          child: waiting
                              ? const SizedBox.square(
                                  dimension: 22,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : Icon(
                                  done ? Icons.info_outline : Icons.login,
                                  size: 23,
                                  color: c.primary,
                                ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Semantics(
                        header: true,
                        liveRegion: true,
                        child: Text(
                          title,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 20,
                            height: 1.45,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        message,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 13,
                          height: 1.6,
                          color: c.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 16),
                      FilledButton(
                        key: const ValueKey('demo-relogin'),
                        style: FilledButton.styleFrom(
                          minimumSize: const Size.fromHeight(48),
                        ),
                        onPressed: done
                            ? () => Navigator.pop(context, _result)
                            : waiting
                            ? _cancel
                            : _verify,
                        child: Text(
                          done
                              ? s.demoBackEditor
                              : waiting
                              ? s.demoCancelLogin
                              : s.demoSame,
                        ),
                      ),
                      if (!done && !waiting)
                        Wrap(
                          alignment: WrapAlignment.spaceBetween,
                          children: [
                            for (final option in [
                              (DraftDecision.otherAccount, s.demoOther),
                              (DraftDecision.expired, s.demoTimeout),
                              (DraftDecision.discard, s.demoDiscard),
                            ])
                              TextButton(
                                key: ValueKey('demo-${option.$1.name}'),
                                style: TextButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                  ),
                                  minimumSize: const Size(48, 48),
                                  textStyle: const TextStyle(
                                    fontFamily: 'Noto Sans SC',
                                    fontSize: 12,
                                  ),
                                ),
                                onPressed: () =>
                                    option.$1 == DraftDecision.discard
                                    ? Navigator.pop(context, option.$1)
                                    : _finish(option.$1),
                                child: Text(option.$2),
                              ),
                          ],
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
