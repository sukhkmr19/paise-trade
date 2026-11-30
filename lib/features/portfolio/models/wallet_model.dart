import 'package:equatable/equatable.dart';
import 'package:trading_app/core/constants.dart';

/// Represents the virtual cash wallet balance of the user account.
///
/// Holds the available unencumbered cash balance in integer paise [balancePaise].
/// Default starting balance is ₹10,00,000.00 (100,000,000 paise).
class WalletModel extends Equatable {
  /// Available cash balance in integer paise.
  final int balancePaise;

  /// Creates a [WalletModel] with the specified [balancePaise].
  ///
  /// Defaults to [AppConstants.startingWalletBalancePaise] (100,000,000 paise / ₹10,00,000.00).
  const WalletModel({
    this.balancePaise = AppConstants.startingWalletBalancePaise,
  });

  /// Creates a copy of this [WalletModel] with an updated [balancePaise].
  WalletModel copyWith({int? balancePaise}) {
    return WalletModel(
      balancePaise: balancePaise ?? this.balancePaise,
    );
  }

  /// Serializes this [WalletModel] into a JSON map.
  Map<String, dynamic> toJson() {
    return {
      'balancePaise': balancePaise,
    };
  }

  /// Deserializes a [WalletModel] from a JSON map.
  factory WalletModel.fromJson(Map<String, dynamic> json) {
    return WalletModel(
      balancePaise: json['balancePaise'] as int? ??
          AppConstants.startingWalletBalancePaise,
    );
  }

  @override
  List<Object?> get props => [balancePaise];
}
