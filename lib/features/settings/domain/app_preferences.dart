import 'theme_preferences.dart';

enum AppAppearance { system, light, dark }

enum MotionPreference { system, reduce, full }

enum ContentLanguage { simplifiedChinese, japanese, english }

enum ListImageQuality { medium, large }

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
    this.theme = const ThemePreferences(),
  });
  final AppAppearance appearance;
  final MotionPreference motion;
  final bool followSystemLanguage;
  final ContentLanguage contentLanguage;
  final ListImageQuality listQuality;
  final bool cellularPreload;
  final AnimationAutoplay autoplay;
  final ThemePreferences theme;
  String get acceptLanguage => switch (contentLanguage) {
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
    ThemePreferences? theme,
  }) => AppPreferences(
    appearance: appearance ?? this.appearance,
    motion: motion ?? this.motion,
    followSystemLanguage: followSystemLanguage ?? this.followSystemLanguage,
    contentLanguage: contentLanguage ?? this.contentLanguage,
    listQuality: listQuality ?? this.listQuality,
    cellularPreload: cellularPreload ?? this.cellularPreload,
    autoplay: autoplay ?? this.autoplay,
    theme: theme ?? this.theme,
  );
}

abstract interface class AppPreferencesRepository {
  Future<AppPreferences> read();
  Future<void> write(AppPreferences value);
}
