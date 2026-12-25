import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/theme/app_press.dart';
import '../../../shared/widgets/app_frosted_modal_surface.dart';
import '../../../shared/widgets/app_modal.dart';
import '../application/demo_blocks.dart';
import '../application/demo_social.dart';

Future<void> showDemoSocialSheet(
  BuildContext context,
  SampleTarget target,
  String label,
) => showAppBottomSheet<void>(
  context: context,
  showDragHandle: false,
  backgroundColor: Colors.transparent,
  builder: (_) => _ChoiceSheet(target, label),
);

class _ChoiceSheet extends ConsumerStatefulWidget {
  const _ChoiceSheet(this.target, this.label);
  final SampleTarget target;
  final String label;
  @override
  ConsumerState<_ChoiceSheet> createState() => _ChoiceSheetState();
}

class _ChoiceSheetState extends ConsumerState<_ChoiceSheet> {
  int? choice;
  bool failed = false;
  bool sent = false;
  @override
  Widget build(BuildContext context) {
    final l = context.l10n, c = Theme.of(context).colorScheme;
    final target = widget.target;
    final message = target.$1 == SampleAction.message;
    final options = message
        ? [l.sampleGreetings, l.sampleThanks, l.sampleArt]
        : [l.sampleReportAds, l.sampleReportAbuse, l.sampleReportOther];
    final prior = ref.watch(sampleChoiceProvider(target));
    final complete = sent || (!message && prior != null);
    final selected = complete ? prior : choice;
    final owner = ref.watch(demoSocialOwnerProvider);
    final blocked =
        message && ref.watch(artistBlockedProvider(target.$2 as String));
    ref.listen(demoSocialOwnerProvider, (_, _) {
      final route = ModalRoute.of(context);
      if (route != null && route.isActive) {
        Navigator.of(context).removeRoute(route);
      }
    });
    if (owner == null || blocked) {
      return SafeArea(
        child: TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l.close),
        ),
      );
    }
    return AppFrostedModalSurface(
      sheet: true,
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: c.outlineVariant,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                message
                    ? l.sampleMessage
                    : target.$1 == SampleAction.tagReport
                    ? l.tagReport
                    : l.commentReport,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                widget.label,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 12, color: c.onSurfaceVariant),
              ),
              const SizedBox(height: 10),
              for (final (i, option) in options.indexed)
                if (!complete || i == selected)
                  TextButton(
                    key: ValueKey('social-option-$i'),
                    style: TextButton.styleFrom(
                      alignment: Alignment.centerLeft,
                      minimumSize: const Size(48, 52),
                      foregroundColor: i == selected ? c.primary : c.onSurface,
                      backgroundColor: i == selected
                          ? c.primaryContainer.withValues(alpha: 0.4)
                          : null,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ).withoutPressOverlay(),
                    onPressed: complete
                        ? null
                        : () => setState(() {
                            choice = i;
                          }),
                    child: Row(
                      children: [
                        Icon(
                          i == selected
                              ? Icons.check_circle
                              : Icons.radio_button_unchecked,
                          size: 18,
                        ),
                        const SizedBox(width: 12),
                        Expanded(child: Text(option)),
                      ],
                    ),
                  ),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Semantics(
                  liveRegion: true,
                  child: Text(
                    complete
                        ? (message ? l.sampleSent : l.sampleReported)
                        : failed
                        ? l.sampleFailed
                        : message
                        ? l.sampleNoSend
                        : l.sampleReportHint,
                    style: TextStyle(
                      fontSize: 12,
                      color: failed && !complete ? c.error : c.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context),
                      child: Text(complete ? l.done : l.cancel),
                    ),
                  ),
                  if (!complete) ...[
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton(
                        key: const ValueKey('social-submit'),
                        onPressed: choice == null
                            ? null
                            : () {
                                if (ModalRoute.isCurrentOf(context) != true ||
                                    ref.read(demoSocialOwnerProvider) !=
                                        owner) {
                                  return;
                                }
                                if (!failed) {
                                  setState(() => failed = true);
                                  return;
                                }
                                ref
                                    .read(demoSocialProvider.notifier)
                                    .record(target, choice!);
                                setState(() => sent = true);
                              },
                        child: Text(
                          failed
                              ? l.retry
                              : message
                              ? l.sampleSend
                              : l.sampleSubmit,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
