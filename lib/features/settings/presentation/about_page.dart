import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../application/about_providers.dart';
import '../domain/app_release.dart';
import 'settings_sections.dart';

class AboutPage extends ConsumerWidget {
  const AboutPage({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final version = ref.watch(appBuildInfoProvider);
    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.aboutPageTitle)),
      body: ListView(
        children: [
          Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Pixivo',
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const SizedBox(height: 8),
                version.when(
                  data: (v) =>
                      Text(context.l10n.aboutPageData((v.label).toString())),
                  loading: () => Text(context.l10n.aboutPageLoading),
                  error: (_, _) => TextButton(
                    onPressed: () => ref.invalidate(appBuildInfoProvider),
                    child: Text(context.l10n.aboutPageChild),
                  ),
                ),
              ],
            ),
          ),
          SettingsSection(
            title: context.l10n.aboutPageTitle2,
            children: [
              SettingsLink(context.l10n.aboutPageChildren, '/settings/update'),
              ListTile(
                title: Text(context.l10n.aboutPageTitle3),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => showLicensePage(
                  context: context,
                  applicationName: 'Pixivo',
                  applicationVersion: version.asData?.value.label,
                ),
              ),
              ListTile(
                title: Text(context.l10n.aboutPageTitle4),
                subtitle: const Text('github.com/banxxx/pixivo'),
                trailing: const Icon(Icons.open_in_new),
                onTap: () => openSettingsLink(context, ref, projectUri),
              ),
            ],
          ),
          SettingsSection(
            title: context.l10n.aboutPageTitle5,
            children: [
              SettingsLink(
                context.l10n.aboutPageChildren2,
                '/settings/privacy',
              ),
              SettingsLink(context.l10n.aboutPageChildren3, '/settings/terms'),
              SettingsLink(
                context.l10n.aboutPageChildren4,
                '/settings/feedback',
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class UpdatePage extends ConsumerWidget {
  const UpdatePage({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final build = ref.watch(appBuildInfoProvider);
    final state = ref.watch(releaseCheckProvider),
        controller = ref.read(releaseCheckProvider.notifier);
    final current = ReleaseVersion.parse(build.asData?.value.version ?? '');
    final release = state.release;
    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.aboutPageChildren)),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(context.l10n.aboutPageChildren5),
          const SizedBox(height: 12),
          Text(
            context.l10n.aboutPageChildren7(
              (build.asData?.value.label ?? context.l10n.aboutPageChildren6)
                  .toString(),
            ),
          ),
          if (build.hasError)
            TextButton(
              onPressed: () => ref.invalidate(appBuildInfoProvider),
              child: Text(context.l10n.aboutPageChild2),
            ),
          const SizedBox(height: 12),
          if (state.busy) ...[
            const LinearProgressIndicator(),
            TextButton(
              onPressed: controller.cancel,
              child: Text(context.l10n.aboutPageChild3),
            ),
          ] else
            FilledButton(
              onPressed: controller.check,
              child: Text(context.l10n.aboutPageChildren),
            ),
          if (state.error != null)
            Text(switch (state.error!) {
              ReleaseCheckError.canceled => context.l10n.releaseCheckCanceled,
              ReleaseCheckError.failed => context.l10n.releaseCheckFailed,
            }),
          if (state.checked && release == null)
            Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Text(context.l10n.aboutPageChild4),
            ),
          if (release != null) ...[
            const SizedBox(height: 20),
            Text(
              current == null
                  ? context.l10n.aboutPageChildren8((release.tag).toString())
                  : release.version.compareTo(current) > 0
                  ? context.l10n.aboutPageChildren9((release.tag).toString())
                  : context.l10n.aboutPageChildren10,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 12),
            Text(release.notes),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: () => openSettingsLink(context, ref, release.url),
              icon: const Icon(Icons.open_in_new),
              label: Text(context.l10n.aboutPageLabel),
            ),
          ],
          const SizedBox(height: 24),
          Text(context.l10n.aboutPageChildren11),
        ],
      ),
    );
  }
}

class InformationPage extends ConsumerWidget {
  const InformationPage({required this.kind, super.key});
  final String kind;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final (title, text) = switch (kind) {
      'privacy' => (
        context.l10n.aboutPageChildren2,
        context.l10n.aboutPageBuild,
      ),
      'terms' => (
        context.l10n.aboutPageChildren3,
        context.l10n.aboutPageBuild2,
      ),
      _ => (context.l10n.aboutPageChildren4, context.l10n.aboutPageBuild3),
    };
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Text(text, style: Theme.of(context).textTheme.bodyLarge),
          if (kind == 'feedback') ...[
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: () => openSettingsLink(
                context,
                ref,
                Uri.https(
                  'github.com',
                  '/$projectOwner/$projectName/issues/new',
                ),
              ),
              icon: const Icon(Icons.open_in_new),
              label: Text(context.l10n.aboutPageLabel2),
            ),
          ],
        ],
      ),
    );
  }
}
