import 'package:flutter/widgets.dart';

import 'generated/app_localizations.dart';
import 'generated/app_localizations_zh.dart';

export 'generated/app_localizations.dart';

/// The release ships Simplified Chinese UI. Content language is independent.
/// Context-free presentation formatters use this immutable fallback; adding a
/// second UI language requires passing its localizations into those formatters.
final AppLocalizations defaultAppStrings = AppLocalizationsZh();

extension AppStringsContext on BuildContext {
  AppLocalizations get l10n =>
      Localizations.of<AppLocalizations>(this, AppLocalizations) ??
      defaultAppStrings;
}
