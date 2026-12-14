import 'dart:io';

import 'package:flutter/material.dart';
import 'package:webview_windows/webview_windows.dart';

bool get integratedBrowserSupported => Platform.isWindows;

Widget buildIntegratedBrowser(String url, {Key? key}) =>
    _WindowsWebView(key: key, url: url);

class _WindowsWebView extends StatefulWidget {
  final String url;
  const _WindowsWebView({super.key, required this.url});

  @override
  State<_WindowsWebView> createState() => _WindowsWebViewState();
}

class _WindowsWebViewState extends State<_WindowsWebView> {
  final _controller = WebviewController();
  bool _ready = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    try {
      await _controller.initialize();
      await _controller.setBackgroundColor(const Color(0x00000000));
      await _controller.loadUrl(widget.url);
      if (mounted) setState(() => _ready = true);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.public_off, size: 48),
              const SizedBox(height: 12),
              Text(
                'Impossibile avviare il browser integrato.\n'
                'Assicurati che Microsoft Edge WebView2 sia installato.\n\n$_error',
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }
    if (!_ready) {
      return const Center(child: CircularProgressIndicator());
    }
    return ClipRect(child: Webview(_controller));
  }
}
