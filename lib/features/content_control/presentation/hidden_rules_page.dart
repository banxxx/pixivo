import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../artworks/application/artwork_account_scope.dart';
import '../../settings/presentation/settings_row.dart';
import '../application/content_control_providers.dart';
import '../domain/content_controls.dart';
import 'content_settings_components.dart';

class HiddenRulesPage extends ConsumerWidget {
  const HiddenRulesPage({this.embedded = false, super.key});
  final bool embedded;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(contentControlsProvider);
    final enabled =
        !state.isRestoring && !state.isSaving && !state.restoreFailed;
    return Scaffold(
      appBar: embedded
          ? null
          : AppBar(
              title: Text(context.l10n.hiddenRulesPageTitle),
              actions: [
                IconButton(
                  tooltip: context.l10n.hiddenRulesPageTooltip,
                  icon: const Icon(Icons.help_outline),
                  onPressed: () => showDialog<void>(
                    context: context,
                    builder: (context) => AlertDialog(
                      title: Text(context.l10n.hiddenRulesPageTitle2),
                      content: SingleChildScrollView(
                        child: Text(context.l10n.hiddenRulesPageChild),
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(context),
                          child: Text(context.l10n.hiddenRulesPageChild2),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
      floatingActionButton: FloatingActionButton(
        tooltip: context.l10n.hiddenRulesPageTooltip2,
        onPressed: enabled ? () => _add(context, ref) : null,
        child: const Icon(Icons.add),
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 96),
        children: [
          const LocalContentStatus(),
          SettingsSwitch(
            key: const ValueKey('local-hide-ai'),
            title: context.l10n.contentPreferencesPageTitle8,
            subtitle: context.l10n.contentPreferencesPageSubtitle6,
            leading: const SettingsIcon(
              glyph: AppGlyph.sparkles,
              tone: AppIconTone.violet,
            ),
            value: state.value.hideAi,
            onChanged: enabled
                ? (value) => ref
                      .read(contentControlsProvider.notifier)
                      .setPreferences(hideAi: value)
                : null,
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
            child: Text(
              context.l10n.contentPreferencesPageChild,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
          if (!state.isRestoring && state.value.rules.isEmpty)
            Padding(
              padding: EdgeInsets.all(24),
              child: Text(context.l10n.hiddenRulesPageChild3),
            ),
          for (final rule in state.value.rules)
            ListTile(
              key: ValueKey((rule.kind, rule.value)),
              title: Text(rule.label),
              subtitle: Text('${_kindLabel(rule.kind)}：${rule.value}'),
              trailing: TextButton(
                onPressed: enabled
                    ? () async {
                        final container = ProviderScope.containerOf(
                          context,
                          listen: false,
                        );
                        final scope = ref.read(artworkAccountScopeProvider);
                        final removed = await ref
                            .read(contentControlsProvider.notifier)
                            .removeRule(rule);
                        if (!context.mounted ||
                            !removed ||
                            scope != ref.read(artworkAccountScopeProvider)) {
                          return;
                        }
                        final messenger = ScaffoldMessenger.of(context);
                        messenger.removeCurrentSnackBar();
                        messenger.showSnackBar(
                          SnackBar(
                            content: Text(context.l10n.hiddenRulesPageContent),
                            action: SnackBarAction(
                              label: context.l10n.artworkContentMenuLabel,
                              onPressed: () async {
                                if (scope !=
                                    container.read(
                                      artworkAccountScopeProvider,
                                    )) {
                                  return;
                                }
                                await container
                                    .read(contentControlsProvider.notifier)
                                    .addRule(rule);
                              },
                            ),
                          ),
                        );
                      }
                    : null,
                child: Text(context.l10n.blockingManagementPageChild6),
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _add(BuildContext context, WidgetRef ref) async {
    final scope = ref.read(artworkAccountScopeProvider);
    final rule = await showDialog<HiddenContentRule>(
      context: context,
      builder: (context) => const _RuleDialog(),
    );
    if (!context.mounted ||
        rule == null ||
        scope != ref.read(artworkAccountScopeProvider)) {
      return;
    }
    final saved = await ref
        .read(contentControlsProvider.notifier)
        .addRule(rule);
    if (context.mounted && scope == ref.read(artworkAccountScopeProvider)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            saved
                ? context.l10n.artworkContentMenuContent2
                : context.l10n.artworkContentMenuContent3,
          ),
        ),
      );
    }
  }
}

class _RuleDialog extends StatefulWidget {
  const _RuleDialog();
  @override
  State<_RuleDialog> createState() => _RuleDialogState();
}

class _RuleDialogState extends State<_RuleDialog> {
  final _value = TextEditingController();
  HiddenContentKind _kind = HiddenContentKind.tag;
  @override
  void dispose() {
    _value.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final value = _value.text.trim();
    final valid =
        value.isNotEmpty &&
        (_kind == HiddenContentKind.tag ||
            RegExp(r'^[1-9]\d*$').hasMatch(value));
    return AlertDialog(
      title: Text(context.l10n.hiddenRulesPageTooltip2),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DropdownButtonFormField<HiddenContentKind>(
              initialValue: _kind,
              decoration: InputDecoration(
                labelText: context.l10n.hiddenRulesPageLabelText,
              ),
              items: [
                for (final kind in HiddenContentKind.values)
                  DropdownMenuItem(value: kind, child: Text(_kindLabel(kind))),
              ],
              onChanged: (kind) {
                if (kind != null) setState(() => _kind = kind);
              },
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _value,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                labelText: _kind == HiddenContentKind.tag
                    ? context.l10n.hiddenRulesPageLabelText2
                    : context.l10n.hiddenRulesPageLabelText3,
                helperText: _kind == HiddenContentKind.tag
                    ? context.l10n.hiddenRulesPageHelperText
                    : context.l10n.hiddenRulesPageHelperText2,
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(context.l10n.cancel),
        ),
        FilledButton(
          onPressed: valid
              ? () => Navigator.pop(
                  context,
                  HiddenContentRule(kind: _kind, value: value),
                )
              : null,
          child: Text(context.l10n.blockingManagementPageLabel),
        ),
      ],
    );
  }
}

String _kindLabel(HiddenContentKind kind) => switch (kind) {
  HiddenContentKind.artwork => defaultAppStrings.bookmarkTagCreatePageChild5,
  HiddenContentKind.artist => defaultAppStrings.blockingManagementPageContent2,
  HiddenContentKind.tag => defaultAppStrings.tags,
};
