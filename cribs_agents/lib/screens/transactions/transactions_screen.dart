import 'package:cribs_agents/core/constants/app_colors.dart';
import 'package:cribs_agents/core/constants/app_dimens.dart';
import 'package:cribs_agents/core/constants/app_text_styles.dart';
import 'package:cribs_agents/core/utils/formatters.dart';
import 'package:cribs_agents/models/transaction.dart';
import 'package:cribs_agents/screens/agents/user_widgets/searchbar.dart';
import 'package:cribs_agents/screens/transactions/transaction_details_screen.dart';
import 'package:cribs_agents/services/wallet_service.dart';
import 'package:cribs_agents/widgets/app_header_bar.dart';
import 'package:cribs_agents/widgets/segmented_pill_bar.dart';
import 'package:cribs_agents/widgets/shimmer_box.dart';
import 'package:cribs_agents/widgets/state_views.dart';
import 'package:cribs_agents/widgets/widgets.dart';
import 'package:feather_icons/feather_icons.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// Clean, date-grouped wallet transaction ledger with live search, segmented
/// filters (All / Credits / Withdrawals / Pending), and cash-flow summary tiles.
class TransactionsScreen extends StatefulWidget {
  final WalletService? walletService;

  const TransactionsScreen({super.key, this.walletService});

