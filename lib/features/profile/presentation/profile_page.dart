import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:paise_trade/core/constants.dart';
import 'package:paise_trade/core/l10n/l10n_extension.dart';
import 'package:paise_trade/core/money.dart';
import 'package:paise_trade/core/theme/app_colors.dart';
import 'package:paise_trade/core/theme/app_spacing.dart';
import 'package:paise_trade/core/theme/app_typography.dart';
import 'package:paise_trade/core/widgets/app_button.dart';
import 'package:paise_trade/core/widgets/market_widgets.dart';
import 'package:paise_trade/features/market/domain/market_feed.dart';
import 'package:paise_trade/features/market/presentation/debug_sheet.dart';
import 'package:paise_trade/features/portfolio/domain/order.dart';
import 'package:paise_trade/features/portfolio/presentation/portfolio_cubit.dart';
import 'package:paise_trade/features/watchlist/presentation/watchlist_cubit.dart';

/// Compact circular avatar action button placed in AppBars to open Profile & Wallet.
class ProfileAvatarButton extends StatelessWidget {
  final VoidCallback onPressed;

  const ProfileAvatarButton({super.key, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return IconButton(
      key: const ValueKey('profile_avatar_btn'),
      tooltip: context.l10n.profileAndWallet,
      onPressed: onPressed,
      padding: const EdgeInsets.all(6),
      constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
      icon: Container(
        width: 30,
        height: 30,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: AppColors.primarySubtle,
          shape: BoxShape.circle,
          border: Border.all(color: AppColors.primary.withValues(alpha: 0.35)),
        ),
        child: const Text(
          'PT',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: AppColors.primary,
          ),
        ),
      ),
    );
  }
}

/// Account profile, virtual wallet top-up, live feed toggle, and portfolio reset.
class ProfilePage extends StatefulWidget {
  final bool showPerformanceOverlay;
  final ValueChanged<bool>? onTogglePerformanceOverlay;

  const ProfilePage({
    super.key,
    this.showPerformanceOverlay = false,
    this.onTogglePerformanceOverlay,
  });

