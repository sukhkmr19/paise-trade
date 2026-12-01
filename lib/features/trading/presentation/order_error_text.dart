import 'package:trading_app/core/money.dart';
import 'package:trading_app/features/portfolio/domain/portfolio_repository.dart';
import 'package:trading_app/features/trading/domain/order_validator.dart';
import 'package:trading_app/features/trading/presentation/ticket_cubit.dart';
import 'package:trading_app/l10n/app_localizations.dart';

/// Maps domain rejections to user-facing text: rupees, never raw paise.
String rejectionText(AppLocalizations l10n, OrderRejection r) => switch (r) {
  InvalidQuantity() => l10n.invalidQuantity,
  InsufficientBalance(:final availablePaise, :final requiredPaise) =>
    l10n.insufficientBalanceDetail(
      l10n.insufficientBalance,
      PaiseMoney.fromPaise(requiredPaise).format(),
      PaiseMoney.fromPaise(availablePaise).format(),
    ),
  InsufficientHolding(:final heldQuantity) => l10n.insufficientHoldingDetail(
    l10n.insufficientHolding,
    heldQuantity,
  ),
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

/// Maps the ticket's current blocking issue to user-facing text.
String issueText(AppLocalizations l10n, TicketIssue issue) => switch (issue) {
  WaitingForPrices() => l10n.waitingForPrices,
  PriceUnavailable() => l10n.priceUnavailable,
  EmptyQuantity() => l10n.invalidQuantity,
  Rejected(:final rejection) => rejectionText(l10n, rejection),
};
