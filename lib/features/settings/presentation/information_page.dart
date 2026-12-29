import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/theme/settings_theme.dart';
import '../../../shared/widgets/app_surface.dart';
import 'feedback_page.dart';
import 'information_components.dart';

/// Public development copy describes current behavior; the Pen legal text is
/// illustrative, not a published policy or agreement.
class InformationPage extends StatelessWidget {
  const InformationPage({required this.kind, super.key});
  final String kind;
  @override
  Widget build(BuildContext context) {
    if (kind == 'feedback') return const FeedbackPage();
    return SettingsTheme.information(child: Builder(builder: _article));
  }

  Widget _article(BuildContext context) {
    final s = context.l10n, privacy = kind == 'privacy';
    final sections = privacy
        ? [
            (s.privacyAccountTitle, s.privacyAccountBody),
            (s.privacyLocalTitle, s.privacyLocalBody),
            (s.privacyMirrorTitle, s.privacyMirrorBody),
            (s.privacyFeedbackTitle, s.privacyFeedbackBody),
          ]
        : [
            (s.termsAccountTitle, s.termsAccountBody),
            (s.termsCreatorsTitle, s.termsCreatorsBody),
            (s.termsServicesTitle, s.termsServicesBody),
            (s.termsFeedbackTitle, s.termsFeedbackBody),
          ];
    final colors = Theme.of(context).colorScheme;
    final bodyColor = colors.brightness == Brightness.light
        ? const Color(0xFF636D7B)
        : colors.onSurfaceVariant;
    return InformationScaffold(
      title: privacy ? s.aboutPageChildren2 : s.aboutPageChildren3,
      subtitle: privacy ? s.informationPrivacySubtitle : s.termsSubtitle,
      children: [
        AppSurface.frosted(
          key: const ValueKey('information-summary'),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  privacy ? s.privacySummaryTitle : s.termsSummaryTitle,
                  style: const TextStyle(
                    fontSize: 16,
                    height: 23 / 16,
                    fontWeight: FontWeight(460),
                  ),
                ),
                const SizedBox(height: 8),
                ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 44),
                  child: Text(
                    privacy ? s.privacySummary : s.termsSummary,
                    style: TextStyle(
                      fontSize: 13,
                      height: 22 / 13,
                      color: bodyColor,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        Padding(
          key: const ValueKey('information-article'),
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < sections.length; i++) ...[
                if (i > 0) const SizedBox(height: 22),
                Semantics(
                  header: true,
                  child: Text(
                    sections[i].$1,
                    style: const TextStyle(
                      fontSize: 16,
                      height: 23 / 16,
                      fontWeight: FontWeight(460),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  sections[i].$2,
                  style: TextStyle(
                    fontSize: 13,
                    height: 23 / 13,
                    color: bodyColor,
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
