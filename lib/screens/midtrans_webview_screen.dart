import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../constants/colors.dart';
import '../services/language_service.dart';

/// Menampilkan halaman pembayaran Midtrans Snap di dalam aplikasi.
///
/// Screen ini menutup dirinya sendiri (pop dengan `true`) ketika URL
/// mengarah ke halaman finish Midtrans / callback finish backend, sehingga
/// layar pembayaran bisa langsung mengecek status transaksi.
class MidtransWebViewScreen extends StatefulWidget {
  const MidtransWebViewScreen({super.key, required this.url});

  final String url;

  @override
  State<MidtransWebViewScreen> createState() => _MidtransWebViewScreenState();
}

class _MidtransWebViewScreenState extends State<MidtransWebViewScreen> {
  late final WebViewController _controller;
  bool _finished = false;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(Colors.white)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageStarted: (url) {
            if (mounted) setState(() => _loading = true);
            _maybeFinish(url);
          },
          onPageFinished: (_) {
            if (mounted) setState(() => _loading = false);
          },
          onWebResourceError: (error) {
            if (mounted) setState(() => _loading = false);
            if (error.isForMainFrame ?? true) {
              _showError(
                '${LanguageService.text('Gagal memuat halaman pembayaran', 'Failed to load payment page')}: ${error.description}',
              );
            }
          },
          onNavigationRequest: (request) {
            if (_isFinishUrl(request.url)) {
              _finish();
              return NavigationDecision.prevent;
            }
            return NavigationDecision.navigate;
          },
        ),
      )
      ..loadRequest(Uri.parse(widget.url));
  }

  bool _isFinishUrl(String url) {
    final lower = url.toLowerCase();
    return lower.contains('/finish') ||
        lower.contains('status_code=') ||
        lower.contains('/payment/result') ||
        lower.contains('transaction_status=');
  }

  void _maybeFinish(String url) {
    if (_isFinishUrl(url)) _finish();
  }

  void _finish() {
    if (_finished) return;
    _finished = true;
    if (mounted) Navigator.of(context).pop(true);
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: LanguageService.instance,
      builder: (context, _) {
        return Scaffold(
          backgroundColor: Colors.white,
          appBar: AppBar(
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
            title: Text(
              LanguageService.text('Pembayaran', 'Payment'),
              style: const TextStyle(
                fontFamily: 'Poppins',
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          body: Column(
            children: [
              if (_loading) const LinearProgressIndicator(minHeight: 2),
              Expanded(
                child: WebViewWidget(controller: _controller),
              ),
            ],
          ),
        );
      },
    );
  }
}
