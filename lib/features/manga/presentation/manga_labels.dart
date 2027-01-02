import 'package:pixivo/l10n/app_strings.dart';

import '../../../core/errors/app_failure.dart';
import '../domain/manga_reading.dart';

String mangaModeLabel(MangaReadingMode mode) => switch (mode) {
  MangaReadingMode.rightToLeft => defaultAppStrings.mangaLabelsMangaModeLabel,
  MangaReadingMode.leftToRight => defaultAppStrings.mangaLabelsMangaModeLabel2,
  MangaReadingMode.continuous => defaultAppStrings.mangaLabelsMangaModeLabel3,
};

String mangaFailureLabel(Object? error) =>
    defaultAppStrings.authorizationRejection(error) ??
    switch (error) {
      AppFailure(kind: AppFailureKind.authenticationRequired) =>
        defaultAppStrings.failureSignIn,
      AppFailure(kind: AppFailureKind.permissionDenied) =>
        defaultAppStrings.mangaLabelsMangaFailureLabel,
      AppFailure(kind: AppFailureKind.notFound) =>
        defaultAppStrings.mangaLabelsMangaFailureLabel2,
      AppFailure(kind: AppFailureKind.rateLimited) =>
        defaultAppStrings.failureRateLimited,
      AppFailure(kind: AppFailureKind.invalidData) =>
        defaultAppStrings.mangaLabelsMangaFailureLabel3,
      AppFailure(kind: AppFailureKind.storage) =>
        defaultAppStrings.mangaLabelsMangaFailureLabel4,
      _ => defaultAppStrings.failureLoading,
    };
