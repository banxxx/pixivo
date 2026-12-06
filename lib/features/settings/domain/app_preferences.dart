import 'theme_preferences.dart';
import 'artwork_display_preferences.dart';
import 'interaction_preferences.dart';

enum AppAppearance { system, light, dark }

enum MotionPreference { system, reduce, full }

enum ContentLanguage { original, simplifiedChinese, japanese, english }

enum ListImageQuality { medium, large, adaptive }

enum AnimationAutoplay { never, wifi, always }

final class AppPreferences {
  const AppPreferences({
    this.appearance = AppAppearance.system,
    this.motion = MotionPreference.system,
    this.followSystemLanguage = false,
    this.contentLanguage = ContentLanguage.simplifiedChinese,
    this.listQuality = ListImageQuality.medium,
    this.cellularPreload = false,
    this.autoplay = AnimationAutoplay.never,
    this.privacyMode = false,
    this.backgroundPrivacy = true,
    this.theme = const ThemePreferences(),
    this.artworkDisplay = const ArtworkDisplayPreferences(),
    this.interaction = const InteractionPreferences(),
  });
  final AppAppearance appearance;
  final MotionPreference motion;
  final bool followSystemLanguage;
  final ContentLanguage contentLanguage;
  final ListImageQuality listQuality;
  final bool cellularPreload;
  final AnimationAutoplay autoplay;
  final bool privacyMode;
  final bool backgroundPrivacy;
  final ThemePreferences theme;
  final ArtworkDisplayPreferences artworkDisplay;
  final InteractionPreferences interaction;
  String? get acceptLanguage => switch (contentLanguage) {
    ContentLanguage.original => null,
    ContentLanguage.simplifiedChinese => 'zh-CN',
    ContentLanguage.japanese => 'ja',
    ContentLanguage.english => 'en',
  };
  AppPreferences copyWith({
    AppAppearance? appearance,
    MotionPreference? motion,
    bool? followSystemLanguage,
    ContentLanguage? contentLanguage,
    ListImageQuality? listQuality,
    bool? cellularPreload,
    AnimationAutoplay? autoplay,
    bool? privacyMode,
    bool? backgroundPrivacy,
    ThemePreferences? theme,
    ArtworkDisplayPreferences? artworkDisplay,
    InteractionPreferences? interaction,
  }) => AppPreferences(
    appearance: appearance ?? this.appearance,
    motion: motion ?? this.motion,
    followSystemLanguage: followSystemLanguage ?? this.followSystemLanguage,
    contentLanguage: contentLanguage ?? this.contentLanguage,
    listQuality: listQuality ?? this.listQuality,
    cellularPreload: cellularPreload ?? this.cellularPreload,
    autoplay: autoplay ?? this.autoplay,
    privacyMode: privacyMode ?? this.privacyMode,
    backgroundPrivacy: backgroundPrivacy ?? this.backgroundPrivacy,
    theme: theme ?? this.theme,
    artworkDisplay: artworkDisplay ?? this.artworkDisplay,
    interaction: interaction ?? this.interaction,
  );
}

abstract interface class AppPreferencesRepository {
  Future<AppPreferences> read();
  Future<void> write(AppPreferences value);
}
