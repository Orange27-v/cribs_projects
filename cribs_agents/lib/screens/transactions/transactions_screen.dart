import 'package:cribs_agents/constants.dart';
import 'package:cribs_agents/core/constants/app_colors.dart';
import 'package:cribs_agents/core/constants/app_dimens.dart';
import 'package:cribs_agents/core/constants/app_text_styles.dart';
import 'package:cribs_agents/models/transaction.dart';
import 'package:cribs_agents/services/wallet_service.dart';
import 'package:cribs_agents/widgets/app_header_bar.dart';
import 'package:cribs_agents/widgets/widgets.dart';
import 'package:cribs_agents/screens/transactions/transaction_details_screen.dart';
import 'package:feather_icons/feather_icons.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class TransactionsScreen extends StatefulWidget {
  const TransactionsScreen({super.key});

  @override
  State<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends State<TransactionsScreen>
    with SingleTickerProviderStateMixin {
  final WalletService _walletService = WalletService();

  List<Transaction> _allTransactions = [];
  bool _isLoading = true;
  String? _errorMessage;

  // Summary stats
  double _totalIncoming = 0.0;
  double _totalOutgoing = 0.0;

  // Pagination
  int _currentPage = 1;
  int _lastPage = 1;
  bool _isLoadingMore = false;

  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _tabController.addListener(_onTabChange);
    _loadTransactions();
  }

  @override
  void dispose() {
    _tabController.removeListener(_onTabChange);
    _tabController.dispose();
    super.dispose();
  }

  void _onTabChange() {
    if (_tabController.indexIsChanging) {
      setState(() {});
    }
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

    if (mounted) {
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
            _calculateSummary();
          }

          final pagination = result['pagination'] as Map<String, dynamic>?;
          if (pagination != null) {
            _currentPage = pagination['current_page'] ?? 1;
            _lastPage = pagination['last_page'] ?? 1;
          }
        } else {
          _errorMessage = result['message'];
        }
      });
    }
  }

  void _calculateSummary() {
    _totalIncoming = 0.0;
    _totalOutgoing = 0.0;

    for (final tx in _allTransactions) {
      if (tx.type == TransactionType.incoming) {
        _totalIncoming += tx.amount;
      } else {
        _totalOutgoing += tx.amount;
      }
    }
  }

  List<Transaction> _getFilteredTransactions() {
    switch (_tabController.index) {
      case 0: // Successful (deposits, escrow releases)
        return _allTransactions
            .where((tx) =>
                tx.status == 'success' && tx.type == TransactionType.incoming)
            .toList();
      case 1: // Pending
        return _allTransactions
            .where((tx) => tx.status == 'pending' || tx.status == 'processing')
            .toList();
      case 2: // Withdrawn
        return _allTransactions
            .where((tx) => tx.type == TransactionType.outgoing)
            .toList();
      default:
        return _allTransactions;
    }
  }

  String _formatCurrencyCompact(double amount) {
    if (amount >= 1000000) {
      return '₦${(amount / 1000000).toStringAsFixed(1)}M';
    } else if (amount >= 1000) {
      return '₦${(amount / 1000).toStringAsFixed(0)}K';
    }
    return NumberFormat.currency(locale: 'en_NG', symbol: '₦', decimalDigits: 0)
        .format(amount);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const AppHeaderBar(
        title: 'Transactions',
        showBottomBorder: false,
      ),
      body: Column(
        children: [
          Container(
            decoration: const BoxDecoration(
              color: AppColors.surface,
              border: Border(
                bottom: BorderSide(
                  color: AppColors.border,
                  width: AppDimens.borderWidth,
                ),
              ),
            ),
            child: TabBar(
              controller: _tabController,
              indicatorColor: AppColors.primary,
              labelColor: AppColors.primary,
              unselectedLabelColor: AppColors.textMuted,
              tabs: const [
                Tab(text: 'Successful'),
                Tab(text: 'Pending'),
                Tab(text: 'Withdrawn'),
              ],
            ),
          ),
          Padding(
            padding: kPaddingAll16,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Transaction History',
                  style: AppTextStyles.h4.copyWith(
                    fontSize: 15,
                    color: AppColors.primary,
                  ),
                ),
                Text(
                  'In ${_formatCurrencyCompact(_totalIncoming)}  Out ${_formatCurrencyCompact(_totalOutgoing)}',
                  style: AppTextStyles.caption.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: _buildBody(),
          ),
        ],
      ),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: kPrimaryColor),
      );
    }

    if (_errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: NetworkErrorWidget(
            errorMessage: _errorMessage,
            onRefresh: () => _loadTransactions(),
            title: 'Error Loading Transactions',
          ),
        ),
      );
    }

    final filteredTransactions = _getFilteredTransactions();

    if (filteredTransactions.isEmpty) {
      return _buildEmptyState();
    }

    return CustomRefreshIndicator(
      onRefresh: () => _loadTransactions(),
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        physics: const AlwaysScrollableScrollPhysics(),
        child: CardContainer(
          padding: EdgeInsets.zero,
          child: ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: filteredTransactions.length +
                (_currentPage < _lastPage ? 1 : 0),
            separatorBuilder: (context, index) => Divider(
              height: 1,
              color: kGrey.shade200,
              indent: 16,
              endIndent: 16,
            ),
            itemBuilder: (context, index) {
              if (index == filteredTransactions.length) {
                // Load more button
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  child: _isLoadingMore
                      ? const Center(
                          child:
                              CircularProgressIndicator(color: kPrimaryColor),
                        )
                      : TextButton(
                          onPressed: () => _loadTransactions(loadMore: true),
                          child: Text(
                            'Load More',
                            style: AppTextStyles.button.copyWith(
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                );
              }

              final transaction = filteredTransactions[index];
              return TransactionListItem(
                transaction: transaction,
                onTap: () {
                  if (transaction.id != null) {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => TransactionDetailsScreen(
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
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    String message;
    IconData icon;

    switch (_tabController.index) {
      case 0:
        return CustomRefreshIndicator(
          onRefresh: () => _loadTransactions(),
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            child: SizedBox(
              height: MediaQuery.sizeOf(context).height * 0.6,
              child: const EmptyStateWidget(
                message:
                    'No Successful Transactions\nYou have no successful transactions yet',
                icon: FeatherIcons.checkCircle,
              ),
            ),
          ),
        );
      case 1:
        message = 'No Pending Transactions\nYou have no pending transactions';
        icon = Icons.pending_outlined;
        break;
      case 2:
        message = 'No Withdrawals\nYou have not made any withdrawals yet';
        icon = Icons.account_balance_wallet_outlined;
        break;
      default:
        message = 'No Transactions\nYou have no transactions history';
        icon = Icons.receipt_long_outlined;
    }

    return CustomRefreshIndicator(
      onRefresh: () => _loadTransactions(),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: SizedBox(
          height: MediaQuery.of(context).size.height * 0.6,
          child: EmptyStateWidget(
            message: message,
            icon: icon,
          ),
        ),
      ),
    );
  }
}
