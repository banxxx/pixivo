import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:pixivo/l10n/app_strings.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/config/app_data_mode.dart';
import '../application/auth_state.dart';

String accountStatusTitle(AuthState account) => switch (account.phase) {
  AuthPhase.initializing => defaultAppStrings.accountPageStatusTitle,
  AuthPhase.signedOut when !account.authorizationAvailable =>
    defaultAppStrings.accountPageStatusTitle2,
  AuthPhase.signedOut => defaultAppStrings.accountPageStatusTitle3,
  AuthPhase.authorizing => defaultAppStrings.accountPageStatusTitle4,
  AuthPhase.signedIn => defaultAppStrings.accountPageStatusTitle5,
  AuthPhase.refreshing => defaultAppStrings.accountPageStatusTitle6,
  AuthPhase.signingOut => defaultAppStrings.accountPageStatusTitle7,
  AuthPhase.switching => defaultAppStrings.accountPageStatusTitle8,
  AuthPhase.requiresLogin => defaultAppStrings.accountPageStatusTitle9,
};

String accountStatusDescription(AuthState account, AppDataMode dataMode) =>
    switch (account.phase) {
      AuthPhase.initializing => defaultAppStrings.accountPageStatusDescription,
      AuthPhase.signedOut when !account.authorizationAvailable =>
        dataMode == AppDataMode.online
            ? defaultAppStrings.accountPageStatusDescription2
            : defaultAppStrings.accountPageStatusDescription3,
      AuthPhase.signedOut => defaultAppStrings.accountPageStatusDescription4,
      AuthPhase.authorizing => defaultAppStrings.accountPageStatusDescription5,
      AuthPhase.signedIn => defaultAppStrings.accountPageStatusDescription6,
      AuthPhase.refreshing => defaultAppStrings.accountPageStatusDescription7,
      AuthPhase.signingOut => defaultAppStrings.accountPageStatusDescription8,
      AuthPhase.switching => defaultAppStrings.accountPageStatusDescription9,
      AuthPhase.requiresLogin =>
        defaultAppStrings.accountPageStatusDescription10,
    };

String accountFailureMessage(AuthState account) {
  switch (account.issue) {
    case AuthIssue.restore:
      return defaultAppStrings.accountPageFailureMessage;
    case AuthIssue.persist:
      return defaultAppStrings.accountPageFailureMessage2;
    case AuthIssue.clear:
      return defaultAppStrings.accountPageFailureMessage3;
    case AuthIssue.select:
      return defaultAppStrings.accountPageFailureMessage4;
    case AuthIssue.identity:
      return defaultAppStrings.accountPageFailureMessage5;
    case AuthIssue.authorize:
    case AuthIssue.refresh:
      final failure = account.failure;
      final message = _authFailureMessage(failure);
      // Timeouts already identify the stage. Show the diagnostic inline for
      // less specific failures so a tester never needs to share raw Logcat.
      if (kDebugMode &&
          failure != null &&
          (failure.authReason != null ||
              failure.kind == AppFailureKind.unknown ||
              failure.kind == AppFailureKind.invalidData)) {
        return '$message\n${account.authFailureCode}';
      }
      return message;
    case null:
      return '';
  }
}

String _authFailureMessage(AppFailure? failure) {
  final strings = defaultAppStrings;
  return switch (failure?.authReason) {
    AuthFailureReason.browser => strings.authBrowserFailed,
    AuthFailureReason.callback => strings.authCallbackInvalid,
    AuthFailureReason.state => strings.authCallbackStale,
    AuthFailureReason.denied => strings.authBrowserDenied,
    AuthFailureReason.tls => strings.authSecureConnectionFailed,
    AuthFailureReason.proxy => strings.authProxyFailed,
    AuthFailureReason.redirect => strings.authRedirectBlocked,
    AuthFailureReason.client => strings.authClientRejected,
    AuthFailureReason.request => strings.authRequestInvalid,
    AuthFailureReason.transport => strings.accountPageFailureMessage6,
    AuthFailureReason.rejected => strings.authRequestRejected,
    AuthFailureReason.http
        when failure?.kind == AppFailureKind.unknown ||
            failure?.kind == AppFailureKind.notFound =>
      strings.authRequestRejected,
    AuthFailureReason.json => strings.authResponseInvalid,
    AuthFailureReason.fields ||
    AuthFailureReason.lifetime => strings.authResponseIncomplete,
    AuthFailureReason.account => strings.authAccountInvalid,
    AuthFailureReason.conflict => strings.authResponseConflict,
    _ => switch (failure?.kind) {
      AppFailureKind.network => defaultAppStrings.accountPageFailureMessage6,
      AppFailureKind.timeout => switch (failure?.timeoutStage) {
        TimeoutStage.connect => defaultAppStrings.authConnectTimeout,
        TimeoutStage.send => defaultAppStrings.authSendTimeout,
        TimeoutStage.receive => defaultAppStrings.authReceiveTimeout,
        TimeoutStage.server => defaultAppStrings.authServerTimeout,
        TimeoutStage.expired => defaultAppStrings.authResultExpired,
        null => defaultAppStrings.accountPageFailureMessage7,
      },
      AppFailureKind.authenticationRequired =>
        defaultAppStrings.accountPageFailureMessage8,
      AppFailureKind.permissionDenied =>
        defaultAppStrings.accountPageFailureMessage9,
      AppFailureKind.rateLimited =>
        defaultAppStrings.accountPageFailureMessage10,
      AppFailureKind.serviceUnavailable =>
        defaultAppStrings.accountPageFailureMessage11,
      _ => defaultAppStrings.accountPageFailureMessage12,
    },
  };
}

String accountRetryLabel(AuthIssue issue) => switch (issue) {
  AuthIssue.restore => defaultAppStrings.reload,
  AuthIssue.persist => defaultAppStrings.accountPageRetryLabel,
  AuthIssue.clear => defaultAppStrings.accountPageRetryLabel2,
  AuthIssue.select => defaultAppStrings.accountPageRetryLabel3,
  AuthIssue.identity => defaultAppStrings.accountPageRetryLabel4,
  AuthIssue.authorize || AuthIssue.refresh => defaultAppStrings.retry,
};
