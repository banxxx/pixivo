import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_web_auth_2/flutter_web_auth_2.dart';
import 'package:flutter_web_auth_2_platform_interface/flutter_web_auth_2_platform_interface.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/network/cancellation_signal.dart';
import '../domain/auth_browser.dart';

/// Uses the system authentication browser. The repository validates the exact
/// callback destination and binds its authorization code to the PKCE verifier.
final class SystemAuthBrowser
    with WidgetsBindingObserver
    implements AuthBrowser {
  SystemAuthBrowser({
    FlutterWebAuth2Platform? platform,
    TargetPlatform? targetPlatform,
  }) : _platform = platform ?? FlutterWebAuth2Platform.instance,
       _targetPlatform = targetPlatform ?? defaultTargetPlatform {
    _platformState = _platformStates[_platform] ??= _PlatformState();
  }

  // The plugin owns one callback registry per platform instance. Share its
  // cleanup barrier even when app composition replaces this adapter.
  static final _platformStates = Expando<_PlatformState>();
  final FlutterWebAuth2Platform _platform;
  final TargetPlatform _targetPlatform;
  late final _PlatformState _platformState;
  _AuthorizationAttempt? _attempt;
  bool _disposed = false;

  @override
  Future<Uri?> authorize(
    Uri authorizationUri, {
    required String callbackScheme,
    required CancellationSignal cancellation,
  }) {
    if (_disposed) throw const RequestCancelled();
    cancellation.throwIfCancelled();
    if (authorizationUri.scheme != 'https' ||
        authorizationUri.host.isEmpty ||
        authorizationUri.userInfo.isNotEmpty ||
        authorizationUri.hasFragment ||
        !RegExp(r'^[a-z][a-z0-9+.-]*$').hasMatch(callbackScheme)) {
      throw const AppFailure(AppFailureKind.invalidData);
    }
    if (_platformState.active != null) {
      throw const AppFailure(AppFailureKind.unknown);
    }
    final attempt = _AuthorizationAttempt(callbackScheme);
    _attempt = attempt;
    _platformState.active = attempt;
    attempt.detach = cancellation.onCancel(() {
      _finish(attempt, error: const RequestCancelled());
    });
    unawaited(_launch(attempt, authorizationUri));
    return attempt.result.future;
  }

  Future<void> _launch(
    _AuthorizationAttempt attempt,
    Uri authorizationUri,
  ) async {
    try {
      // Startup cleanup also retries any cleanup that previously failed.
      await _queueCleanup();
      if (!_owns(attempt)) return;
      attempt.launched = true;
      if (_targetPlatform == TargetPlatform.android) {
        WidgetsBinding.instance.addObserver(this);
        attempt.observingLifecycle = true;
      }
      final callback = await _platform.authenticate(
        url: authorizationUri.toString(),
        callbackUrlScheme: attempt.callbackScheme,
        options: const FlutterWebAuth2Options(
          useWebview: false,
          cancelOnResume: false,
        ).toJson(),
      );
      if (!_owns(attempt)) return;
      final uri = Uri.tryParse(callback);
      if (uri == null ||
          uri.scheme != attempt.callbackScheme ||
          uri.userInfo.isNotEmpty ||
          uri.hasFragment) {
        _finish(attempt, error: const AppFailure(AppFailureKind.invalidData));
        return;
      }
      _finish(attempt, callback: uri);
    } on PlatformException catch (error) {
      if (error.code == 'CANCELED') {
        _finish(attempt);
      } else {
        _finish(attempt, error: const AppFailure(AppFailureKind.unknown));
      }
    } catch (_) {
      _finish(attempt, error: const AppFailure(AppFailureKind.unknown));
    }
  }

  Future<void> _queueCleanup({_AuthorizationAttempt? ifCurrent}) {
    final cleanup = _platformState.cleanupTail.then<void>((_) async {
      if (ifCurrent == null || _owns(ifCurrent)) {
        await _platform.clearAllDanglingCalls();
      }
    });
    _platformState.cleanupTail = cleanup.then<void>(
      (_) {},
      onError: (Object _, StackTrace _) {},
    );
    return cleanup;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final attempt = _attempt;
    if (attempt == null || !attempt.observingLifecycle) return;
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      attempt.leftApplication = true;
    } else if (state == AppLifecycleState.resumed && attempt.leftApplication) {
      attempt.leftApplication = false;
      unawaited(_cancelOnAndroidResume(attempt));
    }
  }

  Future<void> _cancelOnAndroidResume(_AuthorizationAttempt attempt) async {
    try {
      // Custom Tab dismissal only returns to the Flutter activity. Native
      // cleanup completes the registered callback with CANCELED. Check again
      // when the queue executes because a valid callback may arrive first.
      await _queueCleanup(ifCurrent: attempt);
      if (_owns(attempt)) _finish(attempt);
    } catch (_) {
      _finish(attempt, error: const AppFailure(AppFailureKind.unknown));
    }
  }

  bool _owns(_AuthorizationAttempt attempt) =>
      identical(_attempt, attempt) && identical(_platformState.active, attempt);

  void _finish(_AuthorizationAttempt attempt, {Uri? callback, Object? error}) {
    if (!_owns(attempt)) return;
    attempt.detach?.call();
    if (attempt.observingLifecycle) {
      WidgetsBinding.instance.removeObserver(this);
    }
    _attempt = null;
    _platformState.active = null;
    if (attempt.launched) {
      // Enqueue before exposing completion, so a new authorization cannot be
      // cancelled by a cleanup initiated for this completed attempt.
      unawaited(_queueCleanup().catchError((Object _) {}));
    }
    if (error == null) {
      attempt.result.complete(callback);
    } else {
      attempt.result.completeError(error);
    }
  }

  @override
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    final attempt = _attempt;
    if (attempt != null) _finish(attempt, error: const RequestCancelled());
  }
}

final class _AuthorizationAttempt {
  _AuthorizationAttempt(this.callbackScheme);

  final String callbackScheme;
  final result = Completer<Uri?>();
  void Function()? detach;
  bool launched = false;
  bool observingLifecycle = false;
  bool leftApplication = false;
}

final class _PlatformState {
  Future<void> cleanupTail = Future.value();
  _AuthorizationAttempt? active;
}
