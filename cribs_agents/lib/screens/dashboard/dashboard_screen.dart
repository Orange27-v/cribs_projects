import 'package:cribs_agents/core/constants/app_colors.dart';
import 'package:cribs_agents/core/constants/app_dimens.dart';
import 'package:cribs_agents/core/constants/app_text_styles.dart';
import 'package:cribs_agents/models/transaction.dart';
import 'package:cribs_agents/services/agent_stats_service.dart';
import 'package:cribs_agents/services/wallet_service.dart';
import 'package:cribs_agents/widgets/content_card.dart';
import 'package:cribs_agents/widgets/settings_kit.dart';
import 'package:cribs_agents/widgets/shimmer_box.dart';
import 'package:cribs_agents/widgets/widgets.dart';
import 'package:feather_icons/feather_icons.dart';
import 'package:flutter/material.dart';

import '../clients/clients_screen.dart';
import '../deposit/deposit_screen.dart';
import '../leads/leads_screen.dart';
import '../plans/subscription_history_screen.dart';
import '../properties/properties_screen.dart';
import '../review/review_screen.dart';
import '../schedule/schedule_screen.dart';
import '../set_active_areas/set_active_areas_screen.dart';
import '../set_rate/set_rate_screen.dart';
import '../transactions/transaction_details_screen.dart';
import '../transactions/transactions_screen.dart';
import '../withdrawal/withdrawal_screen.dart';
import 'earnings_card.dart';

class DashboardScreen extends StatefulWidget {
  final WalletService? walletService;
  final Future<Map<String, dynamic>> Function()? statsFetcher;

