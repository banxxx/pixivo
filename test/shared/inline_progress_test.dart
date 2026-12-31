import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/app/theme/app_theme.dart';
import 'package:pixivo/features/artists/application/artist_follow_controller.dart';
import 'package:pixivo/features/artists/presentation/artist_follow_button.dart';
import 'package:pixivo/features/artworks/application/bookmark_controller.dart';
import 'package:pixivo/features/artworks/presentation/widgets/artwork_bookmark_control.dart';
import 'package:pixivo/features/auth/application/auth_providers.dart';
import 'package:pixivo/l10n/app_strings.dart';
import 'package:pixivo/shared/widgets/app_glyph.dart';
import 'package:pixivo/shared/widgets/app_image_action.dart';
import 'package:pixivo/shared/widgets/app_loading.dart';

import '../support/detail_fakes.dart';

void main() {
  final artwork = detailWork().artwork;
  Widget host(Widget child, {bool reduced = false}) => ProviderScope(
    overrides: [
      currentUserIdProvider.overrideWithValue(null),
      bookmarkProvider(artwork.id)
          .overrideWithValue(BookmarkState(isSaving: true)),
      artistFollowProvider(artwork.artist.id!)
          .overrideWithValue(const ArtistFollowState(isReconciling: true)),
    ],
    child: MaterialApp(
      theme: AppTheme.light,
      locale: const Locale('zh'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      home: Scaffold(
        body: MediaQuery(
          data: MediaQueryData(disableAnimations: reduced),
          child: Center(child: child),
        ),
      ),
    ),
  );

  for (final (name, size, onDark, control) in [
    (
      'card',
      14.0,
      false,
      ArtworkBookmarkControl(artwork: artwork, cardStyle: true),
    ),
    (
      'detail',
      14.0,
      false,
      ArtworkBookmarkControl(artwork: artwork, detailStyle: true),
    ),
    (
      'viewer',
      20.0,
      true,
      ArtworkBookmarkControl(artwork: artwork, viewerStyle: true),
    ),
    (
      'reader',
      22.0,
      true,
      ArtworkBookmarkControl(artwork: artwork, readerStyle: true),
    ),
    (
      'compact follow',
      13.0,
      false,
      ArtistFollowButton(artist: artwork.artist, compact: true),
    ),
    ('follow', 18.0, false, ArtistFollowButton(artist: artwork.artist)),
    (
      'refresh',
      14.0,
      false,
      const AppListStatusNotice(AppListStatus.refreshing),
    ),
  ]) {
    testWidgets('$name uses its own progress bounds and foreground', (t) async {
      await t.pumpWidget(host(control));
      await t.pump();
      final ring = find.byType(CircularProgressIndicator);
      expect(t.getSize(ring), Size.square(size));
      final indicator = t.widget<CircularProgressIndicator>(ring);
      expect(indicator.padding, EdgeInsets.zero);
      expect(
        indicator.strokeAlign,
        CircularProgressIndicator.strokeAlignInside,
      );
      expect(indicator.color, onDark ? Colors.white : AppColors.accent);
      if (onDark) expect(indicator.backgroundColor, const Color(0x38FFFFFF));
      await t.pumpWidget(host(control, reduced: true));
      await t.pumpAndSettle();
      expect(ring, findsNothing);
      final still = find.byWidgetPredicate(
        (w) => w is AppGlyphIcon && w.glyph == AppGlyph.loaderCircle,
      );
      expect(t.getSize(still), Size.square(size));
      expect(
        t.widget<AppGlyphIcon>(still).color,
        onDark ? Colors.white : AppColors.accent,
      );
      expect(find.byIcon(Icons.refresh), findsNothing);
    });
  }

  testWidgets('busy viewer action blocks taps without moving its label', (
    t,
  ) async {
    var presses = 0;
    Widget action(bool busy) => AppImageAction(
      label: '下载',
      tooltip: '下载',
      icon: const Icon(Icons.download, size: 20),
      busy: busy,
      onPressed: () => presses++,
      onLongPress: () => presses++,
    );
    await t.pumpWidget(host(action(false)));
    final button = find.byType(TextButton);
    final label = t.getRect(find.text('下载'));
    final bounds = t.getRect(button);
    await t.pumpWidget(host(action(true)));
    expect(t.getRect(button), bounds);
    expect(t.getRect(find.text('下载')), label);
    expect(
      t.getSize(find.byType(CircularProgressIndicator)),
      const Size.square(20),
    );
    await t.tap(button);
    await t.longPress(button);
    expect(presses, 0);
    await t.pumpWidget(host(action(false)));
    await t.tap(button);
    expect(presses, 1);
  });
}
