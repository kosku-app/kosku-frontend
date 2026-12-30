import 'package:flutter_test/flutter_test.dart';
import 'package:kosku_app/main.dart';
import 'package:kosku_app/providers/auth_provider.dart';
import 'package:kosku_app/providers/theme_provider.dart';
import 'package:kosku_app/providers/transaction_provider.dart';
import 'package:kosku_app/views/screens/splash_screen.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('Budgetin app renders splash screen', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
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
