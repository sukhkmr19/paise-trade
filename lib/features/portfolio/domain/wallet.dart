import 'package:equatable/equatable.dart';
import 'package:trading_app/core/constants.dart';

/// Represents the virtual cash wallet balance of the user account.
///
/// Holds the available unencumbered cash balance in integer paise [balancePaise].
/// Default starting balance is ₹10,00,000.00 (100,000,000 paise).
class Wallet extends Equatable {
  /// Available cash balance in integer paise.
  final int balancePaise;

  /// Creates a [Wallet] with the specified [balancePaise].
  ///
  /// Defaults to [AppConstants.startingWalletBalancePaise] (100,000,000 paise / ₹10,00,000.00).
  const Wallet({
    this.balancePaise = AppConstants.startingWalletBalancePaise,
  });

  /// Creates a copy of this [Wallet] with an updated [balancePaise].
  Wallet copyWith({int? balancePaise}) {
    return Wallet(
      balancePaise: balancePaise ?? this.balancePaise,
    );
  }

  @override
  List<Object?> get props => [balancePaise];
}
