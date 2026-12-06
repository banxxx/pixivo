import 'package:pixivo/l10n/app_strings.dart';

import '../domain/download_models.dart';

String downloadQualityLabel(DownloadQuality value) => switch (value) {
  DownloadQuality.original => defaultAppStrings.originalImage,
  DownloadQuality.large => defaultAppStrings.largeImage,
  DownloadQuality.medium => defaultAppStrings.mediumImage,
};

String downloadFormatLabel(DownloadFormat value) => switch (value) {
  DownloadFormat.original => defaultAppStrings.originalFile,
  DownloadFormat.jpeg => 'JPG',
  DownloadFormat.png => 'PNG',
  DownloadFormat.webp => 'WebP',
};

String downloadStatusLabel(DownloadPageStatus value) => switch (value) {
  DownloadPageStatus.queued =>
    defaultAppStrings.downloadLabelsDownloadStatusLabel,
  DownloadPageStatus.waitingForNetwork =>
    defaultAppStrings.downloadLabelsDownloadStatusLabel2,
  DownloadPageStatus.downloading =>
    defaultAppStrings.downloadLabelsDownloadStatusLabel3,
  DownloadPageStatus.paused => defaultAppStrings.paused,
  DownloadPageStatus.transcoding =>
    defaultAppStrings.downloadLabelsDownloadStatusLabel4,
  DownloadPageStatus.completed => defaultAppStrings.completed,
  DownloadPageStatus.failed => defaultAppStrings.downloadFailed,
  DownloadPageStatus.canceled => defaultAppStrings.canceled,
  DownloadPageStatus.missing =>
    defaultAppStrings.downloadLabelsDownloadStatusLabel5,
};

String downloadFailureLabel(DownloadFailure failure) => switch (failure.kind) {
  DownloadFailureKind.network => defaultAppStrings.failureNetwork,
  DownloadFailureKind.timeout =>
    defaultAppStrings.downloadLabelsDownloadFailureLabel,
  DownloadFailureKind.permissionDenied =>
    defaultAppStrings.downloadLabelsDownloadFailureLabel2,
  DownloadFailureKind.notFound =>
    defaultAppStrings.downloadLabelsDownloadFailureLabel3,
  DownloadFailureKind.storage =>
    defaultAppStrings.downloadLabelsDownloadFailureLabel4,
  DownloadFailureKind.invalidFile =>
    defaultAppStrings.downloadLabelsDownloadFailureLabel5,
  DownloadFailureKind.unsupported =>
    defaultAppStrings.downloadLabelsDownloadFailureLabel6,
  DownloadFailureKind.conversion =>
    defaultAppStrings.downloadLabelsDownloadFailureLabel7,
  DownloadFailureKind.unknown => defaultAppStrings.failureOperation,
};

String downloadBytes(int value) {
  if (value < 1024) return '$value B';
  if (value < 1024 * 1024) return '${(value / 1024).toStringAsFixed(1)} KB';
  if (value < 1024 * 1024 * 1024) {
    return '${(value / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
  return '${(value / (1024 * 1024 * 1024)).toStringAsFixed(1)} GB';
}
