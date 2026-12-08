import 'package:flutter/foundation.dart';

import '../domain/manga_typesetting.dart';

/// Reader-session layout only. Applying or undoing never calls a translation service.
final class MangaTypesettingController extends ChangeNotifier {
  MangaTypesettingController({required this.isCurrent});
  final bool Function(MangaLayoutTarget) isCurrent;
  final _options = <MangaRegionKey, MangaLayoutOptions>{};
  Map<MangaRegionKey, (MangaLayoutTarget, MangaLayoutOptions?)> _undo = {};
  bool _disposed = false;
  bool get canUndo => !_disposed && _undo.values.any((v) => isCurrent(v.$1));
  MangaLayoutOptions options(MangaLayoutTarget target) =>
      _options[target.key] ?? const MangaLayoutOptions();

  MangaLayoutChange apply(
    Iterable<MangaLayoutTarget> targets,
    MangaLayoutOptions options, {
    required bool Function(MangaLayoutTarget, MangaLayoutOptions) fits,
  }) {
    if (_disposed) return const MangaLayoutChange(0, 0);
    final snapshot = targets.toList(growable: false);
    final accepted = <MangaRegionKey, MangaLayoutTarget>{};
    var skipped = 0;
    for (final target in snapshot) {
      if (!isCurrent(target) || !fits(target, options)) {
        skipped++;
      } else {
        accepted[target.key] = target;
      }
    }
    if (accepted.isNotEmpty) {
      _undo = {
        for (final e in accepted.entries) e.key: (e.value, _options[e.key]),
      };
      for (final key in accepted.keys) {
        _options[key] = options;
      }
      notifyListeners();
    }
    return MangaLayoutChange(accepted.length, skipped);
  }

  int undo() {
    if (_disposed) return 0;
    var restored = 0;
    for (final e in _undo.entries) {
      if (!isCurrent(e.value.$1)) continue;
      final previous = e.value.$2;
      if (previous == null) {
        _options.remove(e.key);
      } else {
        _options[e.key] = previous;
      }
      restored++;
    }
    _undo = {};
    if (restored > 0) notifyListeners();
    return restored;
  }

  @override
  void dispose() {
    _disposed = true;
    _options.clear();
    _undo.clear();
    super.dispose();
  }
}
