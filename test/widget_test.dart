import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:strativa/config/app_config.dart';
import 'package:strativa/widgets/status_view.dart';

void main() {
  group('AppConfig.shouldOpenExternally', () {
    test('keeps Strativa CRM URLs inside the WebView', () {
      expect(
        AppConfig.shouldOpenExternally(
          Uri.parse('https://strativa-solutions.vercel.app/'),
        ),
        isFalse,
      );
      expect(
        AppConfig.shouldOpenExternally(
          Uri.parse('https://strativa-solutions.vercel.app/login'),
        ),
        isFalse,
      );
      expect(
        AppConfig.shouldOpenExternally(
          Uri.parse('https://strativa-solutions.vercel.app/hr360/user/dashboard'),
        ),
        isFalse,
      );
    });

    test('keeps internal browser schemes inside the WebView', () {
      expect(
        AppConfig.shouldOpenExternally(Uri.parse('about:blank')),
        isFalse,
      );
      expect(
        AppConfig.shouldOpenExternally(
          Uri.parse('blob:https://strativa-solutions.vercel.app/abc-123'),
        ),
        isFalse,
      );
    });

    test('opens tel, mailto, WhatsApp, social, and third-party URLs externally',
        () {
      expect(
        AppConfig.shouldOpenExternally(Uri.parse('tel:+923482237240')),
        isTrue,
      );
      expect(
        AppConfig.shouldOpenExternally(
          Uri.parse('mailto:apexionspace@gmail.com'),
        ),
        isTrue,
      );
      expect(
        AppConfig.shouldOpenExternally(
          Uri.parse('https://wa.me/923482237240'),
        ),
        isTrue,
      );
      expect(
        AppConfig.shouldOpenExternally(
          Uri.parse('https://checkout.stripe.com/c/pay/cs_test_123'),
        ),
        isTrue,
      );
      expect(
        AppConfig.shouldOpenExternally(
          Uri.parse('https://apexionltd.vercel.app/'),
        ),
        isTrue,
      );
    });
  });

  testWidgets('StatusView renders message and triggers retry callback', (
    WidgetTester tester,
  ) async {
    var retried = false;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatusView(
            icon: Icons.wifi_off_rounded,
            title: 'No Internet Connection',
            message: 'Please reconnect to continue.',
            onRetry: () => retried = true,
          ),
        ),
      ),
    );

    expect(find.text('No Internet Connection'), findsOneWidget);
    expect(find.text('Please reconnect to continue.'), findsOneWidget);

    await tester.tap(find.text('Try Again'));
    await tester.pump();

    expect(retried, isTrue);
  });
}
