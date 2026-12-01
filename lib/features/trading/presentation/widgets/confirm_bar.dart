import 'dart:math' as math;

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trading_app/core/l10n/l10n_extension.dart';
import 'package:trading_app/core/theme/app_colors.dart';
import 'package:trading_app/core/theme/app_spacing.dart';
import 'package:trading_app/core/theme/app_typography.dart';
import 'package:trading_app/core/widgets/app_button.dart';
import 'package:trading_app/features/trading/presentation/ticket_cubit.dart';

/// Pinned action area; lifts cleanly above the soft keyboard.
class ConfirmBar extends StatelessWidget {
  final VoidCallback onSubmit;
  const ConfirmBar({super.key, required this.onSubmit});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Container(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.xl,
        AppSpace.md,
        AppSpace.xl,
        AppSpace.md,
      ),
      decoration: const BoxDecoration(
        color: AppColors.background,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: Column(
        children: [
          BlocSelector<TicketCubit, TicketState, (bool, bool, bool)>(
            selector: (s) => (s.isBuy, s.isSubmitting, s.canSubmit),
            builder: (context, v) {
              final (isBuy, isSubmitting, canSubmit) = v;
              return AppButton(
                label: isBuy ? l10n.confirmBuyOrder : l10n.confirmSellOrder,
                backgroundColor: isBuy ? AppColors.gain : AppColors.loss,
                textColor: AppColors.onPrimary,
                isLoading: isSubmitting,
                onPressed: canSubmit ? onSubmit : null,
              );
            },
          ),
          const SizedBox(height: AppSpace.sm),
          Text(l10n.marketOrderNote, style: AppTypography.caption),
          const _BottomInsetSpacer(),
        ],
      ),
    );
  }
}

/// Isolates keyboard/navigation-bar bottom inset changes so sliding the IME
/// doesn't rebuild [ConfirmBar]'s CTA button on every animation frame.
class _BottomInsetSpacer extends StatelessWidget {
  const _BottomInsetSpacer();

  @override
  Widget build(BuildContext context) {
    final viewPaddingBottom = MediaQuery.viewPaddingOf(context).bottom;
    final viewInsetsBottom = MediaQuery.viewInsetsOf(context).bottom;
    return SizedBox(height: math.max(viewPaddingBottom, viewInsetsBottom));
  }
}
