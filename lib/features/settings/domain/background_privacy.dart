abstract interface class BackgroundPrivacyAdapter {
  Future<void> setEnabled(bool enabled);
}

/// Safe default for isolated previews and synthetic tests.
class MemoryBackgroundPrivacy implements BackgroundPrivacyAdapter {
  @override
  Future<void> setEnabled(bool enabled) async {}
}