  static Future<void> open(
    BuildContext context, {
    bool showPerformanceOverlay = false,
    ValueChanged<bool>? onTogglePerformanceOverlay,
  }) {
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ProfilePage(
          showPerformanceOverlay: showPerformanceOverlay,
          onTogglePerformanceOverlay: onTogglePerformanceOverlay,
        ),
      ),
    );
  }

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  static const _quickTopUpRupees = [10000, 50000, 100000, 500000];
  static const _maxSingleTopUpRupees = 10000000; // ₹1 Crore per deposit

  final TextEditingController _amountCtrl = TextEditingController();
  String? _inputError;
  bool _busy = false;
  late bool _feedRunning = context.read<FeedSimulationControls>().isRunning;

  @override
  void dispose() {
    _amountCtrl.dispose();
    super.dispose();
  }

  Future<void> _addFundsPaise(int amountPaise) async {
    if (_busy) return;
    final l10n = context.l10n;
    final currentBalance = context
        .read<PortfolioCubit>()
        .state
        .wallet
        .balancePaise;
    if (currentBalance + amountPaise > AppConstants.maxWalletBalancePaise) {
      setState(() => _inputError = l10n.walletCapReached);
      return;
    }

    setState(() {
      _busy = true;
      _inputError = null;
    });
    final messenger = ScaffoldMessenger.of(context);
    try {
      await context.read<PortfolioCubit>().topUpWallet(amountPaise);
      if (!mounted) return;
      _amountCtrl.clear();
      FocusManager.instance.primaryFocus?.unfocus();
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              l10n.walletToppedUp(PaiseMoney.fromPaise(amountPaise).format()),
            ),
          ),
        );
    } catch (_) {
      if (!mounted) return;
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l10n.saveFailed)));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _submitCustomAmount() {
    final l10n = context.l10n;
    final rupees = int.tryParse(_amountCtrl.text.trim()) ?? 0;
    if (rupees <= 0 || rupees > _maxSingleTopUpRupees) {
      setState(() => _inputError = l10n.invalidTopUpAmount);
      return;
    }
    unawaited(_addFundsPaise(rupees * 100));
  }

  void _toggleFeed(bool running) {
    final controls = context.read<FeedSimulationControls>();
    if (running) {
      controls.start();
    } else {
      controls.pause();
    }
    setState(() => _feedRunning = controls.isRunning);
  }

  Future<void> _confirmReset() async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final portfolioCubit = context.read<PortfolioCubit>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: Text('${l10n.resetPortfolio}?'),
        content: Text(l10n.resetPortfolioConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx, false),
            child: Text(l10n.cancel),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.loss,
              foregroundColor: AppColors.onPrimary,
            ),
            onPressed: () => Navigator.pop(dialogCtx, true),
            child: Text(l10n.reset),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await portfolioCubit.resetPortfolio();
      if (!mounted) return;
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l10n.portfolioResetSuccess)));
    } catch (_) {
      if (!mounted) return;
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l10n.saveFailed)));
    }
  }

  void _openDebugSheet() {
    unawaited(
      showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppRadius.lg),
          ),
        ),
        builder: (_) => DebugSheet(
          showPerformanceOverlay: widget.showPerformanceOverlay,
          onTogglePerformanceOverlay: widget.onTogglePerformanceOverlay,
        ),
      ).whenComplete(() {
        if (mounted) {
          setState(
            () =>
                _feedRunning = context.read<FeedSimulationControls>().isRunning,
          );
        }
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final controls = context.read<FeedSimulationControls>();
    final watchlistCount = context.select(
      (WatchlistCubit c) => c.state.watchlists.length,
    );

    return Scaffold(
      appBar: AppBar(title: Text(l10n.profileAndWallet)),
      body: BlocBuilder<PortfolioCubit, PortfolioState>(
        builder: (context, pState) {
          final realized = Order.totalRealizedPaise(pState.orders);
          return ListView(
            padding: const EdgeInsets.all(AppSpace.gutter),
            children: [
              _SectionCard(
                child: Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: AppColors.primarySubtle,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: AppColors.primary.withValues(alpha: 0.3),
                        ),
                      ),
                      child: Text(
                        'PT',
                        style: AppTypography.h2.copyWith(
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpace.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(l10n.traderAccountName, style: AppTypography.h2),
                          const SizedBox(height: 2),
                          Text(
                            l10n.traderAccountSubtitle,
                            style: AppTypography.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    LiveDot(label: _feedRunning ? l10n.live : l10n.paused),
                  ],
                ),
              ),
              const SizedBox(height: AppSpace.md),
              _SectionCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.walletBalance.toUpperCase(),
                      style: AppTypography.overline,
                    ),
                    const SizedBox(height: AppSpace.xs),
                    ScaleDownIfTight(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        PaiseMoney.fromPaise(pState.wallet.balancePaise)
                            .format(),
                        style: AppTypography.display,
                      ),
                    ),
                    const SizedBox(height: AppSpace.md),
                    Wrap(
                      spacing: AppSpace.sm,
                      runSpacing: AppSpace.xs,
                      children: [
                        for (final rupees in _quickTopUpRupees)
                          ActionChip(
                            key: ValueKey('quick_topup_$rupees'),
                            avatar: const Icon(
                              Icons.add,
                              size: 16,
                              color: AppColors.gain,
                            ),
                            label: Text(
                              PaiseMoney.fromPaise(rupees * 100).format(),
                            ),
                            onPressed: _busy
                                ? null
                                : () => unawaited(_addFundsPaise(rupees * 100)),
                          ),
                      ],
                    ),
                    const SizedBox(height: AppSpace.md),
                    TextField(
                      key: const ValueKey('custom_topup_input'),
                      controller: _amountCtrl,
                      keyboardType: TextInputType.number,
                      textInputAction: TextInputAction.done,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(8),
                      ],
                      onChanged: (_) {
                        if (_inputError != null) {
                          setState(() => _inputError = null);
                        }
                      },
                      onSubmitted: (_) => _submitCustomAmount(),
                      decoration: InputDecoration(
                        labelText: l10n.addCustomAmount,
                        hintText: l10n.topUpAmountHint,
                        prefixText: '₹ ',
                        errorText: _inputError,
                        errorMaxLines: 2,
                      ),
                    ),
                    const SizedBox(height: AppSpace.md),
                    AppButton(
                      key: const ValueKey('topup_submit_btn'),
                      label: l10n.addMoney,
                      backgroundColor: AppColors.gain,
                      textColor: AppColors.onPrimary,
                      icon: Icons.account_balance_wallet_outlined,
                      isLoading: _busy,
                      onPressed: _submitCustomAmount,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpace.md),
              _SectionCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.accountSummary.toUpperCase(),
                      style: AppTypography.overline,
                    ),
                    const SizedBox(height: AppSpace.sm),
                    _StatLine(
                      label: l10n.portfolio,
                      value: l10n.positionsCount(pState.holdings.length),
                    ),
                    const Divider(),
                    _StatLine(
                      label: l10n.orderHistory,
                      value: l10n.ordersCount(pState.orders.length),
                    ),
                    const Divider(),
                    _StatLine(
                      label: l10n.activeWatchlists,
                      value: '$watchlistCount',
                    ),
                    const Divider(),
                    _StatLine(
                      label: l10n.realizedPnl,
                      value: signedRupees(realized),
                      valueColor: AppColors.forSign(realized),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpace.md),
              _SectionCard(
                padding: const EdgeInsets.symmetric(vertical: AppSpace.xs),
                child: Column(
                  children: [
                    SwitchListTile(
                      key: const ValueKey('profile_feed_switch'),
                      title: Text(l10n.liveFeedStream, style: AppTypography.h3),
                      subtitle: Text(
                        _feedRunning
                            ? '${l10n.feedRunning} · ${l10n.ticksSliderLabel(controls.ticksPerSecPerStock)}'
                            : l10n.feedPaused,
                        style: AppTypography.bodySmall,
                      ),
                      value: _feedRunning,
                      activeTrackColor: AppColors.gain,
                      onChanged: _toggleFeed,
                    ),
                    const Divider(),
                    ListTile(
                      leading: const Icon(Icons.tune, color: AppColors.primary),
                      title: Text(
                        l10n.debugFeedSettings,
                        style: AppTypography.h3,
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: _openDebugSheet,
                    ),
                    const Divider(),
                    ListTile(
                      key: const ValueKey('reset_portfolio_tile'),
                      leading: const Icon(
                        Icons.restart_alt,
                        color: AppColors.loss,
                      ),
                      title: Text(
                        l10n.resetPortfolio,
                        style: AppTypography.h3.copyWith(color: AppColors.loss),
                      ),
                      subtitle: Text(
                        l10n.resetPortfolioSubtitle,
                        style: AppTypography.bodySmall,
                      ),
                      onTap: _confirmReset,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpace.xl),
            ],
          );
        },
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;

  const _SectionCard({
    required this.child,
    this.padding = const EdgeInsets.all(AppSpace.lg),
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.cardSurface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        side: const BorderSide(color: AppColors.borderStrong),
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(padding: padding, child: child),
    );
  }
}

class _StatLine extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;

  const _StatLine({required this.label, required this.value, this.valueColor});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpace.sm),
      child: Row(
        children: [
          Expanded(child: Text(label, style: AppTypography.bodyMedium)),
          const SizedBox(width: AppSpace.md),
          Text(
            value,
            style: AppTypography.numSmall.copyWith(
              color: valueColor ?? AppColors.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
