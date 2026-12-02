import 'package:material_ui/material_ui.dart';
import 'package:paise_trade/core/constants.dart';
import 'package:paise_trade/core/l10n/l10n_extension.dart';
import 'package:paise_trade/core/theme/app_colors.dart';
import 'package:paise_trade/core/theme/app_spacing.dart';
import 'package:paise_trade/core/theme/app_typography.dart';
import 'package:paise_trade/core/widgets/app_button.dart';
import 'package:paise_trade/features/market/domain/market_feed.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Modal bottom sheet for controlling debug settings, tick rate,
/// performance overlay and feed reset.
class DebugSheet extends StatefulWidget {
  final bool showPerformanceOverlay;
  final ValueChanged<bool>? onTogglePerformanceOverlay;

  const DebugSheet({
    super.key,
    this.showPerformanceOverlay = false,
    this.onTogglePerformanceOverlay,
  });

  @override
  State<DebugSheet> createState() => _DebugSheetState();
}

class _DebugSheetState extends State<DebugSheet> {
  late double _ticksPerSec;
  // Local copy: the sheet was opened with a snapshot of the flag, so the
  // switch must track its own value to visibly toggle.
  late bool _overlay = widget.showPerformanceOverlay;

  @override
  void initState() {
    super.initState();
    _ticksPerSec = context
        .read<FeedSimulationControls>()
        .ticksPerSecPerStock
        .toDouble();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final symbolCount = AppConstants.symbols.length;
    final totalTicksPerSec = (_ticksPerSec * symbolCount).round();
    final isStressMode = _ticksPerSec >= 15;

    // Scrollable so it never overflows on small / landscape / large-text.
    return SingleChildScrollView(
      padding: EdgeInsets.only(
        // Clear both the keyboard and the system gesture bar.
        bottom:
            MediaQuery.viewInsetsOf(context).bottom +
            MediaQuery.viewPaddingOf(context).bottom +
            16,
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
              const Icon(Icons.tune, color: AppColors.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(l10n.debugFeedSettings, style: AppTypography.h2),
              ),
              IconButton(
                tooltip: l10n.done,
                icon: const Icon(Icons.close),
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
          const Divider(color: AppColors.border),
          const SizedBox(height: 8),

          // Tick Rate Controller
          Text(l10n.tickRateController, style: AppTypography.h3),
          const SizedBox(height: 4),
          Text(
            '${l10n.ticksSummary(_ticksPerSec.round(), totalTicksPerSec)}${isStressMode ? ' · ${l10n.stressMode}' : ''}',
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
            label: l10n.ticksSliderLabel(_ticksPerSec.round()),
            activeColor: isStressMode ? AppColors.loss : AppColors.primary,
            onChanged: (val) => setState(() => _ticksPerSec = val),
            // Restart the feed timer once, when the drag ends.
            onChangeEnd: (val) {
              setState(() {
                context.read<FeedSimulationControls>().ticksPerSecPerStock = val
                    .round();
              });
            },
          ),
          const SizedBox(height: 8),

          // Performance Overlay Toggle
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(l10n.performanceOverlay, style: AppTypography.h3),
            subtitle: Text(
              l10n.displayPerfGraphs,
              style: AppTypography.bodySmall,
            ),
            value: _overlay,
            activeTrackColor: AppColors.primary,
            onChanged: (val) {
              setState(() => _overlay = val);
              widget.onTogglePerformanceOverlay?.call(val);
            },
          ),
          const SizedBox(height: 12),
          Builder(
            builder: (context) {
              final controls = context.read<FeedSimulationControls>();
              final running = controls.isRunning;
              return OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 48),
                  side: const BorderSide(color: AppColors.borderStrong),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.md),
                  ),
                ),
                onPressed: () {
                  setState(() {
                    running ? controls.pause() : controls.start();
                  });
                },
                icon: Icon(
                  running
                      ? Icons.pause_circle_outline
                      : Icons.play_circle_outline,
                  color: AppColors.textPrimary,
                ),
                label: Text(
                  running ? l10n.pauseFeed : l10n.resumeFeed,
                  style: AppTypography.h3,
                ),
              );
            },
          ),
          const SizedBox(height: 10),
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
