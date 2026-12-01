import 'package:flutter/material.dart';

/// Central configuration for the Strativa mobile WebView wrapper.
class AppConfig {
  AppConfig._();

  static const String appName = 'Strativa';

  /// Primary URL loaded when the app launches.
  /// Change to 'https://strativa-solutions.vercel.app/login' if you want
  /// users to land directly on the corporate sign-in page.
  static const String initialUrl = 'https://strativa-solutions.vercel.app/';

  /// Hosts that remain inside the in-app WebView.
  static const Set<String> allowedInAppHosts = {
    'strativa-solutions.vercel.app',
    'www.strativa-solutions.vercel.app',
  };

  /// URI schemes handled internally by Chromium/WebKit rather than external apps.
  static const Set<String> internalSchemes = {
    'about',
    'blob',
    'data',
    'javascript',
  };

  /// Strativa ERP brand colors (matching site.webmanifest & web UI).
  static const Color primaryBlue = Color(0xFF1D4ED8);
  static const Color darkBackground = Color(0xFF0F172A);
  static const Color darkSurface = Color(0xFF1E293B);
  static const Color subtleText = Color(0xFF94A3B8);

  /// Returns true when [uri] should be handed off to an external app or browser
  /// (e.g. `tel:`, `mailto:`, WhatsApp `wa.me`, social links, or Stripe).
  static bool shouldOpenExternally(Uri uri) {
    final scheme = uri.scheme.toLowerCase();
    if (scheme.isEmpty || internalSchemes.contains(scheme)) {
      return false;
    }

    if (scheme != 'http' && scheme != 'https') {
      return true;
    }

    final host = uri.host.toLowerCase();
    if (host.isEmpty) {
      return false;
    }

    return !allowedInAppHosts.contains(host);
  }
}
