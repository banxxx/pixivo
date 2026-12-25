import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/theme/app_press.dart';
import '../../../shared/widgets/app_frosted_modal_surface.dart';
import '../application/shelf_providers.dart';
import '../domain/shelf_entry.dart';

class ShelfModalGuard extends ConsumerWidget {
  const ShelfModalGuard({
    required this.scope,
    required this.child,
    this.entries = const [],
    super.key,
  });
  final ShelfScope scope;
  final Widget child;
  final List<ShelfEntry> entries;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stale =
        scope != ref.watch(shelfScopeProvider) ||
        entries.any((e) => ref.watch(shelfEntryBlockedProvider(e)));
    if (stale) {
      final route = ModalRoute.of(context);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!context.mounted || route?.isActive != true) return;
        if (route!.isCurrent) {
          Navigator.pop(context);
        } else {
          Navigator.of(context).removeRoute(route);
        }
      });
    }
    return stale ? const SizedBox.shrink() : child;
  }
}

class ShelfConfirmDialog extends StatelessWidget {
  const ShelfConfirmDialog({
    required this.local,
    required this.count,
    super.key,
  });
  final bool local;
  final int count;
  @override
  Widget build(BuildContext context) {
    final l = context.l10n, c = Theme.of(context).colorScheme;
    final large = MediaQuery.textScalerOf(context).scale(14) > 21;
    final safe = MediaQuery.viewPaddingOf(context);
    Widget button(bool yes) => SizedBox(
      height: large ? 64 : 48,
      width: double.infinity,
      child: FilledButton(
        key: ValueKey(yes ? 'shelf-confirm' : 'shelf-cancel'),
        onPressed: () => Navigator.pop(context, yes),
        style: FilledButton.styleFrom(
          backgroundColor: yes
              ? const Color(0xFFFF4F5D)
              : c.surfaceContainerLow,
          foregroundColor: yes ? Colors.white : c.onSurface,
        ).withoutPressOverlay(),
        child: Text(
          yes ? (local ? l.shelfConfirmLocal : l.shelfConfirmWatch) : l.cancel,
        ),
      ),
    );
    final text = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: const Color(0xFFFFEFF1),
            borderRadius: BorderRadius.circular(16),
          ),
          child: const Icon(
            Icons.warning_amber_rounded,
            color: Color(0xFFFF4F5D),
            size: 24,
          ),
        ),
        const SizedBox(height: 16),
        Text(
          local
              ? l.shelfRemoveLocalTitle
              : l.shelfRemoveWatchTitle(count.toString()),
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 16),
        Text(
          local
              ? l.shelfRemoveLocalBody(count.toString())
              : l.shelfRemoveWatchBody,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 13,
            height: 1.6,
            color: c.onSurfaceVariant,
          ),
        ),
      ],
    );
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 25),
      child: AppFrostedModalSurface(
        child: SizedBox(
          key: const ValueKey('shelf-confirm-dialog'),
          width: 340,
          height: large
              ? math.min(
                  560,
                  MediaQuery.sizeOf(context).height -
                      safe.top -
                      safe.bottom -
                      32,
                )
              : 300,
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                Expanded(child: SingleChildScrollView(child: text)),
                const SizedBox(height: 12),
                if (large) ...[
                  button(false),
                  const SizedBox(height: 12),
                  button(true),
                ] else
                  Row(
                    children: [
                      Expanded(child: button(false)),
                      const SizedBox(width: 12),
                      Expanded(child: button(true)),
                    ],
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class ShelfFilterSheet extends StatefulWidget {
  const ShelfFilterSheet({required this.tab, required this.value, super.key});
  final ShelfTab tab;
  final ShelfFilter value;
  @override
  State<ShelfFilterSheet> createState() => _ShelfFilterSheetState();
}

class _ShelfFilterSheetState extends State<ShelfFilterSheet> {
  late bool unread = widget.value.unreadOnly;
  late ShelfOrder order = widget.value.order;
  @override
  Widget build(BuildContext context) {
    final l = context.l10n, c = Theme.of(context).colorScheme;
    final large = MediaQuery.textScalerOf(context).scale(14) > 21;
    return AppFrostedModalSurface(
      sheet: true,
      child: SizedBox(
        key: const ValueKey('shelf-filter-sheet'),
        height: large ? MediaQuery.sizeOf(context).height * .88 : 346,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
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
              Row(
                children: [
                  Expanded(
                    child: Text(
                      l.shelfFilter,
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  IconButton(
                    key: const ValueKey('shelf-filter-close'),
                    tooltip: l.cancel,
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close, size: 20),
                  ),
                ],
              ),
              Text(
                l.shelfFilterHint,
                style: TextStyle(fontSize: 10, color: c.onSurfaceVariant),
              ),
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(l.shelfRange, style: const TextStyle(fontSize: 12)),
                      Wrap(
                        spacing: 8,
                        children: [
                          ChoiceChip(
                            key: const ValueKey('shelf-filter-all'),
                            label: Text(l.shelfAll),
                            selected: !unread,
                            onSelected: (_) => setState(() => unread = false),
                          ),
                          ChoiceChip(
                            key: const ValueKey('shelf-filter-unread'),
                            label: Text(l.shelfUnread),
                            selected: unread,
                            onSelected: (_) => setState(() => unread = true),
                          ),
                        ],
                      ),
                      Text(l.shelfOrder, style: const TextStyle(fontSize: 12)),
                      Wrap(
                        spacing: 8,
                        children: [
                          for (final o in [
                            widget.tab == ShelfTab.manga
                                ? ShelfOrder.updated
                                : ShelfOrder.source,
                            ShelfOrder.read,
                          ])
                            ChoiceChip(
                              key: ValueKey('shelf-sort-${o.name}'),
                              label: Text(
                                o == ShelfOrder.read
                                    ? l.shelfRead
                                    : o == ShelfOrder.updated
                                    ? l.shelfUpdated
                                    : l.shelfSource,
                              ),
                              selected: order == o,
                              onSelected: (_) => setState(() => order = o),
                            ),
                        ],
                      ),
                      Text(
                        widget.tab == ShelfTab.novels
                            ? l.shelfDateUnavailable
                            : l.shelfOrderHint,
                        style: TextStyle(
                          fontSize: 10,
                          color: c.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: EdgeInsets.only(
                  top: 8,
                  bottom: MediaQuery.viewPaddingOf(context).bottom,
                ),
                child: SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: FilledButton(
                    key: const ValueKey('shelf-filter-apply'),
                    onPressed: () => Navigator.pop(
                      context,
                      ShelfFilter(unreadOnly: unread, order: order),
                    ),
                    child: Text(l.novelDiscoveryApply),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
