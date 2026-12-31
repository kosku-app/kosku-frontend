import 'package:flutter_test/flutter_test.dart';
import 'package:kosku_app/config/supabase_config.dart';
import 'package:kosku_app/main.dart';
import 'package:kosku_app/providers/auth_provider.dart';
import 'package:kosku_app/providers/theme_provider.dart';
import 'package:kosku_app/providers/transaction_provider.dart';
import 'package:kosku_app/views/screens/splash_screen.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await Supabase.initialize(
      url: SupabaseConfig.url,
      publishableKey: SupabaseConfig.publishableKey,
    );
  });

  testWidgets('Budgetin app renders splash screen', (
    WidgetTester tester,
  ) async {
    final themeProvider = ThemeProvider();
    final authProvider = AuthProvider();
    await authProvider.loadSession();

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: themeProvider),
          ChangeNotifierProvider.value(value: authProvider),
          ChangeNotifierProvider(create: (_) => TransactionProvider()),
        ],
        child: const BudgetinApp(),
      ),
    );

    expect(find.byType(SplashScreen), findsOneWidget);
  });
}
