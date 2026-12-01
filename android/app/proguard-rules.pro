# Strativa Android WebView R8 / ProGuard keep rules

# Keep MainActivity and its native DownloadManager MethodChannel bridge
-keep class com.strativa.app.MainActivity { *; }

# Keep flutter_inappwebview Android plugin classes & JS interface methods
-keep class com.pichillilorenzo.flutter_inappwebview_android.** { *; }
-keepclassmembers class * {
    @android.webkit.JavascriptInterface <methods>;
}

# Flutter optional Play Core deferred-components classes are unused in this app
-dontwarn com.google.android.play.core.**
-dontwarn com.google.errorprone.annotations.**
-dontwarn javax.annotation.**
