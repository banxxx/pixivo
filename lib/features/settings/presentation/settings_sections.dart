import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/theme/app_icons.dart';
import '../../../shared/theme/app_layout.dart';
import '../../../shared/widgets/app_glyph.dart';
import '../../../shared/widgets/app_surface.dart';
import 'settings_row.dart';

import '../application/app_preferences_provider.dart';
import '../application/about_providers.dart';

String preferenceErrorText(BuildContext context, AppPreferencesError error) =>
    switch (error) {
      AppPreferencesError.read => context.l10n.settingsReadFailed,
      AppPreferencesError.write => context.l10n.settingsWriteFailed,
    };

void listenPreferenceErrors(BuildContext context, WidgetRef ref) {
  ref.listen(appPreferencesProvider.select((state) => state.error), (
    old,
    error,
  ) {
    if (error == null || error == old) return;
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(content: Text(preferenceErrorText(context, error))),
    );
  });
}

class SettingsSection extends StatelessWidget {
  const SettingsSection({
    required this.title,
    required this.children,
    this.overview = false,
    super.key,
  });
  final String title;
  final List<Widget> children;
  final bool overview;
  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.fromLTRB(
      AppLayout.of(context).panelInset,
      overview ? 0 : 16,
      AppLayout.of(context).panelInset,
      AppLayout.of(context).gap,
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(
            title,
            style: Theme.of(context).textTheme.bodySmall!.copyWith(
              fontSize: 13,
              height: overview ? 20 / 13 : null,
              fontWeight: overview ? const FontWeight(440) : null,
            ),
          ),
        ),
        SizedBox(height: overview ? 8 : 14),
        AppSurface.frosted(
          child: Padding(
            padding: EdgeInsets.symmetric(vertical: overview ? 4 : 6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: children,
            ),
          ),
        ),
      ],
    ),
  );
}

/// Direct entry has no previous page, so offer an explicit root destination.
class BrowseHomeAction extends StatelessWidget {
  const BrowseHomeAction({this.alwaysShow = false, super.key});

  final bool alwaysShow;

  @override
  Widget build(BuildContext context) {
    final router = GoRouter.maybeOf(context);
    if (router == null) return const SizedBox.shrink();
    // A parent page survives while its child is pushed. Re-evaluate after a
    // pop, so a directly entered settings stack still has a way back home.
    return ListenableBuilder(
      listenable: router.routerDelegate,
      builder: (context, _) => !alwaysShow && router.canPop()
          ? const SizedBox.shrink()
          : TextButton(
              onPressed: () => router.go('/home'),
              child: Text(context.l10n.settingsSectionsChild),
            ),
    );
  }
}

class SettingsLink extends StatelessWidget {
  const SettingsLink(
    this.title,
    this.route, {
    this.subtitle,
    this.leading,
    this.value,
    super.key,
  });
  final String title, route;
  final String? subtitle;
  final Widget? leading;
  final String? value;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final theme = Theme.of(context);
      final stack =
          constraints.maxWidth < 340 ||
          MediaQuery.textScalerOf(context).scale(15) > 18;
      return SettingsRow(
        overview: true,
        title: title,
        subtitle: stack && value != null
            ? [?subtitle, value!].join(' · ')
            : subtitle,
        leading: leading,
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (!stack && value != null) ...[
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 96),
                child: Text(
                  value!,
                  textAlign: TextAlign.end,
                  style: theme.textTheme.bodySmall!.copyWith(height: 17 / 12),
                ),
              ),
              const SizedBox(width: 12),
            ],
            AppGlyphIcon(
              AppGlyph.chevronRight,
              size: 16,
              color: theme.brightness == Brightness.light
                  ? const Color(0xFFA7ADB7)
                  : theme.colorScheme.outline,
            ),
          ],
        ),
        onTap: () => context.push(route),
      );
    },
  );
}

class SettingsChoice extends StatelessWidget {
  const SettingsChoice({
    required this.title,
    required this.selected,
    this.subtitle,
    this.onTap,
    super.key,
  });
  final Widget title;
  final Widget? subtitle;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    checked: selected,
    inMutuallyExclusiveGroup: true,
    enabled: onTap != null,
    child: ListTile(
      minTileHeight: 64,
      contentPadding: const EdgeInsets.symmetric(horizontal: 20),
      titleTextStyle: Theme.of(context).textTheme.bodyMedium!
          .copyWith(fontSize: 15, fontWeight: FontWeight.w500),
      subtitleTextStyle: Theme.of(context).textTheme.bodySmall,
      title: title,
      subtitle: subtitle,
      trailing: selected
          ? ExcludeSemantics(
              child: Icon(
                AppIcons.selected,
                color: Theme.of(context).colorScheme.primary,
              ),
            )
          : null,
      onTap: onTap,
    ),
  );
}

class PreferenceStatus extends ConsumerWidget {
  const PreferenceStatus({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(appPreferencesProvider);
    return Column(
      children: [
        if (state.busy) const LinearProgressIndicator(),
        if (state.error != null)
          ListTile(
            title: Text(preferenceErrorText(context, state.error!)),
            trailing: state.restoreFailed
                ? TextButton(
                    onPressed: () => ref.invalidate(appPreferencesProvider),
                    child: Text(context.l10n.reload),
                  )
                : null,
          ),
      ],
    );
  }
}

Future<bool> openSettingsLink(
  BuildContext context,
  WidgetRef ref,
  Uri uri,
) async {
  if (!context.mounted) return false;
  final route = ModalRoute.of(context);
  if (route != null && !route.isCurrent) return false;
  Future<bool> Function(Uri)? launcher;
  bool ok;
  try {
    final currentLauncher = ref.read(externalLinkLauncherProvider);
    launcher = currentLauncher;
    ok = await currentLauncher(uri);
  } catch (_) {
    ok = false;
  }
  if (context.mounted &&
      !ok &&
      (route == null || route.isCurrent) &&
      launcher != null &&
      identical(launcher, ref.read(externalLinkLauncherProvider))) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(context.l10n.settingsSectionsContent)),
    );
  }
  return ok;
}
