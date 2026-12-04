import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Future<void> confirmBookmarkVisibility(
  WidgetTester tester, {
  bool private = false,
}) async {
  await tester.pumpAndSettle();
  await tester.tap(
    find.byKey(
      ValueKey('bookmark-visibility-${private ? 'private' : 'public'}'),
    ),
  );
  await tester.tap(find.byKey(const ValueKey('bookmark-save')));
  await tester.pumpAndSettle();
}
