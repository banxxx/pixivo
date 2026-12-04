abstract interface class ViewingPreferencesRepository {
  Future<bool?> readImmersiveArtwork();

  Future<void> writeImmersiveArtwork(bool enabled);
}
