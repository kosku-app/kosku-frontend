import 'package:flutter_test/flutter_test.dart';
import 'package:kosku_app/main.dart';
import 'package:kosku_app/providers/theme_provider.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets('KosKu app renders home screen', (WidgetTester tester) async {
    final themeProvider = ThemeProvider();

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: themeProvider,
        child: const KosKuApp(),
      ),
    );

    expect(find.text('Halo, Anak Kos!'), findsOneWidget);
  });
}