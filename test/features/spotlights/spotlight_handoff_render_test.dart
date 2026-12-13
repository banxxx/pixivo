import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/closeout_preview.dart';
import '../../support/image_loading.dart';
import '../../support/spotlight_detail_fakes.dart';

void main() {
  for (final narrow in [false, true]) {
    final label = narrow ? 'dark-large' : 'standard';
    testWidgets('T3 detail, return, recovery and sheet $label', (t) async {
      await prepareCloseoutView(t, narrow: narrow);
      final f = SpotFixture();
      final screen = GlobalKey();
      addTearDown(() => f.dispose(t));
      await f.mount(t, large: narrow, dark: narrow, captureKey: screen);
      final geometry = <String, List<double>>{};
      final prefix = 'spotlight-handoff-$label';
      Future<void> shot(String name) =>
          closeoutShot(t, screen, '$prefix-$name');
      Rect measure(String key, {String? name, bool hit = false}) {
        if (hit) {
          expect(spotKey(key).hitTestable(), findsOneWidget, reason: key);
        }
        final rect = t.getRect(spotKey(key));
        geometry[name ?? key] = [rect.left, rect.top, rect.width, rect.height];
        return rect;
      }

      measure('spot-detail-hero');
      measure('spot-browser', hit: true);
      measure('spot-share', hit: true);
      final bar = measure('spot-bottom');
      await shot('detail');
      f.links.opened = false;
      await spotTap(t, 'spot-browser');
      expect(measure('spot-notice', name: 'failure').bottom, lessThan(bar.top));
      measure('spot-browser-retry', hit: true);
      expect(
        t.getRect(find.byType(ListView)).bottom,
        lessThanOrEqualTo(t.getRect(spotKey('spot-notice')).top),
      );
      await shot('retry');
      f.links.opened = true;
      await spotTap(t, 'spot-browser-retry');
      expect(measure('spot-notice', name: 'opened').bottom, lessThan(bar.top));
      await shot('opened');
      await spotTap(t, 'spot-share');
      expect(spotKey('spot-notice'), findsNothing);
      measure('spot-share-sheet');
      measure('spot-share-close', hit: true);
      final cancel = measure('spot-share-cancel', hit: true);
      expect(cancel.bottom, lessThanOrEqualTo((narrow ? 640 : 844) - 34));
      await shot('sheet');
      for (final action in ['system', 'browser', 'copy']) {
        final key = 'spot-share-$action';
        await t.ensureVisible(spotKey(key));
        await settleImageWidgets(t);
        final tile = measure(key, hit: true);
        expect(tile.height, greaterThanOrEqualTo(48));
        expect(tile.width, greaterThanOrEqualTo(48));
        await spotTap(t, key);
      }
      expect(
        measure('spot-share-feedback', hit: true).bottom,
        lessThan(cancel.top),
      );
      await shot('copied');
      await spotTap(t, 'spot-share-cancel');
      expect(spotKey('spot-browser').hitTestable(), findsOneWidget);
      expect(f.links.calls, hasLength(5));
      await t.runAsync(
        () =>
            File('../artifacts/ui-implementation/$prefix-geometry.json')
                .writeAsString(jsonEncode(geometry)),
      );
    });
  }
}
