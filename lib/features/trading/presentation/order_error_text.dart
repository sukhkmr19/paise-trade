import 'package:trading_app/core/money.dart';
import 'package:trading_app/features/portfolio/domain/portfolio_repository.dart';
import 'package:trading_app/features/trading/domain/order_validator.dart';
import 'package:trading_app/l10n/app_localizations.dart';

/// Maps domain rejections to user-facing text: rupees, never raw paise.
String rejectionText(AppLocalizations l10n, OrderRejection r) => switch (r) {
  InvalidQuantity() => l10n.invalidQuantity,
  InsufficientBalance(:final availablePaise, :final requiredPaise) =>
    '${l10n.insufficientBalance}: need '
        '${PaiseMoney.fromPaise(requiredPaise).format()}, available '
        '${PaiseMoney.fromPaise(availablePaise).format()}',
  InsufficientHolding(:final heldQuantity) =>
    '${l10n.insufficientHolding} ($heldQuantity held)',
};

/// Maps repository exceptions to user-facing text.
String errorText(AppLocalizations l10n, Object e) => switch (e) {
  InsufficientBalanceException(:final availablePaise, :final requiredPaise) =>
    rejectionText(
      l10n,
      InsufficientBalance(
        availablePaise: availablePaise,
        requiredPaise: requiredPaise,
      ),
    ),
  InsufficientSharesException(:final availableShares) => rejectionText(
    l10n,
    InsufficientHolding(heldQuantity: availableShares),
  ),
  _ => l10n.orderFailed,
};
