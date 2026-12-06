enum StartupDestination {
  recommended,
  illustration,
  manga,
  animation,
  novel,
  discover,
  profile,
  lastHome;

  String get location => switch (this) {
    discover => '/discover',
    profile => '/profile',
    recommended || lastHome => '/home',
    _ => '/home?category=$name',
  };

  static StartupDestination? fromRoot(Uri uri) {
    if (uri.hasScheme || uri.hasAuthority || uri.fragment.isNotEmpty) {
      return null;
    }
    if (uri.path == '/discover' && uri.query.isEmpty) return discover;
    if (uri.path == '/profile' && uri.query.isEmpty) return profile;
    if (uri.path != '/home') return null;
    if (uri.query.isEmpty) return recommended;
    if (uri.queryParameters.length != 1) return null;
    return [
      illustration,
      manga,
      animation,
      novel,
    ].where((v) => v.name == uri.queryParameters['category']).firstOrNull;
  }
}

enum DefaultBookmarkRange { public, private, lastUsed }

final class InteractionPreferences {
  const InteractionPreferences({
    this.startup = StartupDestination.recommended,
    this.bookmarkRange = DefaultBookmarkRange.public,
    this.directBookmark = true,
    this.bookmarkNotice = true,
    this.likeHaptics = true,
    this.bookmarkHaptics = true,
  });
  final StartupDestination startup;
  final DefaultBookmarkRange bookmarkRange;
  final bool directBookmark, bookmarkNotice, likeHaptics, bookmarkHaptics;

  InteractionPreferences copyWith({
    StartupDestination? startup,
    DefaultBookmarkRange? bookmarkRange,
    bool? directBookmark,
    bool? bookmarkNotice,
    bool? likeHaptics,
    bool? bookmarkHaptics,
  }) => InteractionPreferences(
    startup: startup ?? this.startup,
    bookmarkRange: bookmarkRange ?? this.bookmarkRange,
    directBookmark: directBookmark ?? this.directBookmark,
    bookmarkNotice: bookmarkNotice ?? this.bookmarkNotice,
    likeHaptics: likeHaptics ?? this.likeHaptics,
    bookmarkHaptics: bookmarkHaptics ?? this.bookmarkHaptics,
  );
}

/// Only an allowlisted root/category can be persisted, never an arbitrary URI.
abstract interface class LastHomeRepository {
  Future<StartupDestination?> read();
  Future<void> write(StartupDestination destination);
}

abstract interface class InteractionHaptics {
  Future<void> lightImpact();
}
