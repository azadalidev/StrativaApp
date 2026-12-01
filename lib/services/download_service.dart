import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

/// Handles file downloads triggered inside the Android WebView (e.g. PDF payslips).
///
/// Delegates to the native Android `DownloadManager` channel in `MainActivity.kt`
/// so session cookies and user-agent headers are preserved, with an external
/// browser fallback if `DownloadManager` rejects the request.
class DownloadService {
  DownloadService._();

  static const MethodChannel _channel = MethodChannel(
    'com.strativa.app/downloads',
  );

  static Future<String?> enqueueDownload({
    required Uri url,
    String? userAgent,
    String? contentDisposition,
    String? mimeType,
    String? suggestedFilename,
  }) async {
    try {
      final fileName = await _channel.invokeMethod<String>(
        'enqueueDownload',
        <String, dynamic>{
          'url': url.toString(),
          'userAgent': userAgent,
          'contentDisposition': contentDisposition,
          'mimeType': mimeType,
          'suggestedFilename': suggestedFilename,
        },
      );
      if (fileName != null && fileName.isNotEmpty) {
        return fileName;
      }
    } on PlatformException {
      // Fall back to external browser/handler if DownloadManager fails.
    }

    final launched = await launchUrl(
      url,
      mode: LaunchMode.externalApplication,
    );
    return launched ? (suggestedFilename ?? url.pathSegments.lastOrNull) : null;
  }
}
