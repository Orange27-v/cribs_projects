import 'package:cribs_agents/core/constants/app_colors.dart';
import 'package:cribs_agents/core/constants/app_dimens.dart';
import 'package:cribs_agents/core/constants/app_text_styles.dart';
import 'package:cribs_agents/screens/transactions/transactions_screen.dart';
import 'package:cribs_agents/services/wallet_service.dart';
import 'package:feather_icons/feather_icons.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// Nelo-inspired agent balance card: headline balance + visibility toggle first,
/// subtle geometric vector backdrop, clear available subtitle, goal bar, and compact footer.
class EarningsCard extends StatefulWidget {
  final WalletService? walletService;

  const EarningsCard({
    super.key,
    this.walletService,
  });

  @override
  State<EarningsCard> createState() => _EarningsCardState();
}

class _EarningsCardState extends State<EarningsCard> {
  late final WalletService _walletService;

  bool _isBalanceVisible = true;
  bool _isLoading = true;

  double _availableBalance = 0.0;
  double _pendingBalance = 0.0;
  double _totalEarned = 0.0;
  final double _monthlyGoal = 100000.0;

  @override
  void initState() {
    super.initState();
    _walletService = widget.walletService ?? WalletService();
    _loadWalletData();
  }

  Future<void> _loadWalletData() async {
    setState(() {
      _isLoading = true;
    });

    final result = await _walletService.getWallet();

    if (!mounted) return;
    setState(() {
      _isLoading = false;
      if (result['success'] == true) {
        final wallet = result['wallet'];
        final rawAvail =
            wallet?['available_balance'] ?? wallet?['balance'] ?? 0;
        final rawPending = wallet?['pending_balance'] ?? 0;
        final rawEarned = wallet?['total_earned'] ?? 0;
        _availableBalance = double.tryParse(rawAvail.toString()) ?? 0.0;
        _pendingBalance = double.tryParse(rawPending.toString()) ?? 0.0;
        _totalEarned = double.tryParse(rawEarned.toString()) ?? 0.0;
      }
    });
  }

  String _formatCurrency(double amount) {
    return NumberFormat.currency(
      locale: 'en_NG',
      symbol: '₦',
      decimalDigits: 2,
    ).format(amount);
  }

  String _formatCurrencyCompact(double amount) {
    if (amount >= 1000000) {
      return '₦${(amount / 1000000).toStringAsFixed(1)}M';
    } else if (amount >= 1000) {
      return '₦${(amount / 1000).toStringAsFixed(0)}K';
    }
    return _formatCurrency(amount);
  }

  @override
  Widget build(BuildContext context) {
    final goalProgress =
        _monthlyGoal > 0 ? (_totalEarned / _monthlyGoal).clamp(0.0, 1.0) : 0.0;

    return ClipRRect(
      borderRadius: BorderRadius.circular(AppDimens.radius),
      child: Stack(
        children: [
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    AppColors.primary,
                    Color.lerp(
                      AppColors.primary,
                      const Color(0xFF0A2E5C),
                      0.42,
                    )!,
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: const CustomPaint(painter: _NeloCardBackdropPainter()),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Nelo headline figure row: prominent balance paired with eye toggle.
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: _isLoading
                          ? SizedBox(
                              height: 34,
                              child: Align(
                                alignment: Alignment.centerLeft,
                                child: SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: AppColors.textInverse
                                        .withValues(alpha: 0.6),
                                  ),
                                ),
                              ),
                            )
                          : FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(
                                _isBalanceVisible
                                    ? _formatCurrency(_availableBalance)
                                    : '₦ ••••••',
                                style: AppTextStyles.displayLarge.copyWith(
                                  fontSize: 29,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textInverse,
                                  letterSpacing: -0.4,
                                  height: 1.15,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                            ),
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      onPressed: () {
                        setState(() {
                          _isBalanceVisible = !_isBalanceVisible;
                        });
                      },
                      tooltip:
                          _isBalanceVisible ? 'Hide balance' : 'Show balance',
                      constraints:
                          const BoxConstraints(minWidth: 36, minHeight: 36),
                      padding: EdgeInsets.zero,
                      icon: Icon(
                        _isBalanceVisible
                            ? FeatherIcons.eye
                            : FeatherIcons.eyeOff,
                        color: AppColors.textInverse.withValues(alpha: 0.9),
                        size: 20,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  'Available Balance',
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: AppColors.textInverse.withValues(alpha: 0.82),
                    fontWeight: FontWeight.w500,
                    fontSize: 13.5,
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Monthly Goal',
                      style: AppTextStyles.caption.copyWith(
                        color: AppColors.textInverse.withValues(alpha: 0.78),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    Text(
                      '${(goalProgress * 100).toStringAsFixed(0)}%',
                      style: AppTextStyles.caption.copyWith(
                        color: AppColors.textInverse,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppDimens.radiusPill),
                  child: LinearProgressIndicator(
                    value: goalProgress,
                    minHeight: 5,
                    backgroundColor:
                        AppColors.textInverse.withValues(alpha: 0.18),
                    valueColor: const AlwaysStoppedAnimation<Color>(
                      Color(0xFF4ADE80),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.only(top: 12),
                  decoration: BoxDecoration(
                    border: Border(
                      top: BorderSide(
                        color: AppColors.textInverse.withValues(alpha: 0.16),
                        width: AppDimens.borderWidth,
                      ),
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: _buildCompactStat(
                          'Pending',
                          _isBalanceVisible
                              ? _formatCurrencyCompact(_pendingBalance)
                              : '••••',
                          FeatherIcons.clock,
                        ),
                      ),
                      Container(
                        height: 22,
                        width: 1,
                        margin: const EdgeInsets.symmetric(horizontal: 10),
                        color: AppColors.textInverse.withValues(alpha: 0.18),
                      ),
                      Expanded(
                        child: _buildCompactStat(
                          'Goal',
                          _formatCurrencyCompact(_monthlyGoal),
                          FeatherIcons.target,
                        ),
                      ),
                      const SizedBox(width: 8),
                      InkWell(
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const TransactionsScreen(),
                            ),
                          );
                        },
                        borderRadius:
                            BorderRadius.circular(AppDimens.radiusPill),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 7,
                          ),
                          decoration: BoxDecoration(
                            color:
                                AppColors.textInverse.withValues(alpha: 0.16),
                            borderRadius:
                                BorderRadius.circular(AppDimens.radiusPill),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'History',
                                style: AppTextStyles.caption.copyWith(
                                  color: AppColors.textInverse,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(width: 4),
                              const Icon(
                                FeatherIcons.arrowRight,
                                size: 12,
                                color: AppColors.textInverse,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCompactStat(String label, String value, IconData icon) {
    return Row(
      children: [
        Icon(
          icon,
          size: 13,
          color: AppColors.textInverse.withValues(alpha: 0.78),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.caption.copyWith(
                  color: AppColors.textInverse.withValues(alpha: 0.72),
                  fontSize: 10,
                ),
              ),
              Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.caption.copyWith(
                  color: AppColors.textInverse,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _NeloCardBackdropPainter extends CustomPainter {
  const _NeloCardBackdropPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.06)
      ..style = PaintingStyle.fill;

    canvas.drawCircle(
      Offset(size.width * 0.92, size.height * 0.12),
      size.height * 0.55,
      paint,
    );
    canvas.drawCircle(
      Offset(size.width * 0.12, size.height * 0.95),
      size.height * 0.4,
      paint..color = Colors.white.withValues(alpha: 0.04),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
