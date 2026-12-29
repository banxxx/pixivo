import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../app/theme/app_theme.dart';
import '../../../shared/theme/settings_theme.dart';
import '../../../shared/widgets/app_glyph.dart';
import '../../../shared/widgets/app_modal.dart';
import '../../../shared/widgets/app_surface.dart';
import '../application/about_providers.dart';
import '../domain/app_release.dart';
import 'information_components.dart';
import 'settings_row.dart';
import 'settings_sections.dart';
import 'release_update_dialog.dart';
export 'information_page.dart' show InformationPage;

class AboutPage extends StatelessWidget {
  const AboutPage({super.key});
  @override
  Widget build(BuildContext context) =>
      const SettingsTheme.information(child: _AboutPageBody());
}

class _AboutPageBody extends ConsumerWidget {
  const _AboutPageBody();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final version = ref.watch(appBuildInfoProvider), s = context.l10n;
    final accent = AppActionColors.of(context);
    final colors = Theme.of(context).colorScheme;
    void open(String path) => context.push('/settings/$path');
    return InformationScaffold(
      title: s.aboutPageTitle,
      subtitle: s.aboutSubtitle,
      compactHeader: true,
      gap: 14,
      children: [
        AppSurface.frosted(
          key: const ValueKey('about-identity'),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 112),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
              child: Row(
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: accent.soft,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Text(
                      'P',
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 26,
                        height: 31 / 26,
                        fontWeight: FontWeight.bold,
                        color: accent.onSoft,
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Pixivo',
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 22,
                            height: 27 / 22,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          s.aboutIdentity,
                          style: TextStyle(
                            fontSize: 12,
                            height: 17 / 12,
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        InformationLabel(s.aboutVersion),
        AppSurface.frosted(
          key: const ValueKey('about-version'),
          child: Column(
            children: [
              InformationRow(
                title: s.aboutCurrentVersion,
                subtitle: version.hasError
                    ? s.aboutPageChild
                    : s.aboutInstalledVersion,
                value:
                    version.asData?.value.label ??
                    (version.isLoading
                        ? s.aboutPageLoading
                        : s.aboutPageChildren6),
                glyph: AppGlyph.tag,
                height: 60,
                onTap: version.hasError
                    ? () => ref.invalidate(appBuildInfoProvider)
                    : null,
              ),
              const SizedBox(height: 1),
              InformationRow(
                title: s.aboutPageChildren,
                subtitle: s.aboutUpdateHint,
                glyph: AppGlyph.refresh,
                height: 60,
                onTap: () => open('update'),
              ),
            ],
          ),
        ),
        InformationLabel(s.aboutLegalGroup),
        AppSurface.frosted(
          key: const ValueKey('about-links'),
          child: Column(
            children: [
              InformationRow(
                title: s.aboutPageTitle3,
                subtitle: s.aboutLicenseHint,
                glyph: AppGlyph.fileText,
                onTap: () => open('licenses'),
              ),
              const SizedBox(height: 1),
              InformationRow(
                title: s.aboutPageChildren2,
                subtitle: s.aboutPrivacyHint,
                glyph: AppGlyph.shieldCheck,
                tone: AppIconTone.sage,
                onTap: () => open('privacy'),
              ),
              const SizedBox(height: 1),
              InformationRow(
                title: s.aboutPageChildren3,
                subtitle: s.aboutTermsHint,
                glyph: AppGlyph.scale,
                onTap: () => open('terms'),
              ),
              const SizedBox(height: 1),
              InformationRow(
                title: s.aboutPageTitle4,
                subtitle: s.aboutProjectHint,
                glyph: AppGlyph.globe,
                external: true,
                onTap: () => openSettingsLink(context, ref, projectUri),
              ),
              const SizedBox(height: 1),
            ],
          ),
        ),
      ],
    );
  }
}

class UpdatePage extends StatelessWidget {
  const UpdatePage({super.key});
  @override
  Widget build(BuildContext context) =>
      const SettingsTheme.information(child: _UpdatePageBody());
}

class _UpdatePageBody extends ConsumerStatefulWidget {
  const _UpdatePageBody();
  @override
  ConsumerState<_UpdatePageBody> createState() => _UpdatePageState();
}

class _UpdatePageState extends ConsumerState<_UpdatePageBody>
    with WidgetsBindingObserver {
  bool _dialogOpen = false;
  bool _current = true, _resumed = true;
  Object? _pendingCheck, _pendingSession;
  ReleaseCheckController? _pendingController;

  bool get _active =>
      mounted && _resumed && ModalRoute.of(context)?.isCurrent == true;

  @override
  void initState() {
    super.initState();
    _resumed =
        WidgetsBinding.instance.lifecycleState == null ||
        WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;
    WidgetsBinding.instance.addObserver(this);
  }

  void _cancelCheck({bool deferred = false}) {
    final controller = _pendingController, session = _pendingSession;
    _pendingCheck = null;
    _pendingController = null;
    _pendingSession = null;
    void cancel() {
      if (controller != null && identical(session, controller.session)) {
        controller.cancel();
      }
    }

    if (deferred) {
      scheduleMicrotask(cancel);
    } else {
      cancel();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _resumed = state == AppLifecycleState.resumed;
    if (!_resumed) _cancelCheck();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _cancelCheck(deferred: true);
    super.dispose();
  }

  Future<void> _check() async {
    if (!_active || _dialogOpen || _pendingCheck != null) return;
    final controller = ref.read(releaseCheckProvider.notifier);
    final session = controller.session;
    final installation = ref.read(appBuildInfoProvider);
    final installed = installation.asData?.value;
    final operation = _pendingCheck = Object();
    _pendingController = controller;
    _pendingSession = session;
    final release = await controller.check();
    if (!mounted) return;
    final valid =
        _active &&
        identical(operation, _pendingCheck) &&
        identical(session, controller.session) &&
        identical(controller, ref.read(releaseCheckProvider.notifier)) &&
        identical(installation, ref.read(appBuildInfoProvider));
    if (identical(operation, _pendingCheck)) {
      _pendingCheck = null;
      _pendingController = null;
      _pendingSession = null;
    }
    if (!valid) return;
    final current = ReleaseVersion.parse(installed?.version ?? '');
    if (release == null ||
        current == null ||
        release.version.compareTo(current) <= 0 ||
        _dialogOpen) {
      return;
    }
    _dialogOpen = true;
    try {
      await showAppDialog<void>(
        context: context,
        useSafeArea: false,
        builder: (_) => ReleaseUpdateDialog(release: release),
      );
    } finally {
      _dialogOpen = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentRoute = ModalRoute.isCurrentOf(context) ?? true;
    if (_current && !currentRoute) _cancelCheck(deferred: true);
    _current = currentRoute;
    final build = ref.watch(appBuildInfoProvider);
    final state = ref.watch(releaseCheckProvider),
        controller = ref.read(releaseCheckProvider.notifier);
    final session = controller.session;
    final pending = _pendingCheck;
    void apply(void Function() action) {
      if (_active &&
          identical(session, controller.session) &&
          identical(controller, ref.read(releaseCheckProvider.notifier))) {
        action();
      }
    }

    final current = ReleaseVersion.parse(build.asData?.value.version ?? '');
    final release = state.release;
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 52,
        leading: Navigator.of(context).canPop()
            ? IconButton(
                tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                icon: const AppGlyphIcon(AppGlyph.chevronLeft, size: 22),
                onPressed: () => Navigator.of(context).maybePop(),
              )
            : null,
        title: Text(
          context.l10n.aboutPageChildren,
          style: TextStyle(
            fontSize: 17,
            fontWeight: const FontWeight(460),
            color: Theme.of(context).colorScheme.onSurface,
          ),
        ),
      ),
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
            LinearProgressIndicator(
              color: Theme.of(context).colorScheme.primary,
              backgroundColor: Theme.of(context)
                  .colorScheme
                  .surfaceContainerHighest,
            ),
            TextButton(
              onPressed: () => apply(() {
                if (identical(pending, _pendingCheck)) _cancelCheck();
              }),
              child: Text(context.l10n.aboutPageChild3),
            ),
          ] else
            FilledButton(
              onPressed: () => apply(_check),
              child: Text(context.l10n.aboutPageChildren),
            ),
          if (state.error != null) ...[
            const SizedBox(height: 16),
            Semantics(
              liveRegion: true,
              child: Text(
                switch (state.error!) {
                  ReleaseCheckError.canceled =>
                    context.l10n.releaseCheckCanceled,
                  ReleaseCheckError.failed => context.l10n.releaseCheckFailed,
                },
                style: TextStyle(
                  color: state.error == ReleaseCheckError.failed
                      ? Theme.of(context).colorScheme.error
                      : Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ],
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
              style: Theme.of(context).textTheme.titleLarge
                  ?.copyWith(fontWeight: const FontWeight(460)),
            ),
            const SizedBox(height: 12),
            Text(
              release.notes.trim().isEmpty
                  ? context.l10n.releaseNoNotes
                  : release.notes,
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: () =>
                  apply(() => openSettingsLink(context, ref, release.url)),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppActionColors.of(context).onSoft,
              ),
              icon: const AppGlyphIcon(AppGlyph.externalLink, size: 16),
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
