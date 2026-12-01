import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trading_app/core/l10n/l10n_extension.dart';
import 'package:trading_app/core/money.dart';
import 'package:trading_app/core/theme/app_colors.dart';
import 'package:trading_app/core/theme/app_spacing.dart';
import 'package:trading_app/core/theme/app_typography.dart';
import 'package:trading_app/core/widgets/market_widgets.dart';
import 'package:trading_app/features/trading/presentation/order_error_text.dart';
import 'package:trading_app/features/trading/presentation/ticket_cubit.dart';
import 'package:trading_app/features/trading/presentation/widgets/error_banner.dart';

/// Live summary: error banner, price/balance rows and order value. The only
/// subtree that depends on price ticks, side, or typed quantity.
class TicketSummary extends StatelessWidget {
  const TicketSummary({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return RepaintBoundary(
      child: BlocBuilder<TicketCubit, TicketState>(
        builder: (context, s) {
          final issue = s.issue;
          final error = issue == null ? null : issueText(l10n, issue);
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (error != null) ...[
                TicketErrorBanner(text: error),
                const SizedBox(height: AppSpace.md),
              ],
              TicketInfoRow(
                label: l10n.marketPrice,
                value: s.quote.isAvailable
                    ? PaiseMoney.fromPaise(s.ltpPaise).format()
                    : '--',
              ),
              TicketInfoRow(
                label: s.isBuy ? l10n.availableBalance : l10n.heldQuantity,
                value: s.isBuy
                    ? PaiseMoney.fromPaise(s.cashPaise).format()
                    : '${s.heldQuantity}',
              ),
              TicketInfoRow(
                label: l10n.cashAfterOrder,
                value: error != null
                    ? '—'
                    : PaiseMoney.fromPaise(s.cashAfterPaise).format(),
                muted: error != null,
              ),
              const Divider(height: AppSpace.xl),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      l10n.estimatedOrderValue,
                      style: AppTypography.bodyMedium.copyWith(
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpace.md),
                  compactFlexibleRight(
                    context: context,
                    child: Text(
                      PaiseMoney.fromPaise(s.orderValuePaise).format(),
                      style: AppTypography.display.copyWith(fontSize: 24),
                    ),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

class TicketInfoRow extends StatelessWidget {
  final String label;
  final String value;
  final bool muted;
  const TicketInfoRow({
    super.key,
    required this.label,
    required this.value,
    this.muted = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpace.xs + 1),
      child: Row(
        children: [
          Expanded(child: Text(label, style: AppTypography.bodySmall)),
          const SizedBox(width: AppSpace.md),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: AppTypography.numSmall.copyWith(
                color: muted ? AppColors.textMuted : AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
