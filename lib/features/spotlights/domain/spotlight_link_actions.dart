import 'spotlight.dart';

typedef SpotlightShareOrigin = ({
  double left,
  double top,
  double width,
  double height,
});

enum SpotlightLinkResult { opened, copied, shared, dismissed, unavailable }

enum SpotlightLinkAction { browser, copy, share }

Uri checkedSpotlightUri(String id, Uri uri) {
  final checked = spotlightArticleUri(uri.toString());
  if (!RegExp(r'^[1-9][0-9]*$').hasMatch(id) ||
      checked == null ||
      checked.pathSegments.where((p) => p.isNotEmpty).last != id) {
    throw ArgumentError('Invalid spotlight target');
  }
  return checked;
}

abstract interface class SpotlightLinkActions {
  Future<bool> open(String id, Uri uri);
  Future<void> copy(String id, Uri uri);
  Future<SpotlightLinkResult> share(
    String id,
    Uri uri, {
    required SpotlightShareOrigin origin,
  });
}
