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

  @override
  State<PaymentWebViewScreen> createState() => _PaymentWebViewScreenState();
}

class _PaymentWebViewScreenState extends State<PaymentWebViewScreen> {
  late final WebViewController _controller;
  Timer? _closeDelayTimer;
  bool _isLoading = true;
  bool _paymentDetected = false;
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
      ..loadRequest(Uri.parse(widget.authorizationUrl));
  }

  void _injectPageHandlers() {
    _controller.runJavaScript('''
      (function() {
        if (window.flutterPaymentHandlerInstalled) return;
        window.flutterPaymentHandlerInstalled = true;

        document.addEventListener('click', function(e) {
          var target = e.target && e.target.closest ? e.target.closest('button, a') : e.target;
          if (!target) return;
          var text = (target.textContent || '').trim().toLowerCase();
          if (text === 'cancel' || text === 'cancel payment' || text === 'close checkout') {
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
    if (_paymentDetected) return;

    final uri = Uri.tryParse(url);
    if (uri == null) return;
    final queryParams = uri.queryParameters;
    final lowerUrl = url.toLowerCase();

    final statusParam = (queryParams['status'] ?? '').toLowerCase();
    if (statusParam == 'cancelled' ||
        statusParam == 'failed' ||
        statusParam == 'abandoned' ||
        lowerUrl.contains('cancel')) {
      return;
    }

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
    if (_paymentDetected) return;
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
    _closeDelayTimer?.cancel();
    if (!_paymentDetected) {
      widget.onCancel();
    }
    setState(() => _canPop = true);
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
            WebViewWidget(controller: _controller),
            if (_isLoading) const Center(child: CustomLoadingIndicator()),
          ],
        ),
      ),
    );
  }
}
