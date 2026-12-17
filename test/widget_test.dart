import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rohit_property/core/theme/app_theme.dart';
import 'package:rohit_property/core/widgets/brand_logo.dart';
import 'package:rohit_property/core/widgets/common_widgets.dart';
import 'package:rohit_property/features/auth/presentation/login_screen.dart';
import 'package:rohit_property/state/prefs_providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('AppButton shows label and handles tap', (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: AppButton(label: 'WhatsApp Enquiry', icon: Icons.chat_bubble_outline_rounded, onPressed: () => taps++),
        ),
      ),
    );
    expect(find.text('WhatsApp Enquiry'), findsOneWidget);
    await tester.tap(find.text('WhatsApp Enquiry'));
    expect(taps, 1);
  });

  testWidgets('EmptyState shows message and action', (tester) async {
    var tapped = false;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: EmptyState(
            icon: Icons.home_work_outlined,
            title: 'Aata kunhi property nahi',
            message: 'Navi property add zali ki ithe disel.',
            actionLabel: 'Refresh',
            onAction: () => tapped = true,
          ),
        ),
      ),
    );
    expect(find.text('Aata kunhi property nahi'), findsOneWidget);
    await tester.tap(find.text('Refresh'));
    expect(tapped, isTrue);
  });

  testWidgets('BrandWordmark renders brand name', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: const Scaffold(body: Center(child: BrandWordmark())),
      ),
    );
    expect(find.text('ROHIT PROPERTIES', findRichText: true), findsOneWidget);
  });

  testWidgets('Login screen uses mobile OTP only (no email or password fields)', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        child: MaterialApp(theme: AppTheme.light, home: const LoginScreen()),
      ),
    );
    expect(find.text('Mobile OTP Verification'), findsOneWidget);
    expect(find.text('OTP Pathva'), findsOneWidget);
    expect(find.text('Continue with Google'), findsNothing);
    expect(find.text('Sign in with email'), findsNothing);
    expect(find.widgetWithText(TextField, 'Password'), findsNothing);
    expect(find.widgetWithText(TextField, 'Email'), findsNothing);
  });
}
