import 'package:intl/intl.dart';

enum TransactionType { incoming, outgoing }

class Transaction {
  final int? id;
  final String title;
  final String date;
  final double amount;
  final TransactionType type;
  final String status;
  final String? reference;
  final String? description;
  final DateTime? createdAt;
  final String? transactionType;

  Transaction({
    this.id,
    required this.title,
    required this.date,
    required this.amount,
    required this.type,
    required this.status,
    this.reference,
    this.description,
    this.createdAt,
    this.transactionType,
  });

  /// Create from wallet transaction API response.
  factory Transaction.fromWalletTransaction(Map<String, dynamic> json) {
    final txType = (json['transaction_type'] ?? json['type'] ?? '').toString();
    final isCredit = json['is_credit'] == true ||
        txType == 'deposit' ||
        txType == 'refund' ||
        txType == 'escrow_release';

    final rawCreatedAt = json['created_at']?.toString();
    final parsedCreatedAt = rawCreatedAt != null && rawCreatedAt.isNotEmpty
        ? DateTime.tryParse(rawCreatedAt)?.toLocal()
        : null;

    final rawAmount = json['amount'];
    final parsedAmount = (rawAmount is num)
        ? rawAmount.toDouble()
        : double.tryParse(rawAmount?.toString() ?? '0') ?? 0.0;

    final rawDescription = json['description']?.toString().trim();
    final resolvedTitle = (rawDescription != null && rawDescription.isNotEmpty)
        ? rawDescription
        : _getTitleFromType(txType);

    return Transaction(
      id: (json['id'] is num)
          ? (json['id'] as num).toInt()
          : int.tryParse(json['id']?.toString() ?? ''),
      title: resolvedTitle,
      date: _formatDate(parsedCreatedAt, rawCreatedAt),
      amount: parsedAmount,
      type: isCredit ? TransactionType.incoming : TransactionType.outgoing,
      status: (json['status'] ?? 'pending').toString().toLowerCase(),
      reference: json['reference']?.toString(),
      description: rawDescription,
      createdAt: parsedCreatedAt,
      transactionType: txType.isNotEmpty ? txType : null,
    );
  }

  static String _getTitleFromType(String type) {
    switch (type) {
      case 'deposit':
        return 'Wallet Deposit';
      case 'withdrawal':
        return 'Bank Withdrawal';
      case 'refund':
        return 'Refund';
      case 'escrow_release':
        return 'Escrow Released';
      case 'escrow_hold':
        return 'Escrow Hold';
      case 'platform_fee':
        return 'Platform Fee';
      default:
        return 'Transaction';
    }
  }

  static String _formatDate(DateTime? parsed, String? rawFallback) {
    if (parsed == null) return rawFallback ?? '';
    return '${DateFormat.MMMd().format(parsed)} · ${DateFormat.jm().format(parsed)}';
  }
}
