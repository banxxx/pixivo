import 'package:flutter_riverpod/flutter_riverpod.dart';

final immersiveArtworkProvider =
    NotifierProvider<ImmersiveArtwork, bool>(ImmersiveArtwork.new);

/// The preview keeps preferences in memory. Persistence belongs in a repository.
class ImmersiveArtwork extends Notifier<bool> {
  @override
  bool build() => true;

  void setEnabled(bool enabled) => state = enabled;
}
