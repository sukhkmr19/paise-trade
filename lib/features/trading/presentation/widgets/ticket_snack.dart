import 'package:material_ui/material_ui.dart';
import 'package:trading_app/core/l10n/l10n_extension.dart';
import 'package:trading_app/core/theme/app_colors.dart';
import 'package:trading_app/features/trading/presentation/order_error_text.dart';
import 'package:trading_app/features/trading/presentation/ticket_cubit.dart';

/// Shows the snackbar for a ticket outcome that is not a navigation.
void showTicketSnack(
  ScaffoldMessengerState messenger,
  AppLocalizations l10n,
  TicketOutcome outcome,
) {
  final (text, isError) = switch (outcome) {
    SubmitBlocked(:final issue) => (
      issueText(l10n, issue),
      issue is! WaitingForPrices,
    ),
    OrderPlaced(:final order) => (l10n.orderPlacedSnack(order.symbol), false),
    OrderFailed(:final error) => (
      '${l10n.orderFailed}: ${errorText(l10n, error)}',
      true,
    ),
  };
  messenger.showSnackBar(
    SnackBar(
      content: Text(text),
      backgroundColor: isError ? AppColors.loss : null,
    ),
  );
}
