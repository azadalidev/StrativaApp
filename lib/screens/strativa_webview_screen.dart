import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:url_launcher/url_launcher.dart';

import '../config/app_config.dart';
import '../services/download_service.dart';
import '../widgets/splash_overlay.dart';
import '../widgets/status_view.dart';

class StrativaWebViewScreen extends StatefulWidget {
  const StrativaWebViewScreen({super.key});

  @override
  State<StrativaWebViewScreen> createState() => _StrativaWebViewScreenState();
}

class _StrativaWebViewScreenState extends State<StrativaWebViewScreen> {
  final GlobalKey _webViewKey = GlobalKey();
  final Connectivity _connectivity = Connectivity();

  InAppWebViewController? _webViewController;
  PullToRefreshController? _pullToRefreshController;
  StreamSubscription<List<ConnectivityResult>>? _connectivitySubscription;
  Timer? _splashFallbackTimer;

  double _progress = 0;
  bool _showSplash = true;
  bool _isOffline = false;
  bool _hasCompletedInitialLoad = false;
  String? _errorMessage;
  DateTime? _lastBackPressedAt;

  late final InAppWebViewSettings _webViewSettings = InAppWebViewSettings(
    javaScriptEnabled: true,
    domStorageEnabled: true,
    databaseEnabled: true,
    thirdPartyCookiesEnabled: true,
    cacheEnabled: true,
    cacheMode: CacheMode.LOAD_DEFAULT,
    useShouldOverrideUrlLoading: true,
    useOnDownloadStart: true,
    supportMultipleWindows: true,
    javaScriptCanOpenWindowsAutomatically: true,
    mediaPlaybackRequiresUserGesture: false,
    useHybridComposition: true,
    builtInZoomControls: false,
    displayZoomControls: false,
    supportZoom: false,
    safeBrowsingEnabled: true,
    transparentBackground: true,
  );

  @override
  void initState() {
    super.initState();
    _initPullToRefresh();
    _initConnectivity();

    // Ensure the initial splash never blocks slow connections indefinitely.
    _splashFallbackTimer = Timer(const Duration(seconds: 6), () {
      if (mounted && _showSplash) {
        setState(() => _showSplash = false);
      }
    });
  }

  void _initPullToRefresh() {
    _pullToRefreshController = PullToRefreshController(
      settings: PullToRefreshSettings(
        color: AppConfig.primaryBlue,
        backgroundColor: Colors.white,
      ),
      onRefresh: () async {
        if (_isOffline) {
          _pullToRefreshController?.endRefreshing();
          return;
        }
        await _webViewController?.reload();
      },
    );
  }

  Future<void> _initConnectivity() async {
    final initialResults = await _connectivity.checkConnectivity();
    _handleConnectivityChange(initialResults, isInitialCheck: true);

    _connectivitySubscription = _connectivity.onConnectivityChanged.listen(
      (results) => _handleConnectivityChange(results),
    );
  }

  void _handleConnectivityChange(
    List<ConnectivityResult> results, {
    bool isInitialCheck = false,
  }) {
    final nowOffline =
        results.isEmpty || results.every((r) => r == ConnectivityResult.none);
    if (!mounted) return;

    final wasOffline = _isOffline;
    setState(() {
      _isOffline = nowOffline;
      if (nowOffline) {
        _showSplash = false;
      }
    });

    if (!isInitialCheck && wasOffline && !nowOffline) {
      _reloadOrLoadInitial();
    }
  }

  Future<void> _reloadOrLoadInitial() async {
    final results = await _connectivity.checkConnectivity();
    final stillOffline =
        results.isEmpty || results.every((r) => r == ConnectivityResult.none);
    if (!mounted) return;

    if (stillOffline) {
      setState(() => _isOffline = true);
      _showSnackBar('Still offline. Please check your internet connection.');
      return;
    }

    setState(() {
      _isOffline = false;
      _errorMessage = null;
    });

    final controller = _webViewController;
    if (controller == null) return;

    final currentUrl = await controller.getUrl();
    if (!_hasCompletedInitialLoad ||
        currentUrl == null ||
        currentUrl.toString().isEmpty ||
        currentUrl.toString() == 'about:blank') {
      await controller.loadUrl(
        urlRequest: URLRequest(url: WebUri(AppConfig.initialUrl)),
      );
    } else {
      await controller.reload();
    }
  }

  Future<void> _loadHome() async {
    setState(() {
      _errorMessage = null;
      _isOffline = false;
    });
    await _webViewController?.loadUrl(
      urlRequest: URLRequest(url: WebUri(AppConfig.initialUrl)),
    );
  }

