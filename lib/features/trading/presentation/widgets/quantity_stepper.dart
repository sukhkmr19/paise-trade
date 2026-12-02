import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:paise_trade/core/l10n/l10n_extension.dart';
import 'package:paise_trade/core/theme/app_colors.dart';
import 'package:paise_trade/core/theme/app_spacing.dart';
import 'package:paise_trade/core/theme/app_typography.dart';
import 'package:paise_trade/features/trading/presentation/ticket_cubit.dart';

/// "025" -> "25". A lone "0" stays, so the zero-quantity error can show.
final stripLeadingZeros = TextInputFormatter.withFunction((oldValue, newValue) {
  final text = newValue.text.replaceFirst(RegExp(r'^0+(?=\d)'), '');
  if (text == newValue.text) return newValue;
  return TextEditingValue(
    text: text,
    selection: TextSelection.collapsed(offset: text.length),
  );
});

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
        stripLeadingZeros,
        LengthLimitingTextInputFormatter(7),
      ],
      style: AppTypography.num.copyWith(
        fontSize: 20,
        fontWeight: FontWeight.w600,
      ),
      decoration: const InputDecoration(
        hintText: '0',
        isDense: true,
        filled: false,
        border: InputBorder.none,
        enabledBorder: InputBorder.none,
        focusedBorder: InputBorder.none,
        contentPadding: EdgeInsets.symmetric(
          horizontal: AppSpace.md,
          vertical: AppSpace.md,
        ),
      ),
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
            Expanded(child: _QtyBorderBox(child: field)),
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
          runSpacing: AppSpace.xs,
          children: [
            for (final q in _quickQuantities)
              _QuickQtyPill(label: '$q', onPressed: () => cubit.setQuantity(q)),
            BlocSelector<TicketCubit, TicketState, int>(
              selector: (s) => s.maxQuantity,
              builder: (context, maxQty) => _QuickQtyPill(
                label: l10n.maxQty(maxQty),
                onPressed: maxQty > 0 ? cubit.setMax : null,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Permanent container so error state toggles only recolour its border
/// without reparenting [child] or dismissing the soft keyboard.
class _QtyBorderBox extends StatelessWidget {
  final Widget child;
  const _QtyBorderBox({required this.child});

  @override
  Widget build(BuildContext context) {
    return BlocSelector<TicketCubit, TicketState, bool>(
      selector: (s) => s.hasQtyInputError,
      builder: (context, hasError) => DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.surfaceRaised,
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(
            color: hasError ? AppColors.loss : AppColors.borderStrong,
            width: hasError ? 1.5 : 1,
          ),
        ),
        child: child,
      ),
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

/// Lightweight pill button avoiding Material 3 [ActionChip]'s multi-pass
/// [_RenderChip] layout overhead on sheet open.
class _QuickQtyPill extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;

  const _QuickQtyPill({required this.label, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    return Semantics(
      button: true,
      enabled: enabled,
      child: Material(
        color: AppColors.background,
        shape: StadiumBorder(
          side: BorderSide(
            color: enabled ? AppColors.borderStrong : AppColors.border,
          ),
        ),
        child: InkWell(
          onTap: onPressed,
          customBorder: const StadiumBorder(),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 44, minHeight: 38),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpace.md,
                vertical: AppSpace.sm,
              ),
              child: Center(
                widthFactor: 1,
                child: Text(
                  label,
                  style: AppTypography.bodySmall.copyWith(
                    color: enabled
                        ? AppColors.textPrimary
                        : AppColors.textMuted,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
