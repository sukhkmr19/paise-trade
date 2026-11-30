import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trading_app/core/l10n/l10n_extension.dart';
import 'package:trading_app/core/theme/app_colors.dart';
import 'package:trading_app/core/theme/app_spacing.dart';
import 'package:trading_app/core/theme/app_typography.dart';
import 'package:trading_app/core/widgets/market_widgets.dart';
import 'package:trading_app/features/market/domain/market_feed.dart';

/// "LIVE" when connected, a spinner + "RECONNECTING" otherwise.
class ConnectionIndicator extends StatelessWidget {
  const ConnectionIndicator({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return ValueListenableBuilder<FeedConnection>(
      valueListenable: context.read<MarketFeed>().connection,
      builder: (context, state, _) => AnimatedSwitcher(
        duration: AppMotion.fast,
        child: state == FeedConnection.live
            ? LiveDot(key: const ValueKey('live'), label: l10n.live)
            : Row(
                key: const ValueKey('reconnecting'),
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SizedBox(
                    width: 10,
                    height: 10,
                    child: CircularProgressIndicator(
                      strokeWidth: 1.5,
                      color: AppColors.warning,
                    ),
                  ),
                  const SizedBox(width: AppSpace.xs + 2),
                  Text(
                    l10n.reconnecting.toUpperCase(),
                    style: AppTypography.overline.copyWith(
                      color: AppColors.warning,
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

/// Full-width notice shown while the feed is reconnecting.
class ReconnectingBanner extends StatelessWidget {
  const ReconnectingBanner({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<FeedConnection>(
      valueListenable: context.read<MarketFeed>().connection,
      builder: (context, state, _) => AnimatedSize(
        duration: AppMotion.base,
        child: state == FeedConnection.live
            ? const SizedBox(width: double.infinity)
            : Semantics(
                liveRegion: true,
                child: Container(
                  width: double.infinity,
                  margin: const EdgeInsets.fromLTRB(
                    AppSpace.gutter,
                    0,
                    AppSpace.gutter,
                    AppSpace.sm,
                  ),
                  padding: const EdgeInsets.all(AppSpace.md),
                  decoration: BoxDecoration(
                    color: AppColors.warning.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    border: Border.all(
                      color: AppColors.warning.withValues(alpha: 0.5),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.wifi_off,
                        size: 18,
                        color: AppColors.warning,
                      ),
                      const SizedBox(width: AppSpace.sm),
                      Expanded(
                        child: Text(
                          context.l10n.reconnectingBanner,
                          style: AppTypography.bodySmall.copyWith(
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
      ),
    );
  }
}
