import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/widgets/app_glyph.dart';
import '../application/app_preferences_provider.dart';
import '../application/background_privacy_provider.dart';

class BackgroundPrivacyCover extends ConsumerStatefulWidget {
  const BackgroundPrivacyCover({required this.child, super.key});
  final Widget child;
  @override
  ConsumerState<BackgroundPrivacyCover> createState() => _CoverState();
}

class _CoverState extends ConsumerState<BackgroundPrivacyCover>
    with WidgetsBindingObserver {
  AppLifecycleState? _lifecycle;
  @override
  void initState() {
    super.initState();
    _lifecycle = WidgetsBinding.instance.lifecycleState;
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) =>
      setState(() => _lifecycle = state);

  @override
  Widget build(BuildContext context) {
    ref.watch(backgroundPrivacyProvider);
    final enabled = ref.watch(
      appPreferencesProvider.select((s) => s.value.backgroundPrivacy),
    );
    final hidden =
        enabled &&
        _lifecycle != null &&
        _lifecycle != AppLifecycleState.resumed;
    return Stack(
      fit: StackFit.expand,
      children: [
        ExcludeSemantics(
          excluding: hidden,
          child: ExcludeFocus(
            excluding: hidden,
            child: IgnorePointer(ignoring: hidden, child: widget.child),
          ),
        ),
        if (hidden) const Positioned.fill(child: PrivacyCoverContent()),
      ],
    );
  }
}

/// The app-owned content of O6; the surrounding recents UI belongs to the OS.
class PrivacyCoverContent extends StatelessWidget {
  const PrivacyCoverContent({super.key});
  @override
  Widget build(BuildContext context) => Material(
    key: const ValueKey('privacy-cover'),
    color: Colors.white,
    textStyle: const TextStyle(
      fontFamily: 'Noto Sans SC',
      fontFamilyFallback: ['Noto Sans JP', 'Inter'],
      fontSize: 13,
      color: Color(0xFF656D78),
      decoration: TextDecoration.none,
    ),
    child: Center(
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 64,
                height: 64,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: const Color(0xFFF6F7F9),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const AppGlyphIcon(
                  AppGlyph.eyeOff,
                  size: 28,
                  color: Color(0xFF656D78),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Pixivo',
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 20,
                  height: 24 / 20,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF17181A),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                context.l10n.privacyContentHidden,
                style: const TextStyle(
                  fontSize: 13,
                  height: 19 / 13,
                  color: Color(0xFF656D78),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
