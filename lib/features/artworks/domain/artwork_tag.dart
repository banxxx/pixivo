final class ArtworkTag {
  ArtworkTag({required this.name, this.translatedName}) {
    if (name.trim().isEmpty) {
      throw ArgumentError.value(name, 'name', 'A tag name must not be blank.');
    }
  }

  final String name;
  final String? translatedName;
}
