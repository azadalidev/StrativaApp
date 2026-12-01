package com.strativa.app

import android.app.DownloadManager
import android.content.Context
import android.net.Uri
import android.os.Environment
import android.webkit.CookieManager
import android.webkit.URLUtil
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    companion object {
        private const val DOWNLOAD_CHANNEL = "com.strativa.app/downloads"
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, DOWNLOAD_CHANNEL)
            .setMethodCallHandler { call, result ->
                if (call.method == "enqueueDownload") {
                    val url = call.argument<String>("url")
                    val userAgent = call.argument<String>("userAgent")
                    val contentDisposition = call.argument<String>("contentDisposition")
                    val mimeType = call.argument<String>("mimeType")
                    val suggestedFilename = call.argument<String>("suggestedFilename")

                    if (url.isNullOrBlank()) {
                        result.error("INVALID_URL", "Download URL is empty.", null)
                        return@setMethodCallHandler
                    }

                    try {
                        val fileName = suggestedFilename?.takeIf { it.isNotBlank() }
                            ?: URLUtil.guessFileName(url, contentDisposition, mimeType)

                        val request = DownloadManager.Request(Uri.parse(url)).apply {
                            setTitle(fileName)
                            setDescription("Downloading from Strativa")
                            setNotificationVisibility(
                                DownloadManager.Request.VISIBILITY_VISIBLE_NOTIFY_COMPLETED
                            )
                            setDestinationInExternalPublicDir(
                                Environment.DIRECTORY_DOWNLOADS,
                                fileName
                            )
                            if (!mimeType.isNullOrBlank()) {
                                setMimeType(mimeType)
                            }
                            if (!userAgent.isNullOrBlank()) {
                                addRequestHeader("User-Agent", userAgent)
                            }
                            val cookies = CookieManager.getInstance().getCookie(url)
                            if (!cookies.isNullOrBlank()) {
                                addRequestHeader("Cookie", cookies)
                            }
                        }

                        val downloadManager =
                            getSystemService(Context.DOWNLOAD_SERVICE) as DownloadManager
                        downloadManager.enqueue(request)
                        result.success(fileName)
                    } catch (e: Exception) {
                        result.error("DOWNLOAD_FAILED", e.localizedMessage, null)
                    }
                } else {
                    result.notImplemented()
                }
            }
    }
}
