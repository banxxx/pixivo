import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../core/errors/app_failure.dart';
import '../../core/network/rate_limit_clock.dart';
import 'app_glyph.dart';

final class RateLimitStatus {
  RateLimitStatus(AppFailure failure, DateTime now)
    : remaining = failure.retryNotBefore?.difference(now);
  final Duration? remaining;
  bool get waiting => remaining != null && remaining! > Duration.zero;
  bool get ready => remaining != null && !waiting;
  int? get seconds => waiting && remaining! <= const Duration(days: 1)
      ? (remaining!.inMicroseconds / Duration.microsecondsPerSecond).ceil()
      : null;
}

/// Recomputes a display from the original deadline, including after resume.
/// This widget never starts or clears a request.
class RateLimitBuilder extends ConsumerStatefulWidget {
  const RateLimitBuilder({
    required this.failure,
    required this.builder,
    super.key,
  });
  final AppFailure failure;
  final Widget Function(BuildContext, RateLimitStatus) builder;
  @override
  ConsumerState<RateLimitBuilder> createState() => _RateLimitBuilderState();
}

class _RateLimitBuilderState extends ConsumerState<RateLimitBuilder>
    with WidgetsBindingObserver {
  Timer? _timer;
  RateLimitStatus get _status =>
      RateLimitStatus(widget.failure, ref.read(rateLimitClockProvider)());
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _schedule();
  }

  void _schedule() {
    _timer?.cancel();
    if (_status.waiting) _timer = Timer(const Duration(seconds: 1), _tick);
  }

  void _tick() {
    if (!mounted) return;
    setState(() {});
    _schedule();
  }

  @override
  void didUpdateWidget(covariant RateLimitBuilder oldWidget) {
    super.didUpdateWidget(oldWidget);
    _schedule();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _tick();
  }

  @override
  void dispose() {
    _timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _status);
}

class RateLimitEmptyState extends StatelessWidget {
  const RateLimitEmptyState({
    required this.failure,
    required this.onRetry,
    this.keyPrefix = 'rate-limit',
    this.unknownBody,
    super.key,
  });
  final AppFailure failure;
  final VoidCallback onRetry;
  final String keyPrefix;
  final String? unknownBody;

  @override
  Widget build(BuildContext context) => RateLimitBuilder(
    failure: failure,
    builder: (context, status) {
      final l = context.l10n;
      final colors = Theme.of(context).colorScheme;
      final label = status.waiting
          ? status.seconds == null
                ? l.rateLimitLongWait
                : l.rateLimitSeconds(status.seconds!)
          : status.ready
          ? l.rateLimitReload
          : l.rateLimitRetry;
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                key: ValueKey('$keyPrefix-icon'),
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: colors.brightness == Brightness.light
                      ? const Color(0xFFEDF0F5)
                      : colors.surfaceContainerHighest,
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Icon(
                    status.ready ? Icons.refresh : Icons.timer_outlined,
                    size: 28,
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                status.waiting
                    ? l.rateLimitWaitingTitle
                    : status.ready
                    ? l.rateLimitReadyTitle
                    : l.rateLimitUnknownTitle,
                key: ValueKey('$keyPrefix-title'),
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 18,
                  height: 26 / 18,
                  fontWeight: FontWeight.w700,
                  color: colors.onSurface,
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: Text(
                  status.waiting
                      ? l.rateLimitWaitingBody
                      : status.ready
                      ? l.rateLimitReadyBody
                      : unknownBody ?? l.rateLimitUnknownBody,
                  key: ValueKey('$keyPrefix-body'),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 10,
                    height: 1.6,
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Opacity(
                opacity: status.waiting ? .45 : 1,
                child: SizedBox(
                  width: 220,
                  child: FilledButton(
                    key: ValueKey('$keyPrefix-retry'),
                    onPressed: status.waiting ? null : onRetry,
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(220, 48),
                      disabledBackgroundColor: colors.primary,
                      disabledForegroundColor: colors.onPrimary,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      textStyle: Theme.of(context).textTheme.labelLarge!
                          .copyWith(
                            fontSize: 14,
                            height: 20 / 14,
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                    child: Text(label, textAlign: TextAlign.center),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

class RateLimitNotice extends StatelessWidget {
  const RateLimitNotice({
    required this.failure,
    required this.append,
    required this.onRetry,
    required this.keyPrefix,
    this.palette,
    super.key,
  });
  final AppFailure failure;
  final bool append;
  final VoidCallback onRetry;
  final String keyPrefix;
  final ColorScheme? palette;

  @override
  Widget build(BuildContext context) => RateLimitBuilder(
    failure: failure,
    builder: (context, status) {
      final l = context.l10n;
      final colors = palette ?? Theme.of(context).colorScheme;
      return Container(
        key: ValueKey(keyPrefix),
        constraints: const BoxConstraints(minHeight: 64),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: colors.brightness == Brightness.light
              ? const Color(0xFFF6F7F9)
              : colors.surfaceContainerLow,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          children: [
            SizedBox.square(
              key: ValueKey('$keyPrefix-icon'),
              dimension: 16,
              child: AppGlyphIcon(
                AppGlyph.timer,
                size: 16,
                color: colors.onSurfaceVariant,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                append ? l.rateLimitAppendBody : l.rateLimitRefreshBody,
                key: ValueKey('$keyPrefix-body'),
                style: TextStyle(
                  fontSize: 11,
                  height: 17 / 11,
                  color: colors.onSurfaceVariant,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Flexible(
              flex: 0,
              child: TextButton(
                key: ValueKey('$keyPrefix-retry'),
                onPressed: status.waiting ? null : onRetry,
                style: TextButton.styleFrom(
                  minimumSize: const Size(65, 48),
                  padding: EdgeInsets.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  disabledForegroundColor: colors.brightness == Brightness.dark
                      ? const Color(0xFF7F8A9D)
                      : const Color(0xFFA7ADB7),
                  textStyle: Theme.of(context).textTheme.labelLarge!
                      .copyWith(fontSize: 12, fontWeight: FontWeight.w400),
                ),
                child: Text(
                  status.waiting
                      ? status.seconds == null
                            ? l.rateLimitLongWait
                            : l.rateLimitShortSeconds(status.seconds!)
                      : l.rateLimitRetry,
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          ],
        ),
      );
    },
  );
}