  const DashboardScreen({
    super.key,
    this.walletService,
    this.statsFetcher,
  });

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen>
    with SingleTickerProviderStateMixin {
  late final WalletService _walletService;

  List<Transaction> _transactions = [];
  bool _isLoadingTransactions = true;
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;

  int _earningsRefreshKey = 0;

  AgentStats? _stats;
  bool _isLoadingStats = true;

  @override
  void initState() {
    super.initState();
    _walletService = widget.walletService ?? WalletService();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 500),
      vsync: this,
    );
    _fadeAnimation = CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeInOut,
    );
    _loadTransactions();
    _loadStats();
    _animationController.forward();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  Future<void> _loadTransactions() async {
    setState(() {
      _isLoadingTransactions = true;
    });

    final result = await _walletService.getTransactions(perPage: 6);

    if (!mounted) return;
    setState(() {
      _isLoadingTransactions = false;
      if (result['success'] == true) {
        final txList = result['transactions'] as List? ?? [];
        _transactions = txList
            .map((tx) =>
                Transaction.fromWalletTransaction(tx as Map<String, dynamic>))
            .toList();
      }
    });
  }

  Future<void> _loadStats() async {
    setState(() => _isLoadingStats = true);
    final result = await (widget.statsFetcher != null
        ? widget.statsFetcher!()
        : AgentStatsService.getAgentStats());
    if (!mounted) return;
    setState(() {
      _isLoadingStats = false;
      if (result['success'] == true) {
        _stats = result['data'] as AgentStats;
      }
    });
  }

  Future<void> _refreshDashboard() async {
    setState(() {
      _earningsRefreshKey++;
    });
    await Future.wait([_loadTransactions(), _loadStats()]);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: CustomRefreshIndicator(
        onRefresh: _refreshDashboard,
        child: FadeTransition(
          opacity: _fadeAnimation,
          child: ListView(
            padding: EdgeInsets.symmetric(
              horizontal: AppDimens.horizontalPadding(context),
              vertical: 16,
            ),
            children: [
              EarningsCard(
                key: ValueKey(_earningsRefreshKey),
                walletService: _walletService,
              ),
              const SizedBox(height: 16),
              _buildActionButtons(),
              const SizedBox(height: 16),
              _buildQuickSettings(),
              const SizedBox(height: 16),
              _buildStatsGrid(),
              const SizedBox(height: 16),
              _buildRecentTransactions(),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildActionButtons() {
    return Row(
      children: [
        Expanded(
          child: _WalletActionTile(
            title: 'Add Funds',
            subtitle: 'Instant top-up',
            icon: FeatherIcons.plus,
            isPrimary: true,
            onTap: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => DepositScreen(walletService: _walletService),
                ),
              );
              if (mounted) _refreshDashboard();
            },
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _WalletActionTile(
            title: 'Withdraw',
            subtitle: 'To bank account',
            icon: FeatherIcons.arrowUpRight,
            isPrimary: false,
            onTap: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) =>
                      WithdrawScreen(walletService: _walletService),
                ),
              );
              if (mounted) _refreshDashboard();
            },
          ),
        ),
      ],
    );
  }

  Widget _buildQuickSettings() {
    return ContentCard(
      title: 'Quick Actions',
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
      child: Row(
        children: [
          Expanded(
            child: _buildQuickActionItem(
              title: 'Set Rate',
              icon: FeatherIcons.sliders,
              tone: AppColors.success,
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const SetRateScreen()),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _buildQuickActionItem(
              title: 'Active Areas',
              icon: FeatherIcons.mapPin,
              tone: AppColors.primary,
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const SetActiveAreasScreen(),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _buildQuickActionItem(
              title: 'Sub History',
              icon: FeatherIcons.clock,
              tone: AppColors.warning,
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const SubscriptionHistoryScreen(),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _buildQuickActionItem(
              title: 'Wallet',
              icon: FeatherIcons.list,
              tone: AppColors.primaryDark,
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const TransactionsScreen(),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickActionItem({
    required String title,
    required IconData icon,
    required Color tone,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppDimens.radiusSmall),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconTile(
              icon: icon,
              tone: tone,
              size: 38,
              iconSize: 18,
              isCircle: true,
            ),
            const SizedBox(height: 8),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                title,
                textAlign: TextAlign.center,
                maxLines: 1,
                style: AppTextStyles.caption.copyWith(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatsGrid() {
    return ContentCard(
      title: 'Overview',
      child: LayoutBuilder(
        builder: (context, constraints) {
          final crossAxisCount = constraints.maxWidth >= 600 ? 6 : 3;
          const spacing = 10.0;
          final itemWidth =
              (constraints.maxWidth - (spacing * (crossAxisCount - 1))) /
                  crossAxisCount;
          final textScale =
              MediaQuery.textScalerOf(context).scale(1.0).clamp(1.0, 1.5);
          final targetHeight = 96.0 * textScale;
          final aspectRatio = itemWidth / targetHeight;

          return GridView.count(
            crossAxisCount: crossAxisCount,
            padding: EdgeInsets.zero,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: spacing,
            mainAxisSpacing: spacing,
            childAspectRatio: aspectRatio,
            children: [
              _buildStatCard(
                icon: FeatherIcons.star,
                label: 'Rating',
                value: _isLoadingStats ? '—' : _stats?.averageRating ?? '0.0',
                tone: AppColors.warning,
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const ReviewScreen()),
                ),
              ),
              _buildStatCard(
                icon: FeatherIcons.users,
                label: 'Clients',
                value: _isLoadingStats ? '—' : '${_stats?.totalClients ?? 0}',
                tone: AppColors.primary,
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const ClientsScreen()),
                ),
              ),
              _buildStatCard(
                icon: FeatherIcons.checkCircle,
                label: 'Closed Deals',
                value: _isLoadingStats ? '—' : '${_stats?.closedDeals ?? 0}',
                tone: AppColors.success,
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const MyScheduleScreen(
                      initialTabIndex: 2,
                      initialFilterStatus: 'Completed',
                    ),
                  ),
                ),
              ),
              _buildStatCard(
                icon: FeatherIcons.home,
                label: 'Listings',
                value: _isLoadingStats ? '—' : '${_stats?.totalListings ?? 0}',
                tone: AppColors.primaryDark,
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const PropertiesScreen()),
                ),
              ),
              _buildStatCard(
                icon: FeatherIcons.trendingUp,
                label: 'Leads',
                value: _isLoadingStats ? '—' : '${_stats?.totalLeads ?? 0}',
                tone: AppColors.success,
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const LeadsScreen()),
                ),
              ),
              _buildStatCard(
                icon: FeatherIcons.calendar,
                label: 'Schedule',
                value: _isLoadingStats
                    ? '—'
                    : '${_stats?.totalAppointments ?? 0}',
                tone: AppColors.danger,
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const MyScheduleScreen(),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildStatCard({
    required IconData icon,
    required String label,
    required String value,
    required Color tone,
    VoidCallback? onTap,
  }) {
    return Material(
      color: AppColors.background,
      borderRadius: BorderRadius.circular(AppDimens.radius),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppDimens.radius),
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppDimens.radius),
            border: Border.all(
              color: AppColors.border,
              width: AppDimens.borderWidth,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconTile(
                    icon: icon,
                    tone: tone,
                    size: 26,
                    iconSize: 13,
                  ),
                  if (onTap != null)
                    const Icon(
                      FeatherIcons.chevronRight,
                      size: 13,
                      color: AppColors.textMuted,
                    ),
                ],
              ),
              const Spacer(),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  value,
                  style: AppTextStyles.h3.copyWith(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.4,
                    height: 1.15,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.caption.copyWith(
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRecentTransactions() {
    if (_isLoadingTransactions) {
      return const ContentCard(
        title: 'Recent Transactions',
        child: Column(
          children: [
            SkeletonListRow(),
            SizedBox(height: 8),
            SkeletonListRow(),
            SizedBox(height: 8),
            SkeletonListRow(),
          ],
        ),
      );
    }

    if (_transactions.isEmpty) {
      return ContentCard(
        title: 'Recent Transactions',
        onViewAll: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const TransactionsScreen()),
        ),
        child: const EmptyStateWidget(
          message:
              'No transactions yet\nYour transaction history will appear here',
          icon: FeatherIcons.fileText,
        ),
      );
    }

    return ContentCard(
      title: 'Recent Transactions',
      badgeCount: _transactions.length,
      padding: EdgeInsets.zero,
      headerPadding: const EdgeInsets.fromLTRB(14, 14, 10, 0),
      onViewAll: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const TransactionsScreen()),
      ),
      child: ListView.separated(
        padding: EdgeInsets.zero,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: _transactions.length > 6 ? 6 : _transactions.length,
        separatorBuilder: (_, __) => const Divider(
          height: 1,
          color: AppColors.border,
          indent: 16,
          endIndent: 16,
        ),
        itemBuilder: (context, index) {
          final transaction = _transactions[index];
          return TransactionListItem(
            transaction: transaction,
            onTap: () {
              if (transaction.id != null) {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => TransactionDetailsScreen(
                      transactionId: transaction.id!,
                      transactionTitle: transaction.title,
                    ),
                  ),
                );
              }
            },
          );
        },
      ),
    );
  }
}

/// Bespoke fintech wallet action tile pairing a rounded icon badge with a
/// concise primary label and single-line micro-hint.
class _WalletActionTile extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final bool isPrimary;
  final VoidCallback onTap;

  const _WalletActionTile({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.isPrimary,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final bgColor = isPrimary ? AppColors.primary : AppColors.surface;
    final borderColor = isPrimary ? AppColors.primary : AppColors.border;
    final iconBg = isPrimary
        ? AppColors.textInverse.withValues(alpha: 0.18)
        : AppColors.primaryLight;
    final iconFg = isPrimary ? AppColors.textInverse : AppColors.primary;
    final titleColor =
        isPrimary ? AppColors.textInverse : AppColors.textPrimary;
    final subtitleColor = isPrimary
        ? AppColors.textInverse.withValues(alpha: 0.82)
        : AppColors.textSecondary;

    return CardContainer(
      padding: EdgeInsets.zero,
      color: bgColor,
      borderColor: borderColor,
      clipBehavior: Clip.antiAlias,
      boxShadow: isPrimary
          ? const []
          : [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.02),
                offset: const Offset(0, 1),
                blurRadius: 3,
              ),
            ],
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppDimens.radius),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: iconBg,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, size: 16, color: iconFg),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.button.copyWith(
                          color: titleColor,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 1),
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.caption.copyWith(
                          color: subtitleColor,
                          fontSize: 10.5,
                        ),
                      ),
                    ],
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
