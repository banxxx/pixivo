/// Device-wide appearance customization, independent of account content.
final class ThemePreferences {
  const ThemePreferences({this.accentArgb})
    : assert(
        accentArgb == null ||
            (accentArgb >= 0xff000000 && accentArgb <= 0xffffffff),
      );

  /// Null keeps the reviewed Pixivo palette. Custom accents are opaque sRGB.
  final int? accentArgb;
}
