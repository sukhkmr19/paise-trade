import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trading_app/core/l10n/l10n_extension.dart';
import 'package:trading_app/core/theme/app_colors.dart';
import 'package:trading_app/core/theme/app_spacing.dart';
import 'package:trading_app/core/theme/app_typography.dart';
import 'package:trading_app/features/trading/presentation/ticket_cubit.dart';

/// Quantity label, -/+ stepper around the text field, and quick-pick chips.
/// The TextField instance is built once here and never rebuilt by ticks.
class QuantityStepper extends StatelessWidget {
  final TextEditingController controller;
  const QuantityStepper({super.key, required this.controller});

  static const _quickQuantities = [1, 5, 10, 25];

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final cubit = context.read<TicketCubit>();
    final field = TextField(
      controller: controller,
      textAlign: TextAlign.center,
      keyboardType: TextInputType.number,
      inputFormatters: [
        FilteringTextInputFormatter.digitsOnly,
        LengthLimitingTextInputFormatter(7),
      ],
      style: AppTypography.num.copyWith(fontSize: 20),
      decoration: const InputDecoration(hintText: '0', isDense: true),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l10n.quantity.toUpperCase(), style: AppTypography.overline),
        const SizedBox(height: AppSpace.sm),
        Row(
          children: [
            BlocSelector<TicketCubit, TicketState, bool>(
              selector: (s) => s.quantity > 1,
              builder: (context, canDecrease) => StepButton(
                icon: Icons.remove,
                tooltip: l10n.decreaseQty,
                onPressed: canDecrease ? cubit.decrement : null,
              ),
            ),
            const SizedBox(width: AppSpace.sm),
            Expanded(
              child: BlocSelector<TicketCubit, TicketState, bool>(
                selector: (s) => s.hasQtyInputError,
                builder: (context, hasError) =>
                    hasError ? _ErrorBorder(child: field) : field,
              ),
            ),
            const SizedBox(width: AppSpace.sm),
            StepButton(
              icon: Icons.add,
              tooltip: l10n.increaseQty,
              onPressed: cubit.increment,
            ),
          ],
        ),
        const SizedBox(height: AppSpace.md),
        Wrap(
          spacing: AppSpace.sm,
          children: [
            for (final q in _quickQuantities)
              ActionChip(
                label: Text('$q'),
                onPressed: () => cubit.setQuantity(q),
              ),
            BlocSelector<TicketCubit, TicketState, int>(
              selector: (s) => s.maxQuantity,
              builder: (context, maxQty) => ActionChip(
                label: Text(l10n.maxQty(maxQty)),
                onPressed: maxQty > 0 ? cubit.setMax : null,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _ErrorBorder extends StatelessWidget {
  final Widget child;
  const _ErrorBorder({required this.child});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Theme(
      data: theme.copyWith(
        inputDecorationTheme: theme.inputDecorationTheme.copyWith(
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppRadius.md),
            borderSide: const BorderSide(color: AppColors.loss),
          ),
        ),
      ),
      child: child,
    );
  }
}

class StepButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  const StepButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return IconButton.outlined(
      tooltip: tooltip,
      onPressed: onPressed,
      icon: Icon(icon, size: 20),
      style: IconButton.styleFrom(
        fixedSize: const Size(48, 48),
        side: const BorderSide(color: AppColors.borderStrong),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
      ),
    );
  }
}
