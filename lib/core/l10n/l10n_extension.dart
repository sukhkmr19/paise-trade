export 'package:paise_trade/l10n/app_localizations.dart';

import 'package:flutter/widgets.dart';
import 'package:paise_trade/l10n/app_localizations.dart';

/// Extension on [BuildContext] for concise l10n access: `context.l10n.buy`
extension AppLocalizationsX on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this)!;
}
