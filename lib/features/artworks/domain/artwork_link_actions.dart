Uri officialArtworkUri(String id) {
  if (!RegExp(r'^[1-9]\d*$').hasMatch(id)) {
    throw ArgumentError.value(
      id,
      'id',
      'A positive numeric artwork ID is required.',
    );
  }
  return Uri.https('www.pixiv.net', '/artworks/$id');
}

abstract interface class ArtworkLinkActions {
  Future<void> copyLink(String id);
  Future<bool> open(String id);
}
