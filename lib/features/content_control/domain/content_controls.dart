import '../../../core/network/cancellation_signal.dart';
import '../../artworks/domain/artwork.dart';

enum HiddenContentKind { artwork, artist, tag }

final class HiddenContentRule {
  HiddenContentRule({required this.kind, required String value, String? label})
    : value = value.trim(),
      label = label == null || label.trim().isEmpty
          ? value.trim()
          : label.trim() {
    if (this.value.isEmpty) throw ArgumentError('A hidden rule needs a value.');
  }
  final HiddenContentKind kind;
  final String value;
  final String label;
  bool matches(Artwork item) => switch (kind) {
    HiddenContentKind.artwork => item.id == value,
    HiddenContentKind.artist => item.artist.id == value,
    HiddenContentKind.tag => item.tags.any((tag) => tag.name == value),
  };
  @override
  bool operator ==(Object other) =>
      other is HiddenContentRule && kind == other.kind && value == other.value;
  @override
  int get hashCode => Object.hash(kind, value);
  @override
  String toString() => 'HiddenContentRule(${kind.name})';
}

final class LocalContentControls {
  LocalContentControls({
    this.reduceSensitive = false,
    this.confirmSensitive = true,
    this.hideAi = false,
    this.hideBookmarked = false,
    Iterable<HiddenContentRule> rules = const [],
  }) : rules = List.unmodifiable(rules.toSet());
  final bool reduceSensitive;
  final bool confirmSensitive;
  final bool hideAi;

  /// Only affects recommendation streams; saved collections remain intact.
  final bool hideBookmarked;
  final List<HiddenContentRule> rules;

  LocalContentControls copyWith({
    bool? reduceSensitive,
    bool? confirmSensitive,
    bool? hideAi,
    bool? hideBookmarked,
    Iterable<HiddenContentRule>? rules,
  }) => LocalContentControls(
    reduceSensitive: reduceSensitive ?? this.reduceSensitive,
    confirmSensitive: confirmSensitive ?? this.confirmSensitive,
    hideAi: hideAi ?? this.hideAi,
    hideBookmarked: hideBookmarked ?? this.hideBookmarked,
    rules: rules ?? this.rules,
  );
}

abstract interface class ContentControlsRepository {
  Future<LocalContentControls> read();
  Future<void> write(LocalContentControls value);
}

final class AccountContentPreferences {
  const AccountContentPreferences({
    required this.showAi,
    required this.restrictedMode,
  });
  final bool showAi;
  final bool restrictedMode;
}

abstract interface class AccountContentRepository {
  Future<AccountContentPreferences> read({CancellationSignal? cancellation});
  Future<void> setShowAi(bool value, {CancellationSignal? cancellation});
  Future<void> setRestrictedMode(
    bool value, {
    CancellationSignal? cancellation,
  });
}
