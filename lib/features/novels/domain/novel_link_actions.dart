Uri officialNovelUri(String id) {
  if (!RegExp(r'^[1-9][0-9]*$').hasMatch(id)) {
    throw ArgumentError('Invalid novel ID');
  }
  return Uri.https('www.pixiv.net', '/novel/show.php', {'id': id});
}

enum NovelShareOutcome { shared, dismissed, unavailable }

typedef NovelShareOrigin = ({
  double left,
  double top,
  double width,
  double height,
});

abstract interface class NovelLinkActions {
  Future<NovelShareOutcome> share(
    String id, {
    required NovelShareOrigin origin,
  });
  Future<void> copyLink(String id);
  Future<bool> open(String id);
}