  Future<void> _launchExternalUrl(Uri uri) async {
    try {
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched && mounted) {
        _showSnackBar('Could not open link: ${uri.scheme.isNotEmpty ? uri.scheme : uri}');
      }
    } catch (_) {
      if (mounted) {
        _showSnackBar('No compatible app found to open this link.');
      }
    }
  }

  Future<void> _handleDownload(DownloadStartRequest request) async {
    final fileName = await DownloadService.enqueueDownload(
      url: request.url,
      userAgent: request.userAgent,
      contentDisposition: request.contentDisposition,
      mimeType: request.mimeType,
      suggestedFilename: request.suggestedFilename,
    );

    if (!mounted) return;
    if (fileName != null && fileName.isNotEmpty) {
      _showSnackBar('Downloading $fileName...');
    } else {
      _showSnackBar('Unable to start download.');
    }
  }

  Future<void> _handleBackNavigation() async {
    if (_webViewController != null && await _webViewController!.canGoBack()) {
      await _webViewController!.goBack();
      return;
    }

    final now = DateTime.now();
    if (_lastBackPressedAt == null ||
        now.difference(_lastBackPressedAt!) > const Duration(seconds: 2)) {
      _lastBackPressedAt = now;
      _showSnackBar('Press back again to exit ${AppConfig.appName}');
      return;
    }

    await SystemNavigator.pop();
  }

  void _showSnackBar(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 2),
        ),
      );
  }

  @override
  void dispose() {
    _splashFallbackTimer?.cancel();
    _connectivitySubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        await _handleBackNavigation();
      },
      child: Scaffold(
        backgroundColor: AppConfig.darkBackground,
        body: SafeArea(
          child: Stack(
            children: [
              InAppWebView(
                key: _webViewKey,
                initialUrlRequest: URLRequest(
                  url: WebUri(AppConfig.initialUrl),
                ),
                initialSettings: _webViewSettings,
                pullToRefreshController: _pullToRefreshController,
                onWebViewCreated: (controller) {
                  _webViewController = controller;
                },
                onLoadStart: (controller, url) {
                  if (!mounted) return;
                  setState(() {
                    _errorMessage = null;
                    _progress = 0.08;
                  });
                },
                onProgressChanged: (controller, progress) {
                  if (progress == 100) {
                    _pullToRefreshController?.endRefreshing();
                  }
                  if (!mounted) return;
                  setState(() {
                    _progress = progress / 100.0;
                  });
                },
                onLoadStop: (controller, url) {
                  _pullToRefreshController?.endRefreshing();
                  if (!mounted) return;
                  setState(() {
                    _hasCompletedInitialLoad = true;
                    _showSplash = false;
                    _progress = 1.0;
                  });
                },
                onReceivedError: (controller, request, error) {
                  _pullToRefreshController?.endRefreshing();
                  if (request.isForMainFrame != true) return;
                  if (error.type == WebResourceErrorType.CANCELLED) return;
                  if (!mounted) return;

                  setState(() {
                    _showSplash = false;
                    _progress = 1.0;
                    _errorMessage = error.description.isNotEmpty
                        ? error.description
                        : 'Unable to load Strativa. Please try again.';
                  });
                },
                onReceivedHttpError: (controller, request, errorResponse) {
                  _pullToRefreshController?.endRefreshing();
                  if (request.isForMainFrame != true) return;
                  final statusCode = errorResponse.statusCode ?? 0;
                  if (statusCode < 500) return;
                  if (!mounted) return;

                  setState(() {
                    _showSplash = false;
                    _progress = 1.0;
                    _errorMessage =
                        'Server returned an unexpected error (HTTP $statusCode).';
                  });
                },
                shouldOverrideUrlLoading: (controller, navigationAction) async {
                  final uri = navigationAction.request.url;
                  if (uri == null) return NavigationActionPolicy.ALLOW;

                  if (AppConfig.shouldOpenExternally(uri)) {
                    await _launchExternalUrl(uri);
                    return NavigationActionPolicy.CANCEL;
                  }

                  return NavigationActionPolicy.ALLOW;
                },
                onCreateWindow: (controller, createWindowAction) async {
                  final uri = createWindowAction.request.url;
                  if (uri != null) {
                    if (AppConfig.shouldOpenExternally(uri)) {
                      await _launchExternalUrl(uri);
                    } else {
                      await controller.loadUrl(
                        urlRequest: createWindowAction.request,
                      );
                    }
                  }
                  return false;
                },
                onDownloadStarting: (controller, downloadStartRequest) async {
                  await _handleDownload(downloadStartRequest);
                  return null;
                },
              ),
              if (_progress > 0 && _progress < 1.0 && !_showSplash && !_isOffline)
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: LinearProgressIndicator(
                    value: _progress,
                    minHeight: 3,
                    backgroundColor: Colors.transparent,
                    valueColor: const AlwaysStoppedAnimation<Color>(
                      AppConfig.primaryBlue,
                    ),
                  ),
                ),
              if (_isOffline)
                StatusView(
                  icon: Icons.wifi_off_rounded,
                  title: 'No Internet Connection',
                  message:
                      'Connect to Wi-Fi or mobile data to access your Strativa workspace. The page will reload automatically once you are back online.',
                  onRetry: _reloadOrLoadInitial,
                )
              else if (_errorMessage != null)
                StatusView(
                  icon: Icons.cloud_off_rounded,
                  title: 'Unable to Load Page',
                  message: _errorMessage!,
                  onRetry: _reloadOrLoadInitial,
                  onGoHome: _loadHome,
                ),
              SplashOverlay(visible: _showSplash),
            ],
          ),
        ),
      ),
    );
  }
}
