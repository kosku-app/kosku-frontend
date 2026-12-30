import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:kosku_app/providers/auth_provider.dart';
import 'package:kosku_app/views/screens/home_screen.dart';
import 'package:kosku_app/views/screens/register_screen.dart';
import 'package:provider/provider.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with TickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _stackKey = GlobalKey();
  final _loginButtonKey = GlobalKey();

  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();

  late final AnimationController _entranceController;
  late final AnimationController _shakeController;
  late final AnimationController _revealController;

  bool _obscurePassword = true;
  bool _introOverlayVisible = true;
  bool _isRevealing = false;
  String? _errorMessage;

  Offset _revealOrigin = Offset.zero;
  double _revealMaxRadius = 0;

  Future<void> _openRegister() async {
    if (context.read<AuthProvider>().isLoading || _isRevealing) return;

    final username = await Navigator.of(context)
        .push<String>(buildRegisterRoute());
    if (!mounted || username == null) return;

    setState(() {
      _usernameController.text = username;
      _passwordController.clear();
      _errorMessage = null;
    });

    final colorScheme = Theme.of(context).colorScheme;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: colorScheme.primary,
          content: Text(
            'Akun "$username" berhasil dibuat. Silakan masuk.',
            style: TextStyle(color: colorScheme.onPrimary),
          ),
        ),
      );
  }

  @override
  void initState() {
    super.initState();

    // Animasi sapuan putih melengkung dari bawah + form muncul berurutan
    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1250),
    );

    _entranceController.addStatusListener((status) {
      if (status == AnimationStatus.completed && mounted) {
        setState(() => _introOverlayVisible = false);
      }
    });

    _shakeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    );

    // Animasi lingkaran membesar dari tombol Masuk sampai penuh satu layar
    _revealController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 480),
    );

    // Tahan sebentar di layar warna penuh lalu sapu naik ke atas
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Future.delayed(const Duration(milliseconds: 120), () {
        if (mounted) _entranceController.forward();
      });
    });
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    _entranceController.dispose();
    _shakeController.dispose();
    _revealController.dispose();
    super.dispose();
  }

  Future<void> _handleLogin() async {
    final auth = context.read<AuthProvider>();
    if (auth.isLoading || _isRevealing) return;

    FocusScope.of(context).unfocus();

    if (!_formKey.currentState!.validate()) {
      _shakeController.forward(from: 0);
      return;
    }

    setState(() => _errorMessage = null);

    final error = await auth.login(
      username: _usernameController.text,
      password: _passwordController.text,
    );

    if (!mounted) return;

    if (error != null) {
      setState(() => _errorMessage = error);
      _shakeController.forward(from: 0);
      return;
    }

    // Ambil posisi tengah tombol Masuk untuk pusat lingkaran membesar
    final stackBox = _stackKey.currentContext?.findRenderObject() as RenderBox?;
    final buttonBox =
        _loginButtonKey.currentContext?.findRenderObject() as RenderBox?;

    if (stackBox != null) {
      final screenSize = stackBox.size;
      final origin = buttonBox != null
          ? buttonBox.localToGlobal(
              buttonBox.size.center(Offset.zero),
              ancestor: stackBox,
            )
          : Offset(screenSize.width / 2, screenSize.height * 0.65);

      final dx = math.max(origin.dx, screenSize.width - origin.dx);
      final dy = math.max(origin.dy, screenSize.height - origin.dy);

      _revealOrigin = origin;
      _revealMaxRadius = math.sqrt(dx * dx + dy * dy);
    }

    setState(() => _isRevealing = true);
    await _revealController.forward(from: 0);
    await Future.delayed(const Duration(milliseconds: 110));
    if (!mounted) return;

    final solidColor = Theme.of(context).colorScheme.primary;

    // Pindah ke HomeScreen dengan tirai warna solid terangkat ke atas
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 520),
        pageBuilder: (_, _, _) => const HomeScreen(),
        transitionsBuilder: (_, animation, _, child) {
          final curtainSlide =
              Tween<Offset>(
                begin: Offset.zero,
                end: const Offset(0, -1),
              ).animate(
                CurvedAnimation(
                  parent: animation,
                  curve: Curves.easeInOutCubic,
                ),
              );

          final homeFade = CurvedAnimation(
            parent: animation,
            curve: const Interval(0.0, 0.55, curve: Curves.easeOut),
          );

          final homeSlide =
              Tween<Offset>(
                begin: const Offset(0, 0.05),
                end: Offset.zero,
              ).animate(
                CurvedAnimation(parent: animation, curve: Curves.easeOutCubic),
              );

          return Stack(
            children: [
              FadeTransition(
                opacity: homeFade,
                child: SlideTransition(position: homeSlide, child: child),
              ),
              IgnorePointer(
                child: SlideTransition(
                  position: curtainSlide,
                  child: ColoredBox(
                    color: solidColor,
                    child: const SizedBox.expand(),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _staggerItem({
    required double start,
    required double end,
    required Widget child,
  }) {
    final anim = CurvedAnimation(
      parent: _entranceController,
      curve: Interval(start, end, curve: Curves.easeOutCubic),
    );

    return AnimatedBuilder(
      animation: anim,
      builder: (context, item) {
        return Opacity(
          opacity: anim.value,
          child: Transform.translate(
            offset: Offset(0, 26 * (1 - anim.value)),
            child: item,
          ),
        );
      },
      child: child,
    );
  }

  Widget _buildHeaderContent(ThemeData theme, ColorScheme colorScheme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: colorScheme.onPrimary.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(
                Icons.account_balance_wallet_rounded,
                color: colorScheme.onPrimary,
                size: 26,
              ),
            ),
            const SizedBox(width: 12),
            Text(
              'Budgetin',
              style: theme.textTheme.headlineMedium?.copyWith(
                color: colorScheme.onPrimary,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.6,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Text(
          'Selamat datang kembali!\nMasuk untuk mencatat keuangan kosmu.',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: colorScheme.onPrimary.withValues(alpha: 0.92),
            height: 1.4,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final auth = context.watch<AuthProvider>();
    final isDark = theme.brightness == Brightness.dark;
    final topPadding = MediaQuery.paddingOf(context).top;

    final restingHeaderHeight = topPadding + 194.0;
    final headerStart = colorScheme.primary;
    final headerEnd = Color.lerp(colorScheme.primary, Colors.black, 0.28)!;
    final inputFill = isDark
        ? colorScheme.surfaceContainerHighest
        : colorScheme.primary.withValues(alpha: 0.05);

    final sweepProgress = CurvedAnimation(
      parent: _entranceController,
      curve: const Interval(0.0, 0.62, curve: Curves.easeInOutCubic),
    );

    final headerTextAnim = CurvedAnimation(
      parent: _entranceController,
      curve: const Interval(0.32, 0.72, curve: Curves.easeOutCubic),
    );

    final isBusy = auth.isLoading || _isRevealing;

    return Scaffold(
      backgroundColor: colorScheme.surface,
      body: Stack(
        key: _stackKey,
        children: [
          // Lapisan utama yang tetap bisa di-scroll saat keyboard muncul
          SingleChildScrollView(
            physics: const ClampingScrollPhysics(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Ruang header melengkung (tergambar di overlay saat transisi masuk)
                Visibility(
                  visible: !_introOverlayVisible,
                  maintainSize: true,
                  maintainAnimation: true,
                  maintainState: true,
                  child: SizedBox(
                    height: restingHeaderHeight,
                    width: double.infinity,
                    child: CustomPaint(
                      painter: _SweepingHeaderPainter(
                        progress: 1.0,
                        restingHeight: restingHeaderHeight,
                        startColor: headerStart,
                        endColor: headerEnd,
                      ),
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(
                          28,
                          topPadding + 28,
                          28,
                          0,
                        ),
                        child: _buildHeaderContent(theme, colorScheme),
                      ),
                    ),
                  ),
                ),

                // Area Form Login dengan efek getar halus saat error
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
                  child: AnimatedBuilder(
                    animation: _shakeController,
                    builder: (context, child) {
                      final dx =
                          math.sin(_shakeController.value * math.pi * 4) *
                          10 *
                          (1 - _shakeController.value);
                      return Transform.translate(
                        offset: Offset(dx, 0),
                        child: child,
                      );
                    },
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _staggerItem(
                            start: 0.36,
                            end: 0.70,
                            child: Text(
                              'Masuk',
                              style: theme.textTheme.headlineSmall?.copyWith(
                                fontWeight: FontWeight.w800,
                                color: colorScheme.onSurface,
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),

                          // Banner error (kredensial salah / server error)
                          AnimatedSize(
                            duration: const Duration(milliseconds: 250),
                            curve: Curves.easeOutCubic,
                            child: _errorMessage == null
                                ? const SizedBox.shrink()
                                : Container(
                                    margin: const EdgeInsets.only(bottom: 16),
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: colorScheme.errorContainer,
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                    child: Row(
                                      children: [
                                        Icon(
                                          Icons.error_outline_rounded,
                                          color: colorScheme.error,
                                          size: 20,
                                        ),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: Text(
                                            _errorMessage!,
                                            style: theme.textTheme.bodySmall
                                                ?.copyWith(
                                                  color: colorScheme
                                                      .onErrorContainer,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                          ),

                          // Input Username
                          _staggerItem(
                            start: 0.44,
                            end: 0.78,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Username',
                                  style: theme.textTheme.labelLarge?.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                TextFormField(
                                  controller: _usernameController,
                                  textInputAction: TextInputAction.next,
                                  autocorrect: false,
                                  decoration: InputDecoration(
                                    hintText: 'Masukkan username',
                                    prefixIcon: const Icon(
                                      Icons.person_outline_rounded,
                                    ),
                                    filled: true,
                                    fillColor: inputFill,
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(16),
                                      borderSide: BorderSide.none,
                                    ),
                                    focusedBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(16),
                                      borderSide: BorderSide(
                                        color: colorScheme.primary,
                                        width: 1.8,
                                      ),
                                    ),
                                    errorBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(16),
                                      borderSide: BorderSide(
                                        color: colorScheme.error,
                                        width: 1.5,
                                      ),
                                    ),
                                    focusedErrorBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(16),
                                      borderSide: BorderSide(
                                        color: colorScheme.error,
                                        width: 1.8,
                                      ),
                                    ),
                                  ),
                                  validator: (value) {
                                    final text = value?.trim() ?? '';
                                    if (text.isEmpty) {
                                      return 'Username wajib diisi';
                                    }
                                    if (text.length < 3) {
                                      return 'Username minimal 3 karakter';
                                    }
                                    return null;
                                  },
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 18),

                          // Input Password
                          _staggerItem(
                            start: 0.52,
                            end: 0.86,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Password',
                                  style: theme.textTheme.labelLarge?.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                TextFormField(
                                  controller: _passwordController,
                                  obscureText: _obscurePassword,
                                  textInputAction: TextInputAction.done,
                                  onFieldSubmitted: (_) => _handleLogin(),
                                  decoration: InputDecoration(
                                    hintText: 'Masukkan password',
                                    prefixIcon: const Icon(
                                      Icons.lock_outline_rounded,
                                    ),
                                    suffixIcon: IconButton(
                                      onPressed: () {
                                        setState(() {
                                          _obscurePassword = !_obscurePassword;
                                        });
                                      },
                                      icon: Icon(
                                        _obscurePassword
                                            ? Icons.visibility_off_outlined
                                            : Icons.visibility_outlined,
                                      ),
                                    ),
                                    filled: true,
                                    fillColor: inputFill,
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(16),
                                      borderSide: BorderSide.none,
                                    ),
                                    focusedBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(16),
                                      borderSide: BorderSide(
                                        color: colorScheme.primary,
                                        width: 1.8,
                                      ),
                                    ),
                                    errorBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(16),
                                      borderSide: BorderSide(
                                        color: colorScheme.error,
                                        width: 1.5,
                                      ),
                                    ),
                                    focusedErrorBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(16),
                                      borderSide: BorderSide(
                                        color: colorScheme.error,
                                        width: 1.8,
                                      ),
                                    ),
                                  ),
                                  validator: (value) {
                                    final text = value?.trim() ?? '';
                                    if (text.isEmpty) {
                                      return 'Password wajib diisi';
                                    }
                                    if (text.length < 6) {
                                      return 'Password minimal 6 karakter';
                                    }
                                    return null;
                                  },
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 28),

                          // Tombol Masuk morphing jadi pil 3 titik loading
                          _staggerItem(
                            start: 0.62,
                            end: 0.94,
                            child: LayoutBuilder(
                              builder: (context, constraints) {
                                final targetWidth = isBusy
                                    ? 96.0
                                    : constraints.maxWidth;
                                final targetRadius = isBusy ? 28.0 : 16.0;

                                return Center(
                                  child: Material(
                                    color: Colors.transparent,
                                    child: InkWell(
                                      key: _loginButtonKey,
                                      onTap: _handleLogin,
                                      borderRadius: BorderRadius.circular(
                                        targetRadius,
                                      ),
                                      child: AnimatedContainer(
                                        duration: const Duration(
                                          milliseconds: 300,
                                        ),
                                        curve: Curves.easeInOutCubic,
                                        width: targetWidth,
                                        height: 54,
                                        alignment: Alignment.center,
                                        decoration: BoxDecoration(
                                          color: colorScheme.primary,
                                          borderRadius: BorderRadius.circular(
                                            targetRadius,
                                          ),
                                          boxShadow: [
                                            BoxShadow(
                                              color: colorScheme.primary
                                                  .withValues(alpha: 0.35),
                                              blurRadius: 16,
                                              offset: const Offset(0, 6),
                                            ),
                                          ],
                                        ),
                                        child: AnimatedSwitcher(
                                          duration: const Duration(
                                            milliseconds: 200,
                                          ),
                                          child: isBusy
                                              ? _BouncingDotsLoader(
                                                  color: colorScheme.onPrimary,
                                                  key: ValueKey('loading'),
                                                )
                                              : Text(
                                                  'Masuk',
                                                  key: ValueKey('label'),
                                                  style: TextStyle(
                                                    color:
                                                        colorScheme.onPrimary,
                                                    fontSize: 16,
                                                    fontWeight: FontWeight.w700,
                                                    letterSpacing: 0.3,
                                                  ),
                                                ),
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                          const SizedBox(height: 22),

                          _staggerItem(
                            start: 0.68,
                            end: 0.98,
                            child: Center(
                              child: Wrap(
                                alignment: WrapAlignment.center,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  Text(
                                    'Belum punya akun? ',
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      color: colorScheme.onSurface.withValues(
                                        alpha: 0.72,
                                      ),
                                    ),
                                  ),
                                  InkWell(
                                    borderRadius: BorderRadius.circular(6),
                                    onTap: isBusy ? null : _openRegister,
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 4,
                                        vertical: 2,
                                      ),
                                      child: Text(
                                        'Daftar sekarang',
                                        style: theme.textTheme.bodyMedium
                                            ?.copyWith(
                                              color: colorScheme.primary,
                                              fontWeight: FontWeight.w700,
                                            ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),

                          // Info akun demo sementara
                          _staggerItem(
                            start: 0.72,
                            end: 1.0,
                            child: Center(
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: colorScheme.onSurface.withValues(
                                    alpha: 0.05,
                                  ),
                                  borderRadius: BorderRadius.circular(99),
                                ),
                                child: Text(
                                  'Akun demo: budgetin / budgetin123',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: colorScheme.onSurface.withValues(
                                      alpha: 0.65,
                                    ),
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Tirai sapuan melengkung dari layar penuh naik ke posisi header
          if (_introOverlayVisible)
            Positioned.fill(
              child: IgnorePointer(
                child: AnimatedBuilder(
                  animation: _entranceController,
                  builder: (context, _) {
                    return CustomPaint(
                      painter: _SweepingHeaderPainter(
                        progress: sweepProgress.value,
                        restingHeight: restingHeaderHeight,
                        startColor: headerStart,
                        endColor: headerEnd,
                      ),
                      child: Align(
                        alignment: Alignment.topLeft,
                        child: Padding(
                          padding: EdgeInsets.fromLTRB(
                            28,
                            topPadding + 28,
                            28,
                            0,
                          ),
                          child: Opacity(
                            opacity: headerTextAnim.value,
                            child: Transform.translate(
                              offset: Offset(
                                0,
                                18 * (1 - headerTextAnim.value),
                              ),
                              child: _buildHeaderContent(theme, colorScheme),
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),

          // Lingkaran membesar dari tombol Masuk sampai menutupi seluruh layar
          if (_isRevealing)
            Positioned.fill(
              child: IgnorePointer(
                child: AnimatedBuilder(
                  animation: _revealController,
                  builder: (context, _) {
                    final curved = Curves.easeInOutCubic.transform(
                      _revealController.value,
                    );
                    final radius = 27 + (_revealMaxRadius - 27) * curved;

                    return CustomPaint(
                      painter: _CircleRevealPainter(
                        center: _revealOrigin,
                        radius: radius,
                        color: colorScheme.primary,
                      ),
                    );
                  },
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _SweepingHeaderPainter extends CustomPainter {
  final double progress;
  final double restingHeight;
  final Color startColor;
  final Color endColor;

  _SweepingHeaderPainter({
    required this.progress,
    required this.restingHeight,
    required this.startColor,
    required this.endColor,
  });

  double _lerp(double a, double b, double t) => a + (b - a) * t;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width == 0 || size.height == 0) return;

    // Posisi akhir melengkung (menyerupai lengkungan di video SLATE)
    final endLeftY = restingHeight - 24;
    final endCtrlY = restingHeight + 18;
    final endRightY = restingHeight - 62;

    // Posisi awal penuh satu layar; sisi kanan naik sedikit lebih dulu
    final startLeftY = size.height + 120;
    final startCtrlY = size.height + 240;
    final startRightY = size.height + 30;

    final leftT = progress;
    final rightT = Curves.easeOutCubic.transform(progress);

    final leftY = _lerp(startLeftY, endLeftY, leftT);
    final ctrlY = _lerp(startCtrlY, endCtrlY, leftT);
    final rightY = _lerp(startRightY, endRightY, rightT);

    final path = Path()
      ..lineTo(0, leftY)
      ..quadraticBezierTo(size.width * 0.42, ctrlY, size.width, rightY)
      ..lineTo(size.width, 0)
      ..close();

    // Gradient dikunci ke tinggi restingHeight agar tidak ada garis sambungan
    final paint = Paint()
      ..shader = LinearGradient(
        colors: [startColor, endColor],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        tileMode: TileMode.clamp,
      ).createShader(Rect.fromLTWH(0, 0, size.width, restingHeight));

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _SweepingHeaderPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.restingHeight != restingHeight ||
        oldDelegate.startColor != startColor ||
        oldDelegate.endColor != endColor;
  }
}

class _CircleRevealPainter extends CustomPainter {
  final Offset center;
  final double radius;
  final Color color;

  _CircleRevealPainter({
    required this.center,
    required this.radius,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    canvas.drawCircle(center, radius, paint);
  }

  @override
  bool shouldRepaint(covariant _CircleRevealPainter oldDelegate) {
    return oldDelegate.radius != radius ||
        oldDelegate.center != center ||
        oldDelegate.color != color;
  }
}

class _BouncingDotsLoader extends StatefulWidget {
  const _BouncingDotsLoader({required this.color, super.key});

  final Color color;

  @override
  State<_BouncingDotsLoader> createState() => _BouncingDotsLoaderState();
}

class _BouncingDotsLoaderState extends State<_BouncingDotsLoader>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(3, (index) {
            final wave = math.sin(
              (_controller.value * 2 * math.pi) - (index * 1.05),
            );
            final dy = -wave * 4.0;
            final alpha = 0.45 + ((wave + 1) / 2) * 0.55;

            return Transform.translate(
              offset: Offset(0, dy),
              child: Container(
                width: 8.5,
                height: 8.5,
                margin: const EdgeInsets.symmetric(horizontal: 4),
                decoration: BoxDecoration(
                  color: widget.color.withValues(alpha: alpha),
                  shape: BoxShape.circle,
                ),
              ),
            );
          }),
        );
      },
    );
  }
}
