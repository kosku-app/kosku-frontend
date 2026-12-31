import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:kosku_app/providers/auth_provider.dart';
import 'package:kosku_app/providers/transaction_provider.dart';
import 'package:provider/provider.dart';

/// Route khusus dengan animasi 3-lapis gelombang (morphing wave)
/// saat berpindah dari LoginScreen ke RegisterScreen dan sebaliknya.
Route<String> buildRegisterRoute() {
  return PageRouteBuilder<String>(
    transitionDuration: const Duration(milliseconds: 820),
    reverseTransitionDuration: const Duration(milliseconds: 820),
    pageBuilder: (_, _, _) => const RegisterScreen(),
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      final colorScheme = Theme.of(context).colorScheme;
      final topPadding = MediaQuery.paddingOf(context).top;
      final t = animation.value;

      // Stagger content after the wave begins, then settle it before the route ends.
      final pageFade = CurvedAnimation(
        parent: animation,
        curve: const Interval(0.12, 0.72, curve: Curves.easeInOutCubic),
      );
      final pageSlide =
          Tween<Offset>(begin: const Offset(0, 0.03), end: Offset.zero).animate(
            CurvedAnimation(
              parent: animation,
              curve: const Interval(0.1, 0.74, curve: Curves.easeInOutCubic),
            ),
          );

      final fadeIn = Curves.easeInOutSine.transform((t / 0.16).clamp(0.0, 1.0));
      final fadeOut =
          1 -
          Curves.easeInOutSine.transform(((t - 0.84) / 0.16).clamp(0.0, 1.0));
      final waveOpacity = math.min(fadeIn, fadeOut);

      return Stack(
        children: [
          FadeTransition(
            opacity: pageFade,
            child: SlideTransition(position: pageSlide, child: child),
          ),
          if (waveOpacity > 0)
            Positioned.fill(
              child: IgnorePointer(
                child: Opacity(
                  opacity: waveOpacity,
                  child: CustomPaint(
                    painter: _MorphingWaveHeaderPainter(
                      progress: t,
                      topPadding: topPadding,
                      primary: colorScheme.primary,
                      onPrimary: colorScheme.onPrimary,
                    ),
                  ),
                ),
              ),
            ),
        ],
      );
    },
  );
}

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  // Tinggi dasar header disamakan agar transisi gelombang menyatu presisi
  static const double _loginHeaderHeight = 194.0;
  static const double _headerHeight = 210.0;

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _displayNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  late final AnimationController _shakeController;

  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _shakeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    );
  }

  @override
  void dispose() {
    _displayNameController.dispose();
    _emailController.dispose();
    _usernameController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _shakeController.dispose();
    super.dispose();
  }

  Future<void> _handleRegister() async {
    final auth = context.read<AuthProvider>();
    if (auth.isLoading) return;

    FocusScope.of(context).unfocus();

    if (!_formKey.currentState!.validate()) {
      _shakeController.forward(from: 0);
      return;
    }

    setState(() => _errorMessage = null);

    final error = await auth.register(
      email: _emailController.text,
      username: _usernameController.text,
      password: _passwordController.text,
      displayName: _displayNameController.text,
    );

    if (!mounted) return;

    if (error != null) {
      setState(() => _errorMessage = error);
      _shakeController.forward(from: 0);
      return;
    }

    await context.read<TransactionProvider>().refresh();
    if (!mounted) return;

    // Kembali ke Login dengan animasi reverse sambil mengirim username baru
    Navigator.of(context).pop(_emailController.text.trim().toLowerCase());
  }

  Widget _routeStagger({
    required Animation<double>? animation,
    required double start,
    required double end,
    required Widget child,
    double offsetY = 22,
  }) {
    if (animation == null) return child;
    final anim = CurvedAnimation(
      parent: animation,
      curve: Interval(start, end, curve: Curves.easeInOutCubic),
    );
    return AnimatedBuilder(
      animation: anim,
      builder: (context, item) {
        return Opacity(
          opacity: anim.value,
          child: Transform.translate(
            offset: Offset(0, offsetY * (1 - anim.value)),
            child: item,
          ),
        );
      },
      child: child,
    );
  }

  InputDecoration _buildInputDecoration({
    required ThemeData theme,
    required Color inputFill,
    required String hintText,
    required IconData prefixIcon,
    Widget? suffixIcon,
  }) {
    final colorScheme = theme.colorScheme;
    return InputDecoration(
      hintText: hintText,
      prefixIcon: Icon(prefixIcon),
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: inputFill,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: colorScheme.primary, width: 1.8),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: colorScheme.error, width: 1.5),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: colorScheme.error, width: 1.8),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final auth = context.watch<AuthProvider>();
    final topPadding = MediaQuery.paddingOf(context).top;
    final routeAnim = ModalRoute.of(context)?.animation;

    final restingHeaderHeight = topPadding + RegisterScreen._headerHeight;
    final headerStart =
        Color.lerp(colorScheme.primary, colorScheme.onPrimary, 0.14) ??
        colorScheme.primary;
    final headerEnd =
        Color.lerp(colorScheme.primary, Colors.black, 0.08) ??
        colorScheme.primary;
    final inputFill = colorScheme.surfaceContainerHighest;

    return Scaffold(
      backgroundColor: colorScheme.surface,
      body: SingleChildScrollView(
        physics: const ClampingScrollPhysics(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header gelombang berlapis (senada lebih cerah agar kontras dari Login)
            SizedBox(
              height: restingHeaderHeight,
              width: double.infinity,
              child: CustomPaint(
                painter: _RegisterHeaderPainter(
                  primary: colorScheme.primary,
                  startColor: headerStart,
                  endColor: headerEnd,
                ),
                child: Padding(
                  padding: EdgeInsets.fromLTRB(16, topPadding + 8, 28, 0),
                  child: _routeStagger(
                    animation: routeAnim,
                    start: 0.56,
                    end: 0.96,
                    offsetY: 16,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        IconButton(
                          onPressed: auth.isLoading
                              ? null
                              : () => Navigator.of(context).pop(),
                          icon: const Icon(Icons.arrow_back_rounded),
                          color: colorScheme.onPrimary,
                        ),
                        Padding(
                          padding: const EdgeInsets.only(left: 12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(8),
                                    decoration: BoxDecoration(
                                      color: colorScheme.onPrimary.withValues(
                                        alpha: 0.22,
                                      ),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Icon(
                                      Icons.account_balance_wallet_rounded,
                                      color: colorScheme.onPrimary,
                                      size: 22,
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Text(
                                    'Budgetin',
                                    style: theme.textTheme.titleLarge?.copyWith(
                                      color: colorScheme.onPrimary,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 0.5,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Text(
                                'Buat akun baru dan mulai atur\nuang saku kosmu lebih tenang.',
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: colorScheme.onPrimary.withValues(
                                    alpha: 0.94,
                                  ),
                                  height: 1.35,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),

            // Form Daftar dengan staggered slide-up
            AnimatedBuilder(
              animation: routeAnim ?? const AlwaysStoppedAnimation<double>(1),
              builder: (context, child) {
                final progress = (routeAnim?.value ?? 1.0).clamp(0.0, 1.0);
                final horizontalInset =
                    40 - 16 * Curves.easeInOutCubic.transform(progress);
                return Padding(
                  padding: EdgeInsets.fromLTRB(
                    horizontalInset,
                    14,
                    horizontalInset,
                    32,
                  ),
                  child: child,
                );
              },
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
                      _routeStagger(
                        animation: routeAnim,
                        start: 0.34,
                        end: 0.72,
                        child: Text(
                          'Daftar Akun',
                          style: theme.textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: colorScheme.onSurface,
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Banner error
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
                                              color:
                                                  colorScheme.onErrorContainer,
                                              fontWeight: FontWeight.w600,
                                            ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                      ),

                      // Nama Panggilan (opsional)
                      _routeStagger(
                        animation: routeAnim,
                        start: 0.40,
                        end: 0.78,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Nama Panggilan (opsional)',
                              style: theme.textTheme.labelLarge?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 8),
                            TextFormField(
                              controller: _displayNameController,
                              textInputAction: TextInputAction.next,
                              textCapitalization: TextCapitalization.words,
                              decoration: _buildInputDecoration(
                                theme: theme,
                                inputFill: inputFill,
                                hintText: 'Contoh: Affifah',
                                prefixIcon: Icons.badge_outlined,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Email
                      _routeStagger(
                        animation: routeAnim,
                        start: 0.44,
                        end: 0.80,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Email',
                              style: theme.textTheme.labelLarge?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 8),
                            TextFormField(
                              controller: _emailController,
                              keyboardType: TextInputType.emailAddress,
                              autofillHints: const [AutofillHints.email],
                              textInputAction: TextInputAction.next,
                              autocorrect: false,
                              decoration: _buildInputDecoration(
                                theme: theme,
                                inputFill: inputFill,
                                hintText: 'Masukkan alamat email',
                                prefixIcon: Icons.email_outlined,
                              ),
                              validator: (value) {
                                final email = value?.trim() ?? '';
                                if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                                    .hasMatch(email)) {
                                  return 'Masukkan alamat email yang valid';
                                }
                                return null;
                              },
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Username
                      _routeStagger(
                        animation: routeAnim,
                        start: 0.46,
                        end: 0.84,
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
                              decoration: _buildInputDecoration(
                                theme: theme,
                                inputFill: inputFill,
                                hintText: 'Buat username (tanpa spasi)',
                                prefixIcon: Icons.person_outline_rounded,
                              ),
                              validator: (value) {
                                final text = value?.trim() ?? '';
                                if (text.isEmpty) {
                                  return 'Username wajib diisi';
                                }
                                if (text.length < 3) {
                                  return 'Username minimal 3 karakter';
                                }
                                if (text.contains(' ')) {
                                  return 'Username tidak boleh mengandung spasi';
                                }
                                return null;
                              },
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Password
                      _routeStagger(
                        animation: routeAnim,
                        start: 0.52,
                        end: 0.88,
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
                              textInputAction: TextInputAction.next,
                              decoration: _buildInputDecoration(
                                theme: theme,
                                inputFill: inputFill,
                                hintText: 'Minimal 6 karakter',
                                prefixIcon: Icons.lock_outline_rounded,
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
                      const SizedBox(height: 16),

                      // Konfirmasi Password
                      _routeStagger(
                        animation: routeAnim,
                        start: 0.58,
                        end: 0.92,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Konfirmasi Password',
                              style: theme.textTheme.labelLarge?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 8),
                            TextFormField(
                              controller: _confirmPasswordController,
                              obscureText: _obscureConfirmPassword,
                              textInputAction: TextInputAction.done,
                              onFieldSubmitted: (_) => _handleRegister(),
                              decoration: _buildInputDecoration(
                                theme: theme,
                                inputFill: inputFill,
                                hintText: 'Ulangi password',
                                prefixIcon: Icons.lock_reset_rounded,
                                suffixIcon: IconButton(
                                  onPressed: () {
                                    setState(() {
                                      _obscureConfirmPassword =
                                          !_obscureConfirmPassword;
                                    });
                                  },
                                  icon: Icon(
                                    _obscureConfirmPassword
                                        ? Icons.visibility_off_outlined
                                        : Icons.visibility_outlined,
                                  ),
                                ),
                              ),
                              validator: (value) {
                                final text = value?.trim() ?? '';
                                if (text.isEmpty) {
                                  return 'Konfirmasi password wajib diisi';
                                }
                                if (text != _passwordController.text.trim()) {
                                  return 'Password tidak cocok';
                                }
                                return null;
                              },
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 26),

                      // Tombol Daftar
                      _routeStagger(
                        animation: routeAnim,
                        start: 0.64,
                        end: 0.96,
                        child: Material(
                          color: Colors.transparent,
                          child: InkWell(
                            onTap: auth.isLoading ? null : _handleRegister,
                            borderRadius: BorderRadius.circular(16),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 250),
                              height: 54,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: colorScheme.primary,
                                borderRadius: BorderRadius.circular(16),
                                boxShadow: [
                                  BoxShadow(
                                    color: colorScheme.primary.withValues(
                                      alpha: 0.35,
                                    ),
                                    blurRadius: 16,
                                    offset: const Offset(0, 6),
                                  ),
                                ],
                              ),
                              child: auth.isLoading
                                  ? SizedBox(
                                      width: 22,
                                      height: 22,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2.5,
                                        color: colorScheme.onPrimary,
                                      ),
                                    )
                                  : Text(
                                      'Daftar',
                                      style: TextStyle(
                                        color: colorScheme.onPrimary,
                                        fontSize: 16,
                                        fontWeight: FontWeight.w700,
                                        letterSpacing: 0.3,
                                      ),
                                    ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),

                      // Tautan kembali ke Login
                      _routeStagger(
                        animation: routeAnim,
                        start: 0.70,
                        end: 1.0,
                        child: Wrap(
                          alignment: WrapAlignment.center,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              'Sudah punya akun? ',
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: colorScheme.onSurface.withValues(
                                  alpha: 0.7,
                                ),
                              ),
                            ),
                            InkWell(
                              borderRadius: BorderRadius.circular(6),
                              onTap: auth.isLoading
                                  ? null
                                  : () => Navigator.of(context).pop(),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 4,
                                  vertical: 2,
                                ),
                                child: Text(
                                  'Masuk',
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    color: colorScheme.primary,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                          ],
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
    );
  }
}

/// Painter gelombang 3 lapis saat transisi Login <-> Register berlangsung
class _MorphingWaveHeaderPainter extends CustomPainter {
  final double progress;
  final double topPadding;
  final Color primary;
  final Color onPrimary;

  _MorphingWaveHeaderPainter({
    required this.progress,
    required this.topPadding,
    required this.primary,
    required this.onPrimary,
  });

  double _lerp(double a, double b, double t) => a + (b - a) * t;

  double _swell(double t, double start, double end) {
    final phase = ((t - start) / (end - start)).clamp(0.0, 1.0);
    return math.sin(Curves.easeInOutCubic.transform(phase) * math.pi);
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width == 0 || size.height == 0) return;

    final t = progress.clamp(0.0, 1.0);
    final moveT = Curves.easeInOutCubic.transform(t);

    final leadSwell = _swell(t, 0.02, 0.82);
    final midSwell = _swell(t, 0.09, 0.91);
    final trailSwell = _swell(t, 0.18, 0.99);

    final loginH = topPadding + RegisterScreen._loginHeaderHeight;
    final regH = topPadding + RegisterScreen._headerHeight;
    final w = size.width;

    // Layer 1 (paling belakang & paling pucat, menyapu paling rendah)
    final backLeftY = _lerp(loginH - 24, regH - 2, moveT) + 165 * leadSwell;
    final backCtrlX = w * (_lerp(0.42, 0.58, moveT) + 0.14 * leadSwell);
    final backCtrlY = _lerp(loginH + 18, regH - 6, moveT) + 195 * midSwell;
    final backRightY = _lerp(loginH - 62, regH - 40, moveT) + 95 * trailSwell;

    final backPath = Path()
      ..lineTo(0, backLeftY)
      ..quadraticBezierTo(backCtrlX, backCtrlY, w, backRightY)
      ..lineTo(w, 0)
      ..close();

    final backColor = primary.withValues(
      alpha: (_lerp(0.20, 0.22, moveT) + 0.12 * midSwell).clamp(0.0, 1.0),
    );
    canvas.drawPath(backPath, Paint()..color = backColor);

    // Layer 2 (tengah, ayunan lengkung berlawanan arah)
    final midLeftY = _lerp(loginH - 24, regH - 5, moveT) + 125 * midSwell;
    final midCtrlX = w * (_lerp(0.42, 0.50, moveT) - 0.16 * midSwell);
    final midCtrlY = _lerp(loginH + 18, regH - 14, moveT) + 145 * leadSwell;
    final midRightY = _lerp(loginH - 62, regH - 52, moveT) + 60 * leadSwell;

    final midPath = Path()
      ..lineTo(0, midLeftY)
      ..quadraticBezierTo(midCtrlX, midCtrlY, w, midRightY)
      ..lineTo(w, 0)
      ..close();

    final midColor =
        (Color.lerp(primary, onPrimary, _lerp(0.24, 0.34, moveT)) ?? primary)
            .withValues(
              alpha: (_lerp(0.46, 0.28, moveT) + 0.30 * midSwell).clamp(
                0.0,
                1.0,
              ),
            );
    canvas.drawPath(midPath, Paint()..color = midColor);

    // Layer 3 (depan, gradasi utama marun gelap -> marun lebih cerah hangat)
    final frontLeftY = _lerp(loginH - 24, regH - 8, moveT) + 70 * trailSwell;
    final frontCtrlX = w * (_lerp(0.42, 0.46, moveT) + 0.06 * trailSwell);
    final frontCtrlY = _lerp(loginH + 18, regH - 22, moveT) + 110 * midSwell;
    final frontRightY = _lerp(loginH - 62, regH - 64, moveT) + 28 * leadSwell;

    final frontPath = Path()
      ..lineTo(0, frontLeftY)
      ..quadraticBezierTo(frontCtrlX, frontCtrlY, w, frontRightY)
      ..lineTo(w, 0)
      ..close();

    final loginStart = primary;
    final loginEnd = Color.lerp(primary, Colors.black, 0.28) ?? primary;
    final regStart = Color.lerp(primary, onPrimary, 0.14) ?? primary;
    final regEnd = Color.lerp(primary, Colors.black, 0.08) ?? primary;

    final gradStart = Color.lerp(loginStart, regStart, moveT) ?? primary;
    final gradEnd = Color.lerp(loginEnd, regEnd, moveT) ?? primary;

    final frontH = _lerp(loginH, regH, moveT) + 95 * midSwell;
    final frontPaint = Paint()
      ..shader = LinearGradient(
        colors: [gradStart, gradEnd],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        tileMode: TileMode.clamp,
      ).createShader(Rect.fromLTWH(0, 0, w, frontH));

    canvas.drawPath(frontPath, frontPaint);
  }

  @override
  bool shouldRepaint(covariant _MorphingWaveHeaderPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.topPadding != topPadding ||
        oldDelegate.primary != primary ||
        oldDelegate.onPrimary != onPrimary;
  }
}

/// Painter header tetap RegisterScreen (selaras dengan posisi akhir t = 1.0)
class _RegisterHeaderPainter extends CustomPainter {
  final Color primary;
  final Color startColor;
  final Color endColor;

  _RegisterHeaderPainter({
    required this.primary,
    required this.startColor,
    required this.endColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width == 0 || size.height == 0) return;

    final h = size.height;
    final w = size.width;

    // Pita tipis transparan di bawah lengkungan utama
    final ribbonPath = Path()
      ..lineTo(0, h - 2)
      ..quadraticBezierTo(w * 0.58, h - 6, w, h - 40)
      ..lineTo(w, 0)
      ..close();
    canvas.drawPath(
      ribbonPath,
      Paint()..color = primary.withValues(alpha: 0.22),
    );

    // Lengkungan utama header Register
    final mainPath = Path()
      ..lineTo(0, h - 8)
      ..quadraticBezierTo(w * 0.46, h - 22, w, h - 64)
      ..lineTo(w, 0)
      ..close();

    final mainPaint = Paint()
      ..shader = LinearGradient(
        colors: [startColor, endColor],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        tileMode: TileMode.clamp,
      ).createShader(Rect.fromLTWH(0, 0, w, h));

    canvas.drawPath(mainPath, mainPaint);
  }

  @override
  bool shouldRepaint(covariant _RegisterHeaderPainter oldDelegate) {
    return oldDelegate.primary != primary ||
        oldDelegate.startColor != startColor ||
        oldDelegate.endColor != endColor;
  }
}
