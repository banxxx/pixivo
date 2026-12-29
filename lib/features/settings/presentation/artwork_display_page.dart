import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/widgets/app_segmented_control.dart';
import '../application/app_preferences_provider.dart';
import '../domain/artwork_display_preferences.dart';
import 'privacy_settings_components.dart';
import 'settings_row.dart';
import 'settings_scaffold.dart';
import 'settings_sections.dart';

class ArtworkDisplayPage extends ConsumerWidget {
  const ArtworkDisplayPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    listenPreferenceErrors(context, ref);
    final strings = context.l10n;
    final state = ref.watch(appPreferencesProvider);
    final p = state.value.artworkDisplay;
    final width = MediaQuery.sizeOf(context).width;
    final expanded = ArtworkDisplayPreferences.isExpanded(width);
    final enabled = !state.busy && !state.restoreFailed;
    final informationEnabled = enabled && !p.pureImages;
    final effective = p.effectiveColumns(
      windowWidth: width,
      availableWidth: width - 32,
      textScale: MediaQuery.textScalerOf(context).scale(13) / 13,
    );
    void save(ArtworkDisplayPreferences next) => ref
        .read(appPreferencesProvider.notifier)
        .update(state.value.copyWith(artworkDisplay: next));
    return SettingsScaffold(
      title: strings.displayTitle,
      subtitle: p.pureImages
          ? strings.displayPureSubtitle
          : expanded
          ? strings.displayTabletSubtitle
          : strings.displaySubtitle,
      children: [
        const PreferenceStatus(),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              PrivacySettingsGroup(
                title: strings.displayLayout,
                children: [
                  _DisplayOptions<int>(
                    key: const ValueKey('display-columns'),
                    title: strings.displayColumns,
                    options: {
                      for (final n in expanded ? [2, 3, 4, 5] : [1, 2, 3])
                        n: strings.displayColumnCount(n),
                    },
                    value: p.preferredColumns(width),
                    onChanged: !enabled
                        ? null
                        : (v) => save(
                            expanded
                                ? p.copyWith(expandedColumns: v)
                                : p.copyWith(compactColumns: v),
                          ),
                    help: [
                      expanded
                          ? strings.displayTabletColumnsHelp
                          : strings.displayPhoneColumnsHelp,
                      if (effective != p.preferredColumns(width))
                        strings.displayEffectiveColumns(effective),
                    ].join('\n'),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              PrivacySettingsGroup(
                title: strings.displayContent,
                children: [
                  PrivacySettingsRow(
                    key: const ValueKey('display-pure'),
                    title: strings.displayPure,
                    subtitle: p.pureImages
                        ? strings.displayPureOnHelp
                        : strings.displayPureHelp,
                    glyph: AppGlyph.images,
                    tone: AppIconTone.sky,
                    value: p.pureImages,
                    onChanged: enabled
                        ? (v) => save(p.copyWith(pureImages: v))
                        : null,
                  ),
                  PrivacySettingsRow(
                    key: const ValueKey('display-title'),
                    title: strings.displayArtworkTitle,
                    subtitle: p.pureImages ? strings.displayHiddenInPure : null,
                    glyph: AppGlyph.type,
                    tone: AppIconTone.amber,
                    value: p.showTitle,
                    paused: p.pureImages,
                    onChanged: informationEnabled
                        ? (v) => save(p.copyWith(showTitle: v))
                        : null,
                  ),
                  PrivacySettingsRow(
                    key: const ValueKey('display-author'),
                    title: strings.displayAuthor,
                    subtitle: p.pureImages ? strings.displayHiddenInPure : null,
                    glyph: AppGlyph.profileFilled,
                    tone: AppIconTone.sage,
                    value: p.showAuthor,
                    paused: p.pureImages,
                    onChanged: informationEnabled
                        ? (v) => save(p.copyWith(showAuthor: v))
                        : null,
                  ),
                  PrivacySettingsRow(
                    key: const ValueKey('display-bookmark'),
                    title: strings.displayBookmark,
                    subtitle: p.pureImages ? strings.displayHiddenInPure : null,
                    glyph: AppGlyph.heartFilled,
                    tone: AppIconTone.rose,
                    value: p.showBookmark,
                    paused: p.pureImages,
                    onChanged: informationEnabled
                        ? (v) => save(p.copyWith(showBookmark: v))
                        : null,
                  ),
                ],
              ),
              const SizedBox(height: 20),
              PrivacySettingsGroup(
                title: strings.displayPosition,
                children: [
                  _DisplayOptions<ArtworkInfoPosition>(
                    key: const ValueKey('display-info-position'),
                    title: strings.displayInfo,
                    options: {
                      ArtworkInfoPosition.below: strings.displayBelow,
                      ArtworkInfoPosition.inside: strings.displayInside,
                    },
                    value: p.infoPosition,
                    paused: p.pureImages,
                    onChanged: informationEnabled
                        ? (v) => save(p.copyWith(infoPosition: v))
                        : null,
                    help: p.pureImages
                        ? strings.displayPurePreserved
                        : expanded
                        ? null
                        : strings.displayInfoHelp,
                  ),
                  _DisplayOptions<ArtworkTypePosition>(
                    key: const ValueKey('display-type-position'),
                    title: strings.displayType,
                    options: {
                      ArtworkTypePosition.below: strings.displayBelow,
                      ArtworkTypePosition.inside: strings.displayInside,
                      ArtworkTypePosition.hidden: strings.displayHidden,
                    },
                    value: p.typePosition,
                    paused: p.pureImages,
                    onChanged: informationEnabled
                        ? (v) => save(p.copyWith(typePosition: v))
                        : null,
                    help: p.pureImages
                        ? strings.displayPurePreserved
                        : expanded
                        ? null
                        : strings.displayTypeHelp,
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _DisplayOptions<T> extends StatelessWidget {
  const _DisplayOptions({
    required this.title,
    required this.options,
    required this.value,
    required this.onChanged,
    this.help,
    this.paused = false,
    super.key,
  });
  final String title;
  final Map<T, String> options;
  final T value;
  final ValueChanged<T>? onChanged;
  final String? help;
  final bool paused;
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 14, 20, help == null ? 8 : 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 15,
              height: 22 / 15,
              color: paused
                  ? colors.brightness == Brightness.light
                        ? const Color(0xFFA7ADB7)
                        : colors.outline
                  : colors.onSurface,
            ),
          ),
          const SizedBox(height: 4),
          AppSegmentedControl<T>(
            options: options,
            value: value,
            onChanged: onChanged,
            compact: true,
            outlinedSelection: true,
          ),
          if (help != null) ...[
            const SizedBox(height: 4),
            Text(
              help!,
              style: TextStyle(
                fontSize: 12,
                height: 19 / 12,
                color: colors.onSurfaceVariant,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
