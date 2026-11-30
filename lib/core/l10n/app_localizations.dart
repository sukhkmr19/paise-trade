export 'package:trading_app/l10n/app_localizations.dart';

import 'package:flutter/widgets.dart';
import 'package:trading_app/l10n/app_localizations.dart';

/// Extension on [BuildContext] for concise l10n access: `context.l10n.buy`
extension AppLocalizationsX on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this)!;
}
