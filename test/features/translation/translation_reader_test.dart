import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:photo_view/photo_view_gallery.dart';
import 'package:pixivo/app/router.dart';
import 'package:pixivo/features/translation/presentation/translation_settings_page.dart';

import '../../support/manga_flow.dart';
import '../../support/image_loading.dart';

void main() {
  testWidgets(
    'AI settings pop retains reader element page and translation panel',
    (tester) async {
      final container = await mountMangaApp(tester);
      container.read(appRouterProvider).push('/artworks/demo-chapter-1/read');
      await settleImageWidgets(tester);
      await tester.tap(find.byTooltip('下一页'));
      await settleImageWidgets(tester);
      final readerElement = tester.element(find.byType(PhotoViewGallery));
      expect(find.text('2 / 4'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('manga-translation')));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(TextButton, '服务设置'));
      await tester.pumpAndSettle();
      expect(find.byType(TranslationSettingsPage), findsOneWidget);
      await tester.tap(find.text('暂不设置'));
      await settleImageWidgets(tester);
      expect(find.byType(TranslationSettingsPage), findsNothing);
      expect(find.text('模型仅提供文字翻译；漫画识别与译文覆盖尚未接入，当前继续阅读原图。'), findsOneWidget);
      await tester.tap(find.byTooltip('关闭'));
      await tester.pumpAndSettle();
      expect(find.text('2 / 4'), findsOneWidget);
      expect(
        identical(tester.element(find.byType(PhotoViewGallery)), readerElement),
        isTrue,
      );
      expect(tester.takeException(), isNull);
    },
  );
}
