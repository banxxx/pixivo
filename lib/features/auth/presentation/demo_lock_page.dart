import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/theme/app_icon_palette.dart';
import '../../../shared/widgets/app_glyph.dart';
import '../../../shared/widgets/app_surface.dart';
import '../../../shared/widgets/app_switch.dart';
import '../application/demo_app_lock.dart';
import 'account_components.dart';

class DemoLockSection extends ConsumerWidget {
  const DemoLockSection({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(demoAppLockProvider);
    final controller = ref.read(demoAppLockProvider.notifier);
    final s = context.l10n;
    return AccountSection(
      title: s.demoLockSection,
      children: [
        AccountRow(
          key: const ValueKey('demo-lock-setting'),
          title: s.accountAppLock,
          subtitle: s.demoLockSettingHint,
          glyph: AppGlyph.lock,
          tone: AppIconTone.sage,
          onTap: () => controller.setEnabled(!state.enabled),
          trailing: AppSwitch(
            key: const ValueKey('demo-lock-switch'),
            value: state.enabled,
            onChanged: controller.setEnabled,
            semanticLabel: s.accountAppLock,
          ),
        ),
        AccountRow(
          key: const ValueKey('demo-biometric-setting'),
          title: s.accountBiometrics,
          subtitle: state.enabled ? s.demoBiometricHint : s.demoLockFirst,
          glyph: AppGlyph.key,
          tone: AppIconTone.violet,
          onTap: state.enabled
              ? () => controller.setBiometric(!state.biometric)
              : null,
          trailing: AppSwitch(
            key: const ValueKey('demo-biometric-switch'),
            value: state.biometric,
            onChanged: state.enabled ? controller.setBiometric : null,
            semanticLabel: s.accountBiometrics,
          ),
        ),
        if (state.enabled)
          AccountRow(
            key: const ValueKey('demo-lock-start'),
            title: s.demoLockNow,
            subtitle: s.demoLockEntryHint,
            glyph: AppGlyph.circleCheck,
            tone: AppIconTone.sky,
            onTap: () async {
              if (ModalRoute.of(context)?.isCurrent != true ||
                  !ref.read(demoAppLockProvider).enabled) {
                return;
              }
              final success = await Navigator.of(context).push<bool>(
                MaterialPageRoute(builder: (_) => const _LockPage()),
              );
              if (context.mounted &&
                  success == true &&
                  ModalRoute.of(context)?.isCurrent == true) {
                ScaffoldMessenger.of(context)
                    .showSnackBar(SnackBar(content: Text(s.demoUnlocked)));
              }
            },
          ),
      ],
    );
  }
}

class _LockPage extends ConsumerStatefulWidget {
  const _LockPage();
  @override
  ConsumerState<_LockPage> createState() => _LockPageState();
}

class _LockPageState extends ConsumerState<_LockPage>
    with WidgetsBindingObserver {
  Timer? _attempt;
  bool _failed = false;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _attempt?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed && _attempt != null) _cancel();
  }

  void _cancel() {
    _attempt?.cancel();
    setState(() => _attempt = null);
  }

  void _verify() {
    if (_attempt != null || ModalRoute.of(context)?.isCurrent != true) return;
    final settings = ref.read(demoAppLockProvider);
    if (!settings.enabled) return;
    setState(
      () => _attempt = Timer(const Duration(milliseconds: 950), () {
        if (!mounted) return;
        if (ModalRoute.of(context)?.isCurrent != true ||
            ref.read(demoAppLockProvider) != settings) {
          _cancel();
          return;
        }
        if (settings.biometric && !_failed) {
          setState(() {
            _failed = true;
            _attempt = null;
          });
        } else {
          _attempt = null;
          Navigator.pop(context, true);
        }
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = context.l10n, c = Theme.of(context).colorScheme;
    final settings = ref.watch(demoAppLockProvider);
    final running = _attempt != null;
    final compact =
        MediaQuery.textScalerOf(context).scale(14) > 21 ||
        MediaQuery.sizeOf(context).height < 700;
    return PopScope(
      canPop: !running,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && running) _cancel();
      },
      child: Scaffold(
        appBar: AppBar(
          toolbarHeight: 52,
          leading: IconButton(
            tooltip: s.back,
            onPressed: running ? _cancel : () => Navigator.pop(context, false),
            icon: const AppGlyphIcon(AppGlyph.chevronLeft, size: 22),
          ),
        ),
        body: SafeArea(
          top: false,
          child: Center(
            child: SingleChildScrollView(
              padding: compact
                  ? const EdgeInsets.symmetric(horizontal: 20, vertical: 8)
                  : const EdgeInsets.fromLTRB(20, 20, 20, 72),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 350),
                child: AppSurface.frosted(
                  emphasized: true,
                  child: Padding(
                    padding: compact
                        ? const EdgeInsets.fromLTRB(16, 16, 16, 8)
                        : const EdgeInsets.fromLTRB(24, 32, 24, 16),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Center(
                          child: Container(
                            height: 64,
                            width: 64,
                            decoration: BoxDecoration(
                              color: c.primaryContainer,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            alignment: Alignment.center,
                            child: running
                                ? const SizedBox.square(
                                    dimension: 28,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : Icon(
                                    settings.biometric
                                        ? Icons.fingerprint
                                        : Icons.lock_outline,
                                    size: 32,
                                    color: c.primary,
                                  ),
                          ),
                        ),
                        SizedBox(height: compact ? 8 : 20),
                        Semantics(
                          header: true,
                          child: Text(
                            s.demoLockTitle,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: compact ? 18 : 24,
                              height: 1.45,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Semantics(
                          liveRegion: true,
                          child: Text(
                            !settings.enabled
                                ? s.demoLockFirst
                                : running
                                ? s.demoVerifying
                                : _failed
                                ? s.demoLockFailed
                                : s.demoLockNote,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 13,
                              height: 1.55,
                              color: _failed && !running
                                  ? c.error
                                  : c.onSurfaceVariant,
                            ),
                          ),
                        ),
                        SizedBox(height: compact ? 12 : 24),
                        FilledButton(
                          key: const ValueKey('demo-verify'),
                          style: FilledButton.styleFrom(
                            minimumSize: const Size.fromHeight(48),
                          ),
                          onPressed: !settings.enabled
                              ? null
                              : running
                              ? _cancel
                              : _verify,
                          child: Text(
                            running
                                ? s.demoCancelVerify
                                : _failed
                                ? s.retry
                                : settings.biometric
                                ? s.demoVerifyBiometric
                                : s.demoVerify,
                          ),
                        ),
                        const SizedBox(height: 6),
                        TextButton(
                          key: const ValueKey('demo-lock-exit'),
                          onPressed: () {
                            _attempt?.cancel();
                            Navigator.pop(context, false);
                          },
                          child: Text(s.demoExitLock),
                        ),
                      ],
                    ),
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
