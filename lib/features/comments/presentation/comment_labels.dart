import 'package:pixivo/l10n/app_strings.dart';

import '../../../core/errors/app_failure.dart';

String commentFailureLabel(AppFailure? failure) =>
    defaultAppStrings.authorizationRejection(failure) ??
    switch (failure?.kind) {
      AppFailureKind.authenticationRequired =>
        defaultAppStrings.commentLabelsCommentFailureLabel,
      AppFailureKind.permissionDenied =>
        defaultAppStrings.commentLabelsCommentFailureLabel2,
      AppFailureKind.notFound =>
        defaultAppStrings.commentLabelsCommentFailureLabel3,
      AppFailureKind.rateLimited =>
        defaultAppStrings.commentLabelsCommentFailureLabel4,
      AppFailureKind.network || AppFailureKind.timeout =>
        defaultAppStrings.commentLabelsCommentFailureLabel5,
      AppFailureKind.invalidData =>
        defaultAppStrings.commentLabelsCommentFailureLabel6,
      AppFailureKind.serviceUnavailable =>
        defaultAppStrings.commentLabelsCommentFailureLabel7,
      _ => defaultAppStrings.commentLabelsCommentFailureLabel8,
    };
