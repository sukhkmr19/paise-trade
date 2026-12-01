import 'package:trading_app/core/storage/persistence_exception.dart';
import 'package:trading_app/l10n/app_localizations.dart';

/// Maps any failure to text that is safe to show a user: never a raw
/// exception string or stack detail.
String userMessage(AppLocalizations l10n, Object? error) {
  if (error is PersistenceException) return l10n.saveFailed;
  return l10n.genericError;
}
