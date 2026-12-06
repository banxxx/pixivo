import 'package:pixivo/l10n/app_strings.dart';

import '../domain/ugoira.dart';

String ugoiraFailureLabel(UgoiraFailure failure) => switch (failure.kind) {
  UgoiraFailureKind.invalidMetadata =>
    defaultAppStrings.ugoiraLabelsUgoiraFailureLabel,
  UgoiraFailureKind.invalidArchive =>
    defaultAppStrings.ugoiraLabelsUgoiraFailureLabel2,
  UgoiraFailureKind.invalidFrame =>
    defaultAppStrings.ugoiraLabelsUgoiraFailureLabel3,
  UgoiraFailureKind.budget => defaultAppStrings.ugoiraLabelsUgoiraFailureLabel4,
  UgoiraFailureKind.network =>
    defaultAppStrings.ugoiraLabelsUgoiraFailureLabel5,
  UgoiraFailureKind.storage =>
    defaultAppStrings.ugoiraLabelsUgoiraFailureLabel6,
  UgoiraFailureKind.unsupported =>
    defaultAppStrings.ugoiraLabelsUgoiraFailureLabel7,
  UgoiraFailureKind.authenticationRequired =>
    defaultAppStrings.ugoiraLabelsUgoiraFailureLabel8,
  UgoiraFailureKind.permissionDenied =>
    defaultAppStrings.ugoiraLabelsUgoiraFailureLabel9,
};

String ugoiraPhaseLabel(UgoiraPhase phase) => switch (phase) {
  UgoiraPhase.metadata => defaultAppStrings.ugoiraLabelsUgoiraPhaseLabel,
  UgoiraPhase.downloading => defaultAppStrings.ugoiraLabelsUgoiraPhaseLabel2,
  UgoiraPhase.unpacking => defaultAppStrings.ugoiraLabelsUgoiraPhaseLabel3,
  UgoiraPhase.ready => defaultAppStrings.ugoiraLabelsUgoiraPhaseLabel4,
  UgoiraPhase.exporting => defaultAppStrings.ugoiraLabelsUgoiraPhaseLabel5,
  UgoiraPhase.saving => defaultAppStrings.downloadsPageTitle3,
};
