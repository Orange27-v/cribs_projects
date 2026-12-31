import 'dart:async';

import 'package:cribs_arena/widgets/app_header_bar.dart';
import 'package:cribs_arena/widgets/widgets.dart';
import 'package:feather_icons/feather_icons.dart';
import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

class PaymentWebViewScreen extends StatefulWidget {
  final String authorizationUrl;
  final String reference;
  // Fired immediately when Paystack completion is detected.
  final VoidCallback onPaymentDetected;
  // Fired if user manually cancels before payment succeeds.
  final VoidCallback onCancel;

  const PaymentWebViewScreen({
    super.key,
    required this.authorizationUrl,
    required this.reference,
    required this.onPaymentDetected,
    required this.onCancel,
  });

  /// Returns true when [rawUrl] represents a Paystack cancellation or abandonment redirect.
  static bool isCancelUrl(String rawUrl) {
    final uri = Uri.tryParse(rawUrl);
    if (uri == null) return false;

    final queryParams = uri.queryParameters;
    final statusParam = (queryParams['status'] ?? '').toLowerCase();
    if (statusParam == 'cancelled' ||
        statusParam == 'canceled' ||
        statusParam == 'abandoned' ||
        statusParam == 'failed') {
      return true;
    }

    if ((queryParams['cancel'] ?? '').toLowerCase() == 'true' ||
        (queryParams['cancelled'] ?? '').toLowerCase() == 'true') {
      return true;
    }

    final lowerPath = uri.path.toLowerCase();
    return lowerPath.endsWith('/cancel') || lowerPath.contains('/cancel/');
  }

  @override
  State<PaymentWebViewScreen> createState() => _PaymentWebViewScreenState();
}

class _PaymentWebViewScreenState extends State<PaymentWebViewScreen> {
  WebViewController? _controller;
  Timer? _closeDelayTimer;
  bool _isLoading = true;
  bool _paymentDetected = false;
  bool _isClosing = false;
  bool _canPop = false;

  @override
  void initState() {
    super.initState();
    _initializeWebView();
  }

  @override
  void dispose() {
    _closeDelayTimer?.cancel();
    super.dispose();
  }

  void _initializeWebView() {
    final checkoutUri = Uri.tryParse(widget.authorizationUrl.trim());
    if (checkoutUri == null || !checkoutUri.hasScheme) {
      _isLoading = false;
      return;
    }

    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(Colors.white)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageStarted: _checkPaymentStatus,
          onPageFinished: (String url) {
            if (mounted) setState(() => _isLoading = false);
            _checkPaymentStatus(url);
            _injectPageHandlers();
          },
          onNavigationRequest: (NavigationRequest request) {
            if (!_paymentDetected &&
                PaymentWebViewScreen.isCancelUrl(request.url)) {
              _handleManualClose();
              return NavigationDecision.prevent;
            }
            _checkPaymentStatus(request.url);
            return NavigationDecision.navigate;
          },
        ),
      )
      ..addJavaScriptChannel(
        'FlutterPaymentChannel',
        onMessageReceived: (JavaScriptMessage message) {
          if (message.message == 'PAYMENT_CANCELLED' && !_paymentDetected) {
            _handleManualClose();
          } else if (message.message == 'PAYMENT_SUCCESS' &&
              !_paymentDetected) {
            _handleSuccess();
          }
        },
      )
      ..loadRequest(checkoutUri);
  }

  void _injectPageHandlers() {
    _controller?.runJavaScript('''
      (function() {
        if (window.flutterPaymentHandlerInstalled) return;
        window.flutterPaymentHandlerInstalled = true;

        document.addEventListener('click', function(e) {
          var target = e.target && e.target.closest ? e.target.closest('button, a, [role="button"]') : e.target;
          if (!target) return;
          var text = (target.textContent || '').replace(/\\s+/g, ' ').trim().toLowerCase();
          var aria = (target.getAttribute && target.getAttribute('aria-label') ? target.getAttribute('aria-label') : '').trim().toLowerCase();
          if (text === 'cancel' ||
              text === 'cancel payment' ||
              text === 'close checkout' ||
              aria.indexOf('cancel') !== -1) {
            if (window._flutterPayPollId) clearInterval(window._flutterPayPollId);
            FlutterPaymentChannel.postMessage('PAYMENT_CANCELLED');
          }
        }, true);

        window._flutterPayPollId = setInterval(function() {
          var bodyText = (document.body && document.body.innerText ? document.body.innerText : '').toLowerCase();
          if (bodyText.indexOf('payment successful') !== -1 ||
              bodyText.indexOf('transaction successful') !== -1) {
            clearInterval(window._flutterPayPollId);
            FlutterPaymentChannel.postMessage('PAYMENT_SUCCESS');
          }
        }, 1000);
      })();
    ''');
  }

  void _checkPaymentStatus(String url) {
    if (_paymentDetected || _isClosing) return;

    if (PaymentWebViewScreen.isCancelUrl(url)) {
      _handleManualClose();
      return;
    }

    final uri = Uri.tryParse(url);
    if (uri == null) return;
    final queryParams = uri.queryParameters;
    final statusParam = (queryParams['status'] ?? '').toLowerCase();

    final host = uri.host.toLowerCase();
    final isPaystackHost =
        host.endsWith('paystack.co') || host.endsWith('paystack.com');
    final hasExplicitSuccess = statusParam == 'success';
    final hasCloseEndpoint = isPaystackHost && uri.path.endsWith('/close');
    final hasCallbackReference = !isPaystackHost &&
        (queryParams.containsKey('trxref') ||
            queryParams.containsKey('reference'));

    final detectedRef = queryParams['reference'] ?? queryParams['trxref'];
    final isRefMatch =
        detectedRef == null || detectedRef == widget.reference || url.contains(widget.reference);

    if ((hasExplicitSuccess || hasCloseEndpoint || hasCallbackReference) &&
        isRefMatch) {
      _handleSuccess();
    }
  }

  void _handleSuccess() {
    if (_paymentDetected || _isClosing) return;
    _paymentDetected = true;

    widget.onPaymentDetected();

    _closeDelayTimer?.cancel();
    _closeDelayTimer = Timer(const Duration(seconds: 3), () {
      if (!mounted) return;
      setState(() => _canPop = true);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && Navigator.of(context).canPop()) {
          Navigator.of(context).pop();
        }
      });
    });
  }

  void _handleManualClose() {
    if (_isClosing) return;
    _isClosing = true;
    _closeDelayTimer?.cancel();
    if (!_paymentDetected) {
      widget.onCancel();
    }
    if (mounted) {
      setState(() => _canPop = true);
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && Navigator.of(context).canPop()) {
        Navigator.of(context).pop();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _canPop,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        _handleManualClose();
      },
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: AppHeaderBar(
          title: 'Complete Payment',
          leadingIcon: FeatherIcons.x,
          onBack: _handleManualClose,
        ),
        body: Stack(
          children: [
            if (_controller != null) WebViewWidget(controller: _controller!),
            if (_isLoading) const Center(child: CustomLoadingIndicator()),
          ],
        ),
      ),
    );
  }
}
