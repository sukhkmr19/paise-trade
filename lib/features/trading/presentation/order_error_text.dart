import 'package:paise_trade/core/money.dart';
import 'package:paise_trade/features/trading/domain/order_validator.dart';
import 'package:paise_trade/features/trading/presentation/ticket_cubit.dart';
import 'package:paise_trade/l10n/app_localizations.dart';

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
  OrderRejectedException(:final rejection) => rejectionText(l10n, rejection),
  _ => l10n.orderFailed,
};

/// Maps the ticket's current blocking issue to user-facing text.
String issueText(AppLocalizations l10n, TicketIssue issue) => switch (issue) {
  PriceUnavailable() => l10n.priceUnavailable,
  EmptyQuantity() => l10n.invalidQuantity,
  Rejected(:final rejection) => rejectionText(l10n, rejection),
};
