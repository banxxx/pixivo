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
      return switch (account.failure?.kind) {
        AppFailureKind.network => defaultAppStrings.accountPageFailureMessage6,
        AppFailureKind.timeout => defaultAppStrings.accountPageFailureMessage7,
        AppFailureKind.authenticationRequired =>
          defaultAppStrings.accountPageFailureMessage8,
        AppFailureKind.permissionDenied =>
          defaultAppStrings.accountPageFailureMessage9,
        AppFailureKind.rateLimited =>
          defaultAppStrings.accountPageFailureMessage10,
        AppFailureKind.serviceUnavailable =>
          defaultAppStrings.accountPageFailureMessage11,
        _ => defaultAppStrings.accountPageFailureMessage12,
      };
    case null:
      return '';
  }
}

String accountRetryLabel(AuthIssue issue) => switch (issue) {
  AuthIssue.restore => defaultAppStrings.reload,
  AuthIssue.persist => defaultAppStrings.accountPageRetryLabel,
  AuthIssue.clear => defaultAppStrings.accountPageRetryLabel2,
  AuthIssue.select => defaultAppStrings.accountPageRetryLabel3,
  AuthIssue.identity => defaultAppStrings.accountPageRetryLabel4,
  AuthIssue.authorize || AuthIssue.refresh => defaultAppStrings.retry,
};
