import 'package:material_ui/material_ui.dart';
import 'package:trading_app/core/constants.dart';
import 'package:trading_app/core/l10n/l10n_extension.dart';
import 'package:trading_app/core/theme/app_colors.dart';
import 'package:trading_app/core/theme/app_typography.dart';
import 'package:trading_app/core/widgets/app_button.dart';
import 'package:trading_app/features/market/domain/market_feed.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Modal bottom sheet for controlling debug settings, tick rate,
/// performance overlay, locale selection, and feed state.
class DebugSheet extends StatefulWidget {
  final bool showPerformanceOverlay;
  final ValueChanged<bool>? onTogglePerformanceOverlay;
  final Locale? currentLocale;
  final ValueChanged<Locale>? onLocaleChanged;

  const DebugSheet({
    super.key,
    this.showPerformanceOverlay = false,
    this.onTogglePerformanceOverlay,
    this.currentLocale,
    this.onLocaleChanged,
  });

  @override
  State<DebugSheet> createState() => _DebugSheetState();
}

class _DebugSheetState extends State<DebugSheet> {
  late double _ticksPerSec;

  @override
  void initState() {
    super.initState();
    _ticksPerSec = context.read<FeedSimulationControls>().ticksPerSecPerStock.toDouble();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final symbolCount = AppConstants.availableSymbols.length;
    final totalTicksPerSec = (_ticksPerSec * symbolCount).round();
    final isStressMode = _ticksPerSec >= 15;
    final activeLocale = widget.currentLocale ?? const Locale('en', 'IN');

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom + 16,
        top: 16,
        left: 16,
        right: 16,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  const Icon(Icons.tune, color: AppColors.primary),
                  const SizedBox(width: 8),
                  Text(
                    l10n.debugFeedSettings,
                    style: AppTypography.h2,
                  ),
                ],
              ),
              IconButton(
                icon: const Icon(Icons.close),
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
          const Divider(color: AppColors.border),
          const SizedBox(height: 8),

          // Locale Selector
          Text(
            l10n.selectLanguage,
            style: AppTypography.h3,
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: ChoiceChip(
                  label: Text(l10n.englishIndia),
                  selected: activeLocale.countryCode == 'IN',
                  onSelected: (selected) {
                    if (selected) {
                      widget.onLocaleChanged?.call(const Locale('en', 'IN'));
                    }
                  },
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: ChoiceChip(
                  label: Text(l10n.englishUS),
                  selected: activeLocale.countryCode == 'US',
                  onSelected: (selected) {
                    if (selected) {
                      widget.onLocaleChanged?.call(const Locale('en', 'US'));
                    }
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Tick Rate Controller
          Text(
            l10n.tickRateController,
            style: AppTypography.h3,
          ),
          const SizedBox(height: 4),
          Text(
            '${_ticksPerSec.round()} ticks/sec/stock = $totalTicksPerSec ticks/sec overall${isStressMode ? ' - ${l10n.stressMode}' : ''}',
            style: AppTypography.bodyMedium.copyWith(
              fontWeight: FontWeight.w600,
              color: isStressMode ? AppColors.loss : AppColors.gain,
            ),
          ),
          Slider(
            value: _ticksPerSec,
            min: 1,
            max: 20,
            divisions: 19,
            label: '${_ticksPerSec.round()} ticks/sec/stock',
            activeColor: isStressMode ? AppColors.loss : AppColors.primary,
            onChanged: (val) {
              setState(() {
                _ticksPerSec = val;
                context.read<FeedSimulationControls>().ticksPerSecPerStock = val.round();
              });
            },
          ),
          const SizedBox(height: 8),

          // Performance Overlay Toggle
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(
              l10n.performanceOverlay,
              style: AppTypography.h3,
            ),
            subtitle: Text(
              l10n.displayPerfGraphs,
              style: AppTypography.bodySmall,
            ),
            value: widget.showPerformanceOverlay,
            activeTrackColor: AppColors.primary,
            onChanged: (val) {
              widget.onTogglePerformanceOverlay?.call(val);
            },
          ),
          const SizedBox(height: 12),

          // Reusable Reset Feed AppButton
          AppButton(
            label: l10n.resetFeed,
            backgroundColor: AppColors.loss,
            icon: Icons.refresh,
            onPressed: () {
              context.read<FeedSimulationControls>().reset();
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(l10n.feedResetSuccess),
                  duration: const Duration(seconds: 2),
                ),
              );
              Navigator.pop(context);
            },
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}
