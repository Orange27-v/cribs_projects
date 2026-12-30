import 'dart:async';

import 'package:cribs_agents/core/constants/app_colors.dart';
import 'package:cribs_agents/core/constants/app_dimens.dart';
import 'package:cribs_agents/core/constants/app_text_styles.dart';
import 'package:cribs_agents/services/plan_service.dart';
import 'package:cribs_agents/widgets/app_header_bar.dart';
import 'package:cribs_agents/widgets/widgets.dart';
import 'package:feather_icons/feather_icons.dart';
import 'package:flutter/material.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:intl/intl.dart';

class BillingStatusScreen extends StatefulWidget {
  final PurchaseResult result;

  const BillingStatusScreen({super.key, required this.result});

  @override
  State<BillingStatusScreen> createState() => _BillingStatusScreenState();
}

class _BillingStatusScreenState extends State<BillingStatusScreen> {
  late PurchaseResult _currentResult;
  StreamSubscription<PurchaseResult>? _resultListener;

  @override
  void initState() {
    super.initState();
    _currentResult = widget.result;
    _attachResultListenerIfNeeded();
  }

  @override
  void didUpdateWidget(covariant BillingStatusScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.result != widget.result) {
      _resultListener?.cancel();
      _resultListener = null;
      _currentResult = widget.result;
      _attachResultListenerIfNeeded();
    }
  }

  void _attachResultListenerIfNeeded() {
    final bool awaitingConfirmation =
        (_currentResult.status == PurchaseStatus.purchased ||
                _currentResult.status == PurchaseStatus.restored ||
                _currentResult.status == PurchaseStatus.pending) &&
            !_currentResult.isAcknowledged;

    if (awaitingConfirmation) {
      _resultListener = PlanService.purchaseResultStream.listen((res) {
        if (!_matchesCurrentPurchase(res.details)) return;
        if (mounted) {
          setState(() {
            _currentResult = res;
          });
        }
      });
    }
  }

  bool _matchesCurrentPurchase(PurchaseDetails? incoming) {
    final current = _currentResult.details;
    if (current == null || incoming == null) return true;

    final currentId = current.purchaseID ?? '';
    final incomingId = incoming.purchaseID ?? '';
    if (currentId.isNotEmpty && incomingId.isNotEmpty) {
      return currentId == incomingId;
    }

    return current.productID == incoming.productID &&
        current.verificationData.serverVerificationData ==
            incoming.verificationData.serverVerificationData;
  }

  @override
  void dispose() {
    _resultListener?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) {
          PlanService.stopHeartbeat();
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: const AppHeaderBar(
          title: 'Payment Status',
          showBack: false,
        ),
        body: SingleChildScrollView(
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: AppDimens.horizontalPadding(context),
              vertical: 28.0,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildStatusHeader(),
                const SizedBox(height: 28),
                _buildExplanationCard(),
                const SizedBox(height: 20),
                _buildDetailsCard(),
                const SizedBox(height: 40),
                _buildActionButtons(context),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStatusHeader() {
    IconData icon;
    Color color;
    String title;

    if (_currentResult.status == PurchaseStatus.purchased ||
        _currentResult.status == PurchaseStatus.restored) {
      if (_currentResult.isAcknowledged) {
        icon = FeatherIcons.checkCircle;
        color = AppColors.success;
        title = _currentResult.status == PurchaseStatus.restored
            ? 'Subscription Restored'
            : 'Payment Successful';
      } else {
        return Column(
          children: [
            const CustomLoadingIndicator(size: 72, strokeWidth: 4),
            const SizedBox(height: 16),
            Text(
              'Awaiting Confirmation',
              style: AppTextStyles.h2.copyWith(fontSize: 22),
              textAlign: TextAlign.center,
            ),
          ],
        );
      }
    } else if (_currentResult.status == PurchaseStatus.pending) {
      icon = FeatherIcons.clock;
      color = AppColors.primary;
      title = 'Payment Pending';
    } else if (_currentResult.status == PurchaseStatus.error) {
      icon = FeatherIcons.xCircle;
      color = AppColors.danger;
      title = 'Payment Failed';
    } else if (_currentResult.status == PurchaseStatus.canceled) {
      icon = FeatherIcons.slash;
      color = AppColors.textMuted;
      title = 'Payment Cancelled';
    } else {
      icon = FeatherIcons.helpCircle;
      color = AppColors.textMuted;
      title = 'Unknown Status';
    }

    return Column(
      children: [
        Icon(icon, size: 72, color: color),
        const SizedBox(height: 16),
        Text(
          title,
          style: AppTextStyles.h2.copyWith(fontSize: 22),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  Widget _buildExplanationCard() {
    String explanation;
    String? subTitle;

    if (_currentResult.status == PurchaseStatus.purchased ||
        _currentResult.status == PurchaseStatus.restored) {
      if (_currentResult.isAcknowledged) {
        explanation = _currentResult.status == PurchaseStatus.restored
            ? 'Your past subscription has been restored and verified. You can continue listing properties right away.'
            : 'Your subscription has been successfully activated. You can now access all features of your selected plan immediately.';
      } else {
        explanation =
            'Your payment was received, and our server is finalizing the handshake with Google Play.';
        subTitle =
            'This usually completes within a few seconds. You can also pull down to refresh on the Plans screen.';
      }
    } else if (_currentResult.status == PurchaseStatus.pending) {
      explanation =
          'Google is still processing your payment. This usually happens with slow bank responses or pending verification.';
      subTitle =
          'You can close this screen; your subscription will activate automatically once Google finishes processing.';
    } else if (_currentResult.status == PurchaseStatus.error) {
      explanation = _getReadableErrorMessage();
    } else if (_currentResult.status == PurchaseStatus.canceled) {
      explanation =
          'The transaction was cancelled. No charges were made to your Google Play account.';
    } else {
      explanation = 'Something went wrong. Please check your internet and try again.';
    }

    return CardContainer(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          Text(
            explanation,
            style: AppTextStyles.bodyLarge.copyWith(
              fontSize: 15,
              color: AppColors.textPrimary,
              height: 1.5,
            ),
            textAlign: TextAlign.center,
          ),
          if (subTitle != null) ...[
            const SizedBox(height: 12),
            Text(
              subTitle,
              style: AppTextStyles.bodySmall.copyWith(height: 1.4),
              textAlign: TextAlign.center,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildDetailsCard() {
    final detailsView = _buildDetailRows();
    if (detailsView.isEmpty) return const SizedBox.shrink();

    return CardContainer(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'PAYMENT DETAILS',
            style: AppTextStyles.caption.copyWith(
              fontWeight: FontWeight.w700,
              letterSpacing: 0.8,
            ),
          ),
          const SizedBox(height: 16),
          ...detailsView,
        ],
      ),
    );
  }

  List<Widget> _buildDetailRows() {
    final List<Widget> rows = [];
    if (_currentResult.details == null) return rows;

    final purchase = _currentResult.details!;

    rows.add(_buildRow('Product ID', purchase.productID));
    if (purchase.purchaseID != null && purchase.purchaseID!.isNotEmpty) {
      rows.add(_buildRow('Transaction ID', purchase.purchaseID!));
    }

    final date = DateTime.fromMillisecondsSinceEpoch(
      int.tryParse(purchase.transactionDate ?? '') ??
          DateTime.now().millisecondsSinceEpoch,
    );
    rows.add(_buildRow('Date', DateFormat('MMM dd, yyyy HH:mm').format(date)));

    return rows;
  }

  Widget _buildRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: AppTextStyles.bodyMedium,
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              value,
              style: AppTextStyles.h4.copyWith(fontSize: 14),
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.end,
            ),
          ),
        ],
      ),
    );
  }

  String _getReadableErrorMessage() {
    if (_currentResult.message != null && _currentResult.message!.isNotEmpty) {
      return _currentResult.message!;
    }

    final error = _currentResult.details?.error;
    if (error == null) {
      return 'We encountered an issue verifying your payment. Please try again or contact support if the problem persists.';
    }

    final code = error.code.toLowerCase();
    final message = error.message.toLowerCase();

    if (message.contains('developererror') ||
        code.contains('developer_error') ||
        code == '5') {
      return 'Technical Configuration Error (Code 5). Ensure your account is a Google Play License Tester, does not already own this subscription, and matches Play Console signing.';
    }

    if (code.contains('itemalreadyowned') || code == '7') {
      return 'You already own an active Google Play subscription for this plan. Tap Restore Past Subscription to sync it.';
    }

    if (code.contains('usercanceled') || code == '1') {
      return 'The payment was cancelled by you. No funds were deducted.';
    }

    if (code.contains('billingunavailable') || code == '3') {
      return 'Billing is not supported for your Google account or region.';
    }

    if (code == 'purchase_error' || code == '6') {
      return 'The Play Store encountered an issue processing this request. Please check your payment method.';
    }

    switch (code) {
      case '2':
        return 'Google Play is temporarily unavailable. Check your internet connection and try again.';
      case '4':
        return 'The selected subscription plan is currently unavailable in Google Play.';
      default:
        return 'Error: ${error.message} (Code: ${error.code})';
    }
  }

  Widget _buildActionButtons(BuildContext context) {
    if (_currentResult.status == PurchaseStatus.error ||
        _currentResult.status == PurchaseStatus.canceled) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PrimaryButton(
            text: 'Try Again',
            onPressed: () {
              PlanService.stopHeartbeat();
              Navigator.pop(context);
            },
          ),
          const SizedBox(height: 12),
          TextButton(
            onPressed: () {
              PlanService.stopHeartbeat();
              Navigator.pop(context);
            },
            child: Text(
              'Back to Plans',
              style: AppTextStyles.button.copyWith(color: AppColors.textMuted),
            ),
          ),
        ],
      );
    }

    return PrimaryButton(
      text: _currentResult.isAcknowledged ? 'Start Listing' : 'Got it',
      onPressed: () {
        PlanService.stopHeartbeat();
        Navigator.pop(context);
      },
    );
  }
}
