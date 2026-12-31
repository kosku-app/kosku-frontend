import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:kosku_app/config/supabase_config.dart';
import 'package:kosku_app/core/theme/app_theme.dart';
import 'package:kosku_app/providers/auth_provider.dart';
import 'package:kosku_app/providers/theme_provider.dart';
import 'package:kosku_app/providers/transaction_provider.dart';
import 'package:kosku_app/views/screens/splash_screen.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(
    url: SupabaseConfig.url,
    publishableKey: SupabaseConfig.publishableKey,
  );
  await initializeDateFormatting('id_ID', null);

  final themeProvider = ThemeProvider();
  await themeProvider.loadTheme();

  final authProvider = AuthProvider();
  final sessionLoad = authProvider.loadSession();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: themeProvider),
        ChangeNotifierProvider.value(value: authProvider),
        ChangeNotifierProvider(create: (_) => TransactionProvider()),
      ],
      child: const BudgetinApp(),
    ),
  );
  await sessionLoad;
}

class BudgetinApp extends StatelessWidget {
  const BudgetinApp({super.key});

  @override
  Widget build(BuildContext context) {
    final themeProvider = context.watch<ThemeProvider>();

    return MaterialApp(
      title: 'Budgetin',
      debugShowCheckedModeBanner: false,
      themeMode: themeProvider.themeMode,
      theme: AppTheme.light(themeProvider.seedColor),
      darkTheme: AppTheme.dark(themeProvider.seedColor),
      // Setelah LoginScreen selesai, ganti jadi pengecekan authProvider.isLoggedIn
      home: const SplashScreen(),
    );
  }
}
