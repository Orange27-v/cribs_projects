import 'package:cribs_agents/core/constants/app_colors.dart';
import 'package:cribs_agents/core/constants/app_dimens.dart';
import 'package:cribs_agents/core/constants/app_text_styles.dart';
import 'package:cribs_agents/screens/plans/payment_result_screens.dart';
import 'package:cribs_agents/services/wallet_service.dart';
import 'package:cribs_agents/widgets/app_header_bar.dart';
import 'package:cribs_agents/widgets/widgets.dart';
import 'package:feather_icons/feather_icons.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:webview_flutter/webview_flutter.dart';

class DepositPaymentWebViewScreen extends StatefulWidget {
  final String authorizationUrl;
  final String reference;
  final double? amount;
  final double? netCredit;
  final WalletService? walletService;

  const DepositPaymentWebViewScreen({
    super.key,
    required this.authorizationUrl,
    required this.reference,
    this.amount,
    this.netCredit,
    this.walletService,
  });

  @override
  State<DepositPaymentWebViewScreen> createState() =>
      _DepositPaymentWebViewScreenState();
}

class _DepositPaymentWebViewScreenState
    extends State<DepositPaymentWebViewScreen> {
  WebViewController? _controller;
  late final WalletService _walletService;
  bool _isInitialLoad = true;
  bool _hasLoadError = false;
  bool _isVerifying = false;
  int _progress = 0;
  Uri? _checkoutUri;

  @override
  void initState() {
    super.initState();
    _walletService = widget.walletService ?? WalletService();
    _checkoutUri = Uri.tryParse(widget.authorizationUrl.trim());
    if (_checkoutUri == null || !_checkoutUri!.hasScheme) {
      _isInitialLoad = false;
      _hasLoadError = true;
      return;
    }

    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(AppColors.surface)
      ..setNavigationDelegate(
        NavigationDelegate(
          onProgress: (int progress) {
            if (mounted) setState(() => _progress = progress);
          },
          onPageStarted: (String url) {
            debugPrint('WebView Page Started: $url');
            if (mounted) {
              setState(() => _hasLoadError = false);
            }
          },
          onPageFinished: (String url) {
            debugPrint('WebView Page Finished: $url');
            if (mounted) {
              setState(() {
                _isInitialLoad = false;
                _progress = 100;
              });
            }
          },
          onWebResourceError: (WebResourceError error) {
            debugPrint('WebView Error: ${error.description}');
            if (mounted && (error.isForMainFrame ?? true)) {
              setState(() {
                _isInitialLoad = false;
                _hasLoadError = true;
              });
            }
          },
          onNavigationRequest: (NavigationRequest request) {
            debugPrint('WebView Navigation Request: ${request.url}');
            if (_isCompletionUrl(request.url)) {
              _verifyPaymentAndNavigate();
              return NavigationDecision.prevent;
            }
            return NavigationDecision.navigate;
          },
        ),
      )
      ..loadRequest(_checkoutUri!);
  }

  void _reloadCheckout() {
    final uri = _checkoutUri;
    if (uri == null || _controller == null) {
      Navigator.of(context).pop(false);
      return;
    }
    setState(() {
      _hasLoadError = false;
      _isInitialLoad = true;
      _progress = 0;
    });
    _controller!.loadRequest(uri);
  }

  /// Match explicit Paystack callback/close endpoints without false-triggering on 3DS URLs.
  bool _isCompletionUrl(String rawUrl) {
    final uri = Uri.tryParse(rawUrl);
    if (uri == null) return false;
    final host = uri.host.toLowerCase();
    final path = uri.path.toLowerCase();
    final query = uri.queryParameters;

    if (host.contains('standard.paystack.co') && path.contains('/close')) {
      return true;
    }

    final txRef = (query['trxref'] ?? query['reference'] ?? '').toLowerCase();
    final expectedRef = widget.reference.toLowerCase();
    if (txRef.isNotEmpty && (expectedRef.isEmpty || txRef == expectedRef)) {
      return true;
    }

    return query['status']?.toLowerCase() == 'success';
  }

  Future<void> _verifyPaymentAndNavigate() async {
    if (_isVerifying) return;

    setState(() => _isVerifying = true);

    try {
      debugPrint('Verifying deposit with backend: ${widget.reference}');
      final result = await _walletService.verifyDeposit(widget.reference);

      if (!mounted) return;

      if (result['success'] == true) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) => DepositSuccessScreen(
              amount: widget.amount,
              netCredit: widget.netCredit,
              reference: widget.reference,
            ),
          ),
        );
      } else {
        throw Exception(result['message'] ?? 'Verification failed');
      }
    } catch (e) {
      debugPrint('Payment verification failed: $e');

      if (!mounted) return;

      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => PaymentFailureScreen(
            onRetry: () => Navigator.of(context).pop(false),
          ),
        ),
      );
    }
  }

  Future<void> _handleClose() async {
    if (_isVerifying) return;

    final action = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDimens.radiusLarge),
        ),
        title: Text('Leave Checkout?', style: AppTextStyles.h3),
        content: Text(
          'If you already completed payment, tap Verify Payment. Otherwise you can cancel and return.',
          style: AppTextStyles.bodyMedium,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, 'cancel'),
            child: Text(
              'Cancel Deposit',
              style: AppTextStyles.bodyMedium.copyWith(
                color: AppColors.danger,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, 'stay'),
            child: Text(
              'Keep Paying',
              style: AppTextStyles.bodyMedium.copyWith(
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, 'verify'),
            child: Text(
              'Verify Payment',
              style: AppTextStyles.bodyMedium.copyWith(
                color: AppColors.primary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );

    if (!mounted) return;
    if (action == 'verify') {
      await _verifyPaymentAndNavigate();
    } else if (action == 'cancel') {
      Navigator.of(context).pop(false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          _handleClose();
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.surface,
        appBar: AppHeaderBar(
          title: 'Complete Deposit',
          leadingIcon: FeatherIcons.x,
          onBack: _handleClose,
        ),
        body: Stack(
          children: [
            if (_controller != null && !_hasLoadError)
              WebViewWidget(controller: _controller!),
            if (_hasLoadError)
              Center(
                child: Padding(
                  padding: const EdgeInsets.all(24.0),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        FeatherIcons.wifiOff,
                        size: 44,
                        color: AppColors.danger,
                      ),
                      const SizedBox(height: 14),
                      Text(
                        'Unable to Load Checkout',
                        style: AppTextStyles.h3,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Check your connection and retry, or close to return.',
                        style: AppTextStyles.bodyMedium,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 20),
                      PrimaryButton(
                        text: 'Retry',
                        onPressed: _reloadCheckout,
                      ),
                    ],
                  ),
                ),
              ),
            if (!_hasLoadError && _progress < 100 && !_isVerifying)
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: LinearProgressIndicator(
                  value: _progress > 0 ? _progress / 100.0 : null,
                  minHeight: 2.5,
                  backgroundColor: AppColors.border,
                  valueColor:
                      const AlwaysStoppedAnimation<Color>(AppColors.primary),
                ),
              ),
            if (_isInitialLoad || _isVerifying)
              Container(
                color: AppColors.surface.withValues(alpha: 0.9),
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const CustomLoadingIndicator(
                        size: 40,
                        color: AppColors.primary,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        _isVerifying
                            ? 'Verifying Deposit...'
                            : 'Opening Secure Checkout...',
                        style: AppTextStyles.bodyLarge.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class DepositSuccessScreen extends StatelessWidget {
  final double? amount;
  final double? netCredit;
  final String? reference;

  const DepositSuccessScreen({
    super.key,
    this.amount,
    this.netCredit,
    this.reference,
  });

  @override
  Widget build(BuildContext context) {
    final credited = netCredit ?? amount;
    final formattedCredit = credited != null && credited > 0
        ? NumberFormat.currency(
            locale: 'en_NG',
            symbol: '₦',
            decimalDigits: 2,
          ).format(credited)
        : null;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          Navigator.of(context).pop(true);
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.all(22),
                  decoration: const BoxDecoration(
                    color: AppColors.successLight,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    FeatherIcons.checkCircle,
                    size: 56,
                    color: AppColors.success,
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  'Deposit Successful!',
                  style: AppTextStyles.h2.copyWith(fontSize: 22),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                Text(
                  formattedCredit != null
                      ? '$formattedCredit has been credited to your wallet.'
                      : 'Your wallet has been funded successfully.',
                  style: AppTextStyles.bodyLarge,
                  textAlign: TextAlign.center,
                ),
                if (reference != null && reference!.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(AppDimens.radiusPill),
                      border: Border.all(
                        color: AppColors.border,
                        width: AppDimens.borderWidth,
                      ),
                    ),
                    child: Text(
                      'Ref: $reference',
                      style: AppTextStyles.caption,
                    ),
                  ),
                ],
                const SizedBox(height: 36),
                PrimaryButton(
                  text: 'Done',
                  onPressed: () => Navigator.of(context).pop(true),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
