import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../app/theme/app_theme.dart';
import '../../../shared/theme/settings_theme.dart';
import '../../../shared/widgets/app_glyph.dart';
import '../../../shared/widgets/app_surface.dart';
import '../application/license_providers.dart';
import '../domain/app_license.dart';
import 'information_components.dart';

class LicensesPage extends StatelessWidget {
  const LicensesPage({super.key});
  @override
  Widget build(BuildContext context) =>
      const SettingsTheme.information(child: _LicensesPageBody());
}

class _LicensesPageBody extends ConsumerWidget {
  const _LicensesPageBody();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = context.l10n;
    final accent = AppActionColors.of(context);
    final licenses = ref.watch(appLicensesProvider);
    return InformationScaffold(
      title: s.aboutPageTitle3,
      subtitle: s.licensesSubtitle,
      compactHeader: true,
      gap: 8,
      children: [
        AppSurface.frosted(
          key: const ValueKey('licenses-intro'),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 44),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: accent.soft,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: AppGlyphIcon(
                      AppGlyph.fileText,
                      size: 19,
                      color: accent.onSoft,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          s.licensesIntro,
                          style: const TextStyle(
                            fontSize: 14,
                            height: 20 / 14,
                            fontWeight: FontWeight(460),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          s.licensesIntroHint,
                          style: TextStyle(
                            fontSize: 11,
                            height: 16 / 11,
                            color: Theme.of(context)
                                .colorScheme
                                .onSurfaceVariant,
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
        ...licenses.when(
          data: (items) => items.isEmpty
              ? [Text(s.licensesEmpty)]
              : [
                  for (final group in [
                    'framework',
                    'data',
                    'interface',
                    'other',
                  ])
                    if (items.any((item) => item.group == group)) ...[
                      InformationLabel(switch (group) {
                        'framework' => s.licensesFramework,
                        'data' => s.licensesData,
                        'interface' => s.licensesInterface,
                        _ => s.licensesOther,
                      }),
                      AppSurface.frosted(
                        key: ValueKey('licenses-$group'),
                        child: Column(
                          children: [
                            for (final (index, item)
                                in items
                                    .where((item) => item.group == group)
                                    .indexed) ...[
                              if (index > 0) const SizedBox(height: 1),
                              InformationRow(
                                title: item.name,
                                subtitle: item.spdx.isEmpty
                                    ? s.licensesNotices
                                    : item.spdx,
                                value: item.version.isEmpty
                                    ? null
                                    : item.version,
                                glyph: AppGlyph.box,
                                height: 48,
                                small: true,
                                onTap: () => Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) =>
                                        LicenseNoticePage(license: item),
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                ],
          loading: () => [
            Semantics(liveRegion: true, child: Text(s.licensesLoading)),
          ],
          error: (_, _) => [
            Semantics(
              liveRegion: true,
              child: Text(
                s.licensesFailed,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
            TextButton(
              onPressed: () => ref.invalidate(appLicensesProvider),
              child: Text(s.retry),
            ),
          ],
        ),
      ],
    );
  }
}

class LicenseNoticePage extends StatelessWidget {
  const LicenseNoticePage({required this.license, super.key});
  final AppLicense license;
  @override
  Widget build(BuildContext context) => SettingsTheme.information(
    child: InformationScaffold(
      title: license.name,
      subtitle: license.version.isEmpty && license.spdx.isEmpty
          ? null
          : [
              license.version,
              license.spdx,
            ].where((s) => s.isNotEmpty).join(' · '),
      children: license.notices.isEmpty
          ? [Text(context.l10n.licensesUnavailable)]
          : [
              for (final notice in license.notices)
                SelectableText(
                  notice,
                  style: const TextStyle(fontSize: 13, height: 1.7),
                ),
            ],
    ),
  );
}