  @override
  State<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends State<TransactionsScreen> {
  late final WalletService _walletService;
  final TextEditingController _searchController = TextEditingController();

  List<Transaction> _allTransactions = [];
  bool _isLoading = true;
  String? _errorMessage;
  int _selectedFilterIndex = 0; // 0: All, 1: Credits, 2: Withdrawals, 3: Pending
  String _searchQuery = '';

  double _totalIncoming = 0.0;
  double _totalOutgoing = 0.0;

  int _currentPage = 1;
  int _lastPage = 1;
  bool _isLoadingMore = false;

  @override
  void initState() {
    super.initState();
    _walletService = widget.walletService ?? WalletService();
    _loadTransactions();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadTransactions({bool loadMore = false}) async {
    if (loadMore && _isLoadingMore) return;

    setState(() {
      if (loadMore) {
        _isLoadingMore = true;
      } else {
        _isLoading = true;
        _errorMessage = null;
        _currentPage = 1;
      }
    });

    final page = loadMore ? _currentPage + 1 : 1;
    final result = await _walletService.getTransactions(
      page: page,
      perPage: 20,
    );

    if (!mounted) return;

    setState(() {
      _isLoading = false;
      _isLoadingMore = false;

      if (result['success'] == true) {
        final txList = result['transactions'] as List? ?? [];
        final newTransactions = txList
            .map((tx) =>
                Transaction.fromWalletTransaction(tx as Map<String, dynamic>))
            .toList();

        if (loadMore) {
          _allTransactions.addAll(newTransactions);
        } else {
          _allTransactions = newTransactions;
        }
        _calculateSummary();

        final pagination = result['pagination'] as Map<String, dynamic>?;
        if (pagination != null) {
          _currentPage = pagination['current_page'] ?? page;
          _lastPage = pagination['last_page'] ?? 1;
        }
      } else {
        _errorMessage = result['message']?.toString() ??
            'Failed to load transaction history';
      }
    });
  }

  void _calculateSummary() {
    double incoming = 0.0;
    double outgoing = 0.0;

    for (final tx in _allTransactions) {
      if (tx.type == TransactionType.incoming) {
        incoming += tx.amount;
      } else {
        outgoing += tx.amount;
      }
    }

    _totalIncoming = incoming;
    _totalOutgoing = outgoing;
  }

  int get _pendingCount => _allTransactions
      .where((tx) => tx.status == 'pending' || tx.status == 'processing')
      .length;

  List<Transaction> _getFilteredTransactions() {
    Iterable<Transaction> list = _allTransactions;

    switch (_selectedFilterIndex) {
      case 1:
        list = list.where((tx) => tx.type == TransactionType.incoming);
        break;
      case 2:
        list = list.where((tx) => tx.type == TransactionType.outgoing);
        break;
      case 3:
        list = list.where(
          (tx) => tx.status == 'pending' || tx.status == 'processing',
        );
        break;
      default:
        break;
    }

    final q = _searchQuery.trim().toLowerCase();
    if (q.isNotEmpty) {
      list = list.where((tx) {
        return tx.title.toLowerCase().contains(q) ||
            (tx.reference?.toLowerCase().contains(q) ?? false) ||
            (tx.description?.toLowerCase().contains(q) ?? false);
      });
    }

    return list.toList();
  }

  String _dateGroupLabel(Transaction tx) {
    final dt = tx.createdAt;
    if (dt == null) return 'Transactions';
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(dt.year, dt.month, dt.day);
    final diff = today.difference(day).inDays;
    if (diff == 0) return 'Today';
    if (diff == 1) return 'Yesterday';
    return DateFormat('MMM d, yyyy').format(dt);
  }

  List<({String label, List<Transaction> items})> _groupByDate(
    List<Transaction> transactions,
  ) {
    final groups = <String, List<Transaction>>{};
    for (final tx in transactions) {
      final label = _dateGroupLabel(tx);
      groups.putIfAbsent(label, () => []).add(tx);
    }
    return [
      for (final entry in groups.entries)
        (label: entry.key, items: entry.value),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final hPad = AppDimens.horizontalPadding(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const AppHeaderBar(
        title: 'Transaction History',
        showBottomBorder: false,
      ),
      body: Column(
        children: [
          Container(
            color: AppColors.surface,
            padding: EdgeInsets.fromLTRB(hPad, 8, hPad, 12),
            child: Column(
              children: [
                SearchBarWidget(
                  hintText: 'Search by title or reference...',
                  controller: _searchController,
                  debounceDuration: Duration.zero,
                  onChanged: (value) => setState(() => _searchQuery = value),
                ),
                const SizedBox(height: 10),
                SegmentedPillBar(
                  selectedIndex: _selectedFilterIndex,
                  onChanged: (index) =>
                      setState(() => _selectedFilterIndex = index),
                  items: [
                    const SegmentTabItem(label: 'All'),
                    const SegmentTabItem(label: 'Credits'),
                    const SegmentTabItem(label: 'Payouts'),
                    SegmentTabItem(
                      label: 'Pending',
                      badgeCount: _pendingCount,
                    ),
                  ],
                ),
              ],
            ),
          ),
          const Divider(height: 0.5, thickness: 0.5, color: AppColors.border),
          Expanded(child: _buildBody(hPad)),
        ],
      ),
    );
  }

  Widget _buildBody(double hPad) {
    if (_isLoading) {
      return ListView(
        padding: EdgeInsets.all(hPad),
        children: [
          CardContainer(
            padding: EdgeInsets.zero,
            child: Column(
              children: List.generate(
                6,
                (index) => const Column(
                  children: [
                    Padding(
                      padding:
                          EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      child: SkeletonListRow(),
                    ),
                    Divider(height: 0.5, color: AppColors.border),
                  ],
                ),
              ),
            ),
          ),
        ],
      );
    }

    if (_errorMessage != null) {
      return ErrorStateView(
        message: _errorMessage!,
        onRetry: () => _loadTransactions(),
      );
    }

    final filtered = _getFilteredTransactions();
    final grouped = _groupByDate(filtered);

    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: () => _loadTransactions(),
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          if (_allTransactions.isNotEmpty)
            SliverPadding(
              padding: EdgeInsets.fromLTRB(hPad, 14, hPad, 0),
              sliver: SliverToBoxAdapter(child: _buildSummaryRow()),
            ),
          if (filtered.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: _buildEmptyState(),
            )
          else
            SliverPadding(
              padding: EdgeInsets.fromLTRB(hPad, 14, hPad, 24),
              sliver: SliverList.builder(
                itemCount: grouped.length + (_currentPage < _lastPage ? 1 : 0),
                itemBuilder: (context, index) {
                  if (index == grouped.length) {
                    return Padding(
                      padding: const EdgeInsets.only(top: 16),
                      child: Center(
                        child: _isLoadingMore
                            ? const CustomLoadingIndicator()
                            : OutlinedActionButton(
                                text: 'Load More Transactions',
                                icon: FeatherIcons.refreshCw,
                                borderColor: AppColors.borderMedium,
                                textColor: AppColors.primary,
                                onPressed: () =>
                                    _loadTransactions(loadMore: true),
                              ),
                      ),
                    );
                  }

                  final group = grouped[index];
                  return Padding(
                    padding: EdgeInsets.only(
                      bottom: index == grouped.length - 1 ? 0 : 16,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(left: 2, bottom: 8),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                group.label,
                                style: AppTextStyles.caption.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textSecondary,
                                  letterSpacing: 0.2,
                                ),
                              ),
                              Text(
                                '${group.items.length} ${group.items.length == 1 ? 'entry' : 'entries'}',
                                style: AppTextStyles.caption.copyWith(
                                  fontSize: 11,
                                  color: AppColors.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        CardContainer(
                          padding: EdgeInsets.zero,
                          clipBehavior: Clip.antiAlias,
                          child: Column(
                            children: [
                              for (int i = 0; i < group.items.length; i++) ...[
                                if (i > 0)
                                  const Divider(
                                    height: 0.5,
                                    thickness: 0.5,
                                    color: AppColors.border,
                                    indent: 66,
                                    endIndent: 14,
                                  ),
                                TransactionListItem(
                                  transaction: group.items[i],
                                  onTap: () {
                                    final tx = group.items[i];
                                    if (tx.id != null) {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) =>
                                              TransactionDetailsScreen(
                                            transactionId: tx.id!,
                                            transactionTitle: tx.title,
                                          ),
                                        ),
                                      );
                                    }
                                  },
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildSummaryRow() {
    return Row(
      children: [
        Expanded(
          child: _SummaryMetricTile(
            label: 'Total Money In',
            amount: _totalIncoming,
            icon: FeatherIcons.arrowDownLeft,
            tone: AppColors.success,
            toneBg: AppColors.successLight,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _SummaryMetricTile(
            label: 'Total Money Out',
            amount: _totalOutgoing,
            icon: FeatherIcons.arrowUpRight,
            tone: AppColors.danger,
            toneBg: AppColors.dangerLight,
          ),
        ),
      ],
    );
  }

  Widget _buildEmptyState() {
    if (_searchQuery.trim().isNotEmpty) {
      return EmptyStateView(
        icon: FeatherIcons.search,
        title: 'No Matching Transactions',
        subtitle: 'No entries matched "${_searchQuery.trim()}".',
        actionLabel: 'Clear Search',
        onAction: () {
          _searchController.clear();
          setState(() => _searchQuery = '');
        },
      );
    }

    switch (_selectedFilterIndex) {
      case 1:
        return const EmptyStateView(
          icon: FeatherIcons.arrowDownLeft,
          title: 'No Credits Yet',
          subtitle: 'Deposits and escrow releases will appear here.',
        );
      case 2:
        return const EmptyStateView(
          icon: FeatherIcons.arrowUpRight,
          title: 'No Withdrawals Yet',
          subtitle: 'Bank payouts and fees will appear here.',
        );
      case 3:
        return const EmptyStateView(
          icon: FeatherIcons.clock,
          title: 'No Pending Transactions',
          subtitle: 'All wallet activity has settled.',
        );
      default:
        return const EmptyStateView(
          icon: FeatherIcons.fileText,
          title: 'No Transactions Yet',
          subtitle: 'Your wallet activity history will appear here.',
        );
    }
  }
}

class _SummaryMetricTile extends StatelessWidget {
  final String label;
  final double amount;
  final IconData icon;
  final Color tone;
  final Color toneBg;

  const _SummaryMetricTile({
    required this.label,
    required this.amount,
    required this.icon,
    required this.tone,
    required this.toneBg,
  });

  @override
  Widget build(BuildContext context) {
    return CardContainer(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              color: toneBg,
              borderRadius: BorderRadius.circular(9),
            ),
            child: Icon(icon, size: 15, color: tone),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.caption.copyWith(
                    fontSize: 11,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  AppFormatters.formatCompactNaira(amount),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.h4.copyWith(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
