/// Public links only. Tag text is one encoded path segment, never a URL.
String normalizeTag(String value) {
  final tag = value.trim();
  if (tag.isEmpty || RegExp(r'[\x00-\x1f\x7f]').hasMatch(tag)) {
    throw ArgumentError('A tag must contain non-control text.');
  }
  return tag;
}

String tagDetailLocation(String tag) =>
    Uri(path: '/tags', queryParameters: {'name': normalizeTag(tag)}).toString();

Uri officialTagUri(String tag) => Uri(
  scheme: 'https',
  host: 'www.pixiv.net',
  pathSegments: ['tags', normalizeTag(tag), 'artworks'],
);

enum TagShareOutcome { shared, dismissed, unavailable }

final class TagShareOrigin {
  const TagShareOrigin(this.left, this.top, this.width, this.height);
  final double left, top, width, height;
  bool get isValid =>
      [left, top, width, height].every((value) => value.isFinite) &&
      width > 0 &&
      height > 0;
}

abstract interface class TagActions {
  Future<TagShareOutcome> share(String tag, {required TagShareOrigin origin});
  Future<void> copyLink(String tag);
  Future<bool> open(String tag);
}
