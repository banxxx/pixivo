import '../../../core/network/cancellation_signal.dart';
import '../../artworks/domain/artwork.dart';

enum OfficialMuteKind { artist, tag }

final class OfficialMuteEntry {
  const OfficialMuteEntry({
    required this.kind,
    required this.value,
    required this.label,
    this.accountName,
    this.avatarUrl,
  });
  final OfficialMuteKind kind;
  final String value;
  final String label;
  final String? accountName;
  final Uri? avatarUrl;
  bool matches(Artwork artwork) => switch (kind) {
    OfficialMuteKind.artist => artwork.artist.id == value,
    OfficialMuteKind.tag => artwork.tags.any((tag) => tag.name == value),
  };
  @override
  bool operator ==(Object other) =>
      other is OfficialMuteEntry && kind == other.kind && value == other.value;
  @override
  int get hashCode => Object.hash(kind, value);
  @override
  String toString() => 'OfficialMuteEntry(${kind.name})';
}

final class OfficialMuteList {
  OfficialMuteList({
    required Iterable<OfficialMuteEntry> entries,
    required this.count,
    required this.limit,
  }) : entries = List.unmodifiable(entries);
  final List<OfficialMuteEntry> entries;
  final int count;
  final int limit;
  bool contains(OfficialMuteEntry entry) => entries.contains(entry);
  bool matches(Artwork artwork) =>
      entries.any((entry) => entry.matches(artwork));
}

abstract interface class OfficialMuteRepository {
  Future<OfficialMuteList> read({CancellationSignal? cancellation});
  Future<void> setMuted(
    OfficialMuteEntry entry,
    bool muted, {
    CancellationSignal? cancellation,
  });
}
