import 'dart:async';

import 'package:material_ui/material_ui.dart';

/// Owns only the routes opened by one modal interaction.
final class ModalActionSession extends ChangeNotifier
    with WidgetsBindingObserver {
  ModalActionSession({required this.sourceIsValid, this.sourceChanges}) {
    WidgetsBinding.instance.addObserver(this);
    sourceChanges?.addListener(check);
    _resumed =
        WidgetsBinding.instance.lifecycleState == null ||
        WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;
  }

  final bool Function() sourceIsValid;
  final Listenable? sourceChanges;
  final _routes = <ModalRoute<dynamic>>[];
  bool _closed = false, _disposed = false, _opening = true;
  bool _resumed = true;
  int _externalActions = 0;
  Completer<void>? _foreground;
  Timer? _externalHandoff;
  bool _returningFromExternal = false;
  bool _externalSawBackground = false;

  bool get valid => !_closed && !_disposed && sourceIsValid();
  bool current(ModalRoute<dynamic>? route) =>
      valid && _resumed && route?.isCurrent == true;

  void attach(ModalRoute<dynamic>? route) {
    if (route == null || _routes.contains(route)) return;
    if (_closed || _disposed) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (route.isActive) route.navigator?.removeRoute(route);
      });
      return;
    }
    _routes.add(route);
    _opening = false;
  }

  void beginPreview() => _opening = true;

  void beginLocalAction() {
    _externalHandoff?.cancel();
    _externalHandoff = null;
    if (_resumed) _returningFromExternal = false;
  }

  void endPreview() {
    _opening = false;
    check();
  }

  void check() {
    if (_disposed || _closed) return;
    final active = _routes.where((route) => route.isActive).toList();
    if (!valid || (!_opening && active.isNotEmpty && !active.last.isCurrent)) {
      invalidate();
    }
  }

  /// Closing or expiring never pops a route belonging to another interaction.
  void close(ModalRoute<dynamic>? route) {
    if (!current(route)) return;
    route!.navigator!.pop();
  }

  void invalidate() {
    if (_closed || _disposed) return;
    _closed = true;
    _externalHandoff?.cancel();
    _foreground?.complete();
    _foreground = null;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      for (final route in _routes.reversed) {
        if (route.isActive) route.navigator?.removeRoute(route);
      }
      if (!_disposed) notifyListeners();
    });
  }

  /// Native sharing and external links may legitimately background the app.
  /// Keep their session, but defer UI results until the app returns.
  Future<T> external<T>(Future<T> Function() action) async {
    beginLocalAction();
    _externalActions++;
    _returningFromExternal = false;
    _externalSawBackground = false;
    try {
      return await action();
    } finally {
      if (!_resumed && valid) {
        _foreground ??= Completer<void>();
        await _foreground!.future;
      }
      // Launch APIs can finish just before the operating system sends inactive.
      if (valid && !_externalSawBackground) {
        _externalHandoff = Timer(const Duration(seconds: 2), () {
          _externalHandoff = null;
        });
      }
      _externalActions--;
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _resumed = state == AppLifecycleState.resumed;
    if (_resumed) {
      _foreground?.complete();
      _foreground = null;
      check();
      if (_returningFromExternal) beginLocalAction();
    } else if (_externalActions > 0 ||
        _externalHandoff?.isActive == true ||
        _returningFromExternal) {
      _returningFromExternal = true;
      _externalSawBackground = true;
      beginLocalAction();
    } else {
      invalidate();
    }
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    invalidate();
    _disposed = true;
    _externalHandoff?.cancel();
    sourceChanges?.removeListener(check);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }
}
