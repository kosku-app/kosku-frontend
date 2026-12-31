import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:kosku_app/providers/auth_provider.dart';
import 'package:kosku_app/views/screens/home_screen.dart';
import 'package:kosku_app/views/screens/login_screen.dart';
import 'package:provider/provider.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  late final AnimationController _mainController;
  late final AnimationController _floatController;

  late final Animation<double> _walletScale;
  late final Animation<double> _walletFlip;
  late final Animation<double> _taglineOpacity;
  late final Animation<Offset> _taglineSlide;
  late final Animation<double> _progress;

  static const String _appName = 'Budgetin';

  @override
  void initState() {
    super.initState();

    // Animasi utama splash screen (2.6 detik)
    _mainController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2600),
    );

    // Animasi mengambang & goyang halus untuk dompet + koin Rp
    _floatController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat(reverse: true);

    _walletScale = CurvedAnimation(
      parent: _mainController,
      curve: const Interval(0.0, 0.28, curve: Curves.easeOutBack),
    );

    // Flip 3D horizontal seperti video KasKu
    _walletFlip = Tween<double>(begin: 0, end: math.pi * 2).animate(
      CurvedAnimation(
        parent: _mainController,
        curve: const Interval(0.12, 0.48, curve: Curves.easeInOutCubic),
      ),
    );

    _taglineOpacity = CurvedAnimation(
      parent: _mainController,
      curve: const Interval(0.55, 0.80, curve: Curves.easeOut),
    );

    _taglineSlide =
        Tween<Offset>(begin: const Offset(0, 0.35), end: Offset.zero).animate(
          CurvedAnimation(
            parent: _mainController,
            curve: const Interval(0.55, 0.82, curve: Curves.easeOutCubic),
          ),
        );

    _progress = CurvedAnimation(
      parent: _mainController,
      curve: const Interval(0.15, 0.96, curve: Curves.easeInOut),
    );

    _mainController.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        _goToNextScreen();
      }
    });

    _mainController.forward();
  }

  Future<void> _goToNextScreen() async {
    await Future.delayed(const Duration(milliseconds: 250));
    if (!mounted) return;

    final authProvider = context.read<AuthProvider>();
    while (authProvider.isLoading) {
      await Future.delayed(const Duration(milliseconds: 50));
      if (!mounted) return;
    }

    final isLoggedIn = authProvider.isLoggedIn;
    final Widget nextPage = isLoggedIn
        ? const HomeScreen()
        : const LoginScreen();

    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 300),
        pageBuilder: (_, _, _) => nextPage,
        transitionsBuilder: (_, animation, _, child) {
          return FadeTransition(
            opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
            child: child,
          );
        },
      ),
    );
  }

  @override
  void dispose() {
    _mainController.dispose();
    _floatController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    // Latar pastel yang otomatis menyesuaikan tema aktif (oranye / warna pilihan)
    final bgColor = isDark
        ? colorScheme.surface
        : Color.lerp(colorScheme.primary, Colors.white, 0.88)!;

    return Scaffold(
      backgroundColor: bgColor,
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Logo dompet bergerak (flip 3D + goyang + koin Rp memantul)
                AnimatedBuilder(
                  animation: Listenable.merge([
                    _mainController,
                    _floatController,
                  ]),
                  builder: (context, _) {
                    final floatOffset =
                        math.sin(_floatController.value * math.pi) * 6;
                    final gentleTilt =
                        math.sin(_floatController.value * math.pi) * 0.045;

                    return Transform.scale(
                      scale: _walletScale.value,
                      child: Transform(
                        alignment: Alignment.center,
                        transform: Matrix4.identity()
                          ..setEntry(3, 2, 0.0014)
                          ..rotateY(_walletFlip.value)
                          ..rotateZ(gentleTilt),
                        child: _AnimatedWalletBadge(
                          primaryColor: colorScheme.primary,
                          surfaceColor: isDark
                              ? colorScheme.surfaceContainerHigh
                              : Colors.white,
                          coinBob: floatOffset,
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 28),

                // Judul "Budgetin" muncul huruf demi huruf (staggered)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: List.generate(_appName.length, (index) {
                    final start = 0.28 + (index * 0.06);
                    final end = (start + 0.18).clamp(0.0, 1.0);
                    final letterAnim = CurvedAnimation(
                      parent: _mainController,
                      curve: Interval(start, end, curve: Curves.easeOutBack),
                    );

                    return AnimatedBuilder(
                      animation: letterAnim,
                      builder: (context, child) {
                        return Opacity(
                          opacity: letterAnim.value.clamp(0.0, 1.0),
                          child: Transform.translate(
                            offset: Offset(0, 18 * (1 - letterAnim.value)),
                            child: child,
                          ),
                        );
                      },
                      child: Text(
                        _appName[index],
                        style: theme.textTheme.headlineLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.5,
                          color: colorScheme.onSurface,
                        ),
                      ),
                    );
                  }),
                ),
                const SizedBox(height: 6),

                // Subjudul fade + slide
                FadeTransition(
                  opacity: _taglineOpacity,
                  child: SlideTransition(
                    position: _taglineSlide,
                    child: Text(
                      'Atur uang kos, tanpa ribet.',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colorScheme.onSurface.withValues(alpha: 0.65),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 36),

                // Progress bar tipis yang terisi kiri ke kanan
                AnimatedBuilder(
                  animation: _progress,
                  builder: (context, _) {
                    return Container(
                      width: 170,
                      height: 8,
                      padding: const EdgeInsets.all(1.5),
                      decoration: BoxDecoration(
                        color: isDark
                            ? colorScheme.surfaceContainerHighest
                            : Colors.white.withValues(alpha: 0.9),
                        borderRadius: BorderRadius.circular(99),
                        border: Border.all(
                          color: colorScheme.primary.withValues(alpha: 0.35),
                          width: 1.2,
                        ),
                      ),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: FractionallySizedBox(
                          widthFactor: _progress.value.clamp(0.04, 1.0),
                          child: Container(
                            decoration: BoxDecoration(
                              color: colorScheme.primary,
                              borderRadius: BorderRadius.circular(99),
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AnimatedWalletBadge extends StatelessWidget {
  final Color primaryColor;
  final Color surfaceColor;
  final double coinBob;

  const _AnimatedWalletBadge({
    required this.primaryColor,
    required this.surfaceColor,
    required this.coinBob,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 118,
      height: 118,
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(32),
        border: Border.all(
          color: primaryColor.withValues(alpha: 0.25),
          width: 2,
        ),
        boxShadow: [
          BoxShadow(
            color: primaryColor.withValues(alpha: 0.22),
            blurRadius: 28,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Koin "Rp" kecil yang memantul naik-turun di atas dompet
          Positioned(
            top: 16 - coinBob * 0.7,
            right: 20,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 5),
              decoration: BoxDecoration(
                color: const Color(0xFFF59E0B),
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFFF59E0B).withValues(alpha: 0.4),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: const Text(
                'Rp',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
          // Ikon dompet utama (bisa diganti Image.asset kalau punya gambar sendiri)
          Padding(
            padding: const EdgeInsets.only(top: 10, right: 6),
            child: Icon(
              Icons.account_balance_wallet_rounded,
              size: 62,
              color: primaryColor,
            ),
          ),
        ],
      ),
    );
  }
}
