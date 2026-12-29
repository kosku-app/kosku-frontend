import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:kosku_app/core/theme/app_theme.dart';
import 'package:kosku_app/providers/theme_provider.dart';
import 'package:provider/provider.dart';

class ThemeSheet extends StatefulWidget {
  const ThemeSheet({super.key});

  @override
  State<ThemeSheet> createState() => _ThemeSheetState();
}

class _ThemeSheetState extends State<ThemeSheet> {
  late HSVColor _hsv;
  late final TextEditingController _hexController;
  bool _showPicker = false;

  @override
  void initState() {
    super.initState();
    final currentColor = context.read<ThemeProvider>().seedColor;
    _hsv = HSVColor.fromColor(currentColor);
    _hexController = TextEditingController(text: _toHex(currentColor));
  }

  @override
  void dispose() {
    _hexController.dispose();
    super.dispose();
  }

  String _toHex(Color color) {
    return color
        .toARGB32()
        .toRadixString(16)
        .padLeft(8, '0')
        .substring(2)
        .toUpperCase();
  }

  void _syncHexFromHsv() {
    final hex = _toHex(_hsv.toColor());
    _hexController.value = TextEditingValue(
      text: hex,
      selection: TextSelection.collapsed(offset: hex.length),
    );
  }

  void _updateSv(Offset localPos, double width, double height) {
    FocusScope.of(context).unfocus();
    final sat = (localPos.dx / width).clamp(0.0, 1.0);
    final val = 1.0 - (localPos.dy / height).clamp(0.0, 1.0);
    setState(() {
      _hsv = _hsv.withSaturation(sat).withValue(val);
      _syncHexFromHsv();
    });
  }

  void _updateHue(Offset localPos, double width) {
    FocusScope.of(context).unfocus();
    final hue = (localPos.dx / width).clamp(0.0, 1.0) * 360.0;
    setState(() {
      _hsv = _hsv.withHue(hue);
      _syncHexFromHsv();
    });
  }

  void _onHexChanged(String value) {
    final clean = value.replaceAll('#', '').trim();
    if (clean.length != 6) return;
    final parsed = int.tryParse('FF$clean', radix: 16);
    if (parsed == null) return;
    setState(() {
      _hsv = HSVColor.fromColor(Color(parsed));
    });
  }

  @override
  Widget build(BuildContext context) {
    final themeProvider = context.watch<ThemeProvider>();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryText =
        isDark ? const Color(0xFFF8FAFC) : const Color(0xFF0F172A);
    final mutedText =
        isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);
    final borderColor =
        isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0);
    final surfaceSoft =
        isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC);

    final activeColor = themeProvider.seedColor;
    final pickedColor = _hsv.toColor();
    final isPresetSelected = AppTheme.presets.any(
      (preset) => preset.color.toARGB32() == activeColor.toARGB32(),
    );
    final isTooLight = pickedColor.computeLuminance() > 0.62;
    final customCheckColor =
        activeColor.computeLuminance() > 0.62 ? Colors.black87 : Colors.white;

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Handle atas
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: borderColor,
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // Header + tombol tutup (pengganti swipe karena enableDrag: false)
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Tampilan & Tema',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: primaryText,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Atur mode layar dan warna aksen aplikasi.',
                          style: TextStyle(fontSize: 13, color: mutedText),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Tutup',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: Icon(Icons.close_rounded, color: mutedText),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Mode Tampilan
              Text(
                'Mode Tampilan',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: primaryText,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  _buildModeOption(
                    label: 'Terang',
                    icon: Icons.light_mode_rounded,
                    selected: themeProvider.themeMode == ThemeMode.light,
                    accent: activeColor,
                    borderColor: borderColor,
                    onTap: () => themeProvider.setThemeMode(ThemeMode.light),
                  ),
                  const SizedBox(width: 10),
                  _buildModeOption(
                    label: 'Gelap',
                    icon: Icons.dark_mode_rounded,
                    selected: themeProvider.themeMode == ThemeMode.dark,
                    accent: activeColor,
                    borderColor: borderColor,
                    onTap: () => themeProvider.setThemeMode(ThemeMode.dark),
                  ),
                  const SizedBox(width: 10),
                  _buildModeOption(
                    label: 'Sistem',
                    icon: Icons.brightness_auto_rounded,
                    selected: themeProvider.themeMode == ThemeMode.system,
                    accent: activeColor,
                    borderColor: borderColor,
                    onTap: () => themeProvider.setThemeMode(ThemeMode.system),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // Preset + Tombol Custom Color Picker
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Warna Tema Aplikasi',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: primaryText,
                    ),
                  ),
                  TextButton.icon(
                    style: TextButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                    ),
                    onPressed: () {
                      FocusScope.of(context).unfocus();
                      setState(() => _showPicker = !_showPicker);
                    },
                    icon: Icon(
                      _showPicker
                          ? Icons.expand_less_rounded
                          : Icons.colorize_rounded,
                      size: 16,
                    ),
                    label: Text(
                      _showPicker ? 'Tutup Picker' : 'Pilih Bebas',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  ...AppTheme.presets.map((preset) {
                    final isSelected =
                        activeColor.toARGB32() == preset.color.toARGB32();
                    return Expanded(
                      child: InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: () {
                          FocusScope.of(context).unfocus();
                          themeProvider.setSeedColor(preset.color);
                          setState(() {
                            _hsv = HSVColor.fromColor(preset.color);
                            _syncHexFromHsv();
                          });
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Column(
                            children: [
                              Container(
                                width: 44,
                                height: 44,
                                decoration: BoxDecoration(
                                  color: preset.color,
                                  shape: BoxShape.circle,
                                  border: isSelected
                                      ? Border.all(color: primaryText, width: 3)
                                      : null,
                                ),
                                child: isSelected
                                    ? const Icon(
                                        Icons.check_rounded,
                                        color: Colors.white,
                                        size: 20,
                                      )
                                    : null,
                              ),
                              const SizedBox(height: 6),
                              Text(
                                preset.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: isSelected
                                      ? FontWeight.w600
                                      : FontWeight.w400,
                                  color: isSelected ? primaryText : mutedText,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }),

                  // Lingkaran ke-5: Custom Color Picker
                  Expanded(
                    child: InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () {
                        FocusScope.of(context).unfocus();
                        setState(() => _showPicker = !_showPicker);
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Column(
                          children: [
                            Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: !isPresetSelected
                                    ? null
                                    : const SweepGradient(
                                        colors: [
                                          Color(0xFFFF0000),
                                          Color(0xFFFFFF00),
                                          Color(0xFF00FF00),
                                          Color(0xFF00FFFF),
                                          Color(0xFF0000FF),
                                          Color(0xFFFF00FF),
                                          Color(0xFFFF0000),
                                        ],
                                      ),
                                color: !isPresetSelected ? activeColor : null,
                                border: (!isPresetSelected || _showPicker)
                                    ? Border.all(color: primaryText, width: 3)
                                    : Border.all(color: borderColor, width: 1),
                              ),
                              child: Icon(
                                !isPresetSelected
                                    ? Icons.check_rounded
                                    : Icons.colorize_rounded,
                                color: !isPresetSelected
                                    ? customCheckColor
                                    : Colors.white,
                                size: 20,
                                shadows: isPresetSelected
                                    ? const [
                                        Shadow(
                                          color: Colors.black54,
                                          blurRadius: 4,
                                        ),
                                      ]
                                    : null,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Custom',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: (!isPresetSelected || _showPicker)
                                    ? FontWeight.w600
                                    : FontWeight.w400,
                                color: (!isPresetSelected || _showPicker)
                                    ? primaryText
                                    : mutedText,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),

              // Panel Color Picker HSV (muncul halus saat "Custom" diklik)
              AnimatedSize(
                duration: const Duration(milliseconds: 260),
                curve: Curves.easeOutCubic,
                child: !_showPicker
                    ? const SizedBox.shrink()
                    : Container(
                        margin: const EdgeInsets.only(top: 16),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: surfaceSoft,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: borderColor),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // Kotak Saturation - Value 2D
                            LayoutBuilder(
                              builder: (context, constraints) {
                                final width = constraints.maxWidth;
                                const height = 160.0;
                                final pureHueColor = HSVColor.fromAHSV(
                                  1.0,
                                  _hsv.hue,
                                  1.0,
                                  1.0,
                                ).toColor();

                                return GestureDetector(
                                  onPanDown: (details) => _updateSv(
                                    details.localPosition,
                                    width,
                                    height,
                                  ),
                                  onPanUpdate: (details) => _updateSv(
                                    details.localPosition,
                                    width,
                                    height,
                                  ),
                                  child: SizedBox(
                                    width: width,
                                    height: height,
                                    child: Stack(
                                      clipBehavior: Clip.none,
                                      children: [
                                        ClipRRect(
                                          borderRadius:
                                              BorderRadius.circular(14),
                                          child: Stack(
                                            fit: StackFit.expand,
                                            children: [
                                              DecoratedBox(
                                                decoration: BoxDecoration(
                                                  gradient: LinearGradient(
                                                    colors: [
                                                      Colors.white,
                                                      pureHueColor,
                                                    ],
                                                  ),
                                                ),
                                              ),
                                              const DecoratedBox(
                                                decoration: BoxDecoration(
                                                  gradient: LinearGradient(
                                                    begin: Alignment.topCenter,
                                                    end: Alignment.bottomCenter,
                                                    colors: [
                                                      Colors.transparent,
                                                      Colors.black,
                                                    ],
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        Positioned(
                                          left: (_hsv.saturation * width) - 11,
                                          top:
                                              ((1.0 - _hsv.value) * height) - 11,
                                          child: IgnorePointer(
                                            child: Container(
                                              width: 22,
                                              height: 22,
                                              decoration: BoxDecoration(
                                                color: pickedColor,
                                                shape: BoxShape.circle,
                                                border: Border.all(
                                                  color: Colors.white,
                                                  width: 3,
                                                ),
                                                boxShadow: const [
                                                  BoxShadow(
                                                    color: Colors.black38,
                                                    blurRadius: 6,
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
                              },
                            ),
                            const SizedBox(height: 16),

                            // Slider Hue Pelangi
                            LayoutBuilder(
                              builder: (context, constraints) {
                                final width = constraints.maxWidth;
                                final thumbColor = HSVColor.fromAHSV(
                                  1.0,
                                  _hsv.hue,
                                  1.0,
                                  1.0,
                                ).toColor();

                                return GestureDetector(
                                  onPanDown: (details) => _updateHue(
                                    details.localPosition,
                                    width,
                                  ),
                                  onPanUpdate: (details) => _updateHue(
                                    details.localPosition,
                                    width,
                                  ),
                                  child: SizedBox(
                                    width: width,
                                    height: 30,
                                    child: Stack(
                                      clipBehavior: Clip.none,
                                      alignment: Alignment.centerLeft,
                                      children: [
                                        ClipRRect(
                                          borderRadius:
                                              BorderRadius.circular(99),
                                          child: Container(
                                            height: 18,
                                            width: width,
                                            decoration: const BoxDecoration(
                                              gradient: LinearGradient(
                                                colors: [
                                                  Color(0xFFFF0000),
                                                  Color(0xFFFFFF00),
                                                  Color(0xFF00FF00),
                                                  Color(0xFF00FFFF),
                                                  Color(0xFF0000FF),
                                                  Color(0xFFFF00FF),
                                                  Color(0xFFFF0000),
                                                ],
                                              ),
                                            ),
                                          ),
                                        ),
                                        Positioned(
                                          left:
                                              ((_hsv.hue / 360.0) * width) - 13,
                                          child: IgnorePointer(
                                            child: Container(
                                              width: 26,
                                              height: 26,
                                              decoration: BoxDecoration(
                                                color: thumbColor,
                                                shape: BoxShape.circle,
                                                border: Border.all(
                                                  color: Colors.white,
                                                  width: 3,
                                                ),
                                                boxShadow: const [
                                                  BoxShadow(
                                                    color: Colors.black26,
                                                    blurRadius: 5,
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
                              },
                            ),
                            const SizedBox(height: 14),

                            // Preview Kartu Saldo + Input Kode HEX
                            Row(
                              children: [
                                Expanded(
                                  child: Container(
                                    height: 48,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                    ),
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        colors: [
                                          pickedColor,
                                          Color.lerp(
                                            pickedColor,
                                            Colors.black,
                                            0.25,
                                          )!,
                                        ],
                                        begin: Alignment.topLeft,
                                        end: Alignment.bottomRight,
                                      ),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: const Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Preview Kartu Saldo',
                                          style: TextStyle(
                                            fontSize: 9.5,
                                            color: Colors.white70,
                                          ),
                                        ),
                                        Text(
                                          'Rp 405.000',
                                          style: TextStyle(
                                            fontSize: 13.5,
                                            fontWeight: FontWeight.w700,
                                            color: Colors.white,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                SizedBox(
                                  width: 112,
                                  child: TextField(
                                    controller: _hexController,
                                    maxLength: 6,
                                    textCapitalization:
                                        TextCapitalization.characters,
                                    inputFormatters: [
                                      FilteringTextInputFormatter.allow(
                                        RegExp(r'[0-9a-fA-F]'),
                                      ),
                                    ],
                                    onChanged: _onHexChanged,
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w700,
                                      color: primaryText,
                                      letterSpacing: 0.6,
                                    ),
                                    decoration: InputDecoration(
                                      counterText: '',
                                      prefixText: '#',
                                      labelText: 'Hex',
                                      labelStyle: const TextStyle(fontSize: 11),
                                      isDense: true,
                                      contentPadding:
                                          const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 12,
                                      ),
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(12),
                                        borderSide:
                                            BorderSide(color: borderColor),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            if (isTooLight) ...[
                              const SizedBox(height: 8),
                              Text(
                                'Warna agak terang — teks putih di kartu saldo bisa kurang kontras.',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: Colors.amber.shade800,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                            const SizedBox(height: 14),

                            // Tombol Terapkan Warna
                            SizedBox(
                              height: 46,
                              child: FilledButton.icon(
                                style: FilledButton.styleFrom(
                                  backgroundColor: pickedColor,
                                  foregroundColor: isTooLight
                                      ? const Color(0xFF0F172A)
                                      : Colors.white,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                onPressed: () {
                                  FocusScope.of(context).unfocus();
                                  themeProvider.setSeedColor(pickedColor);
                                  Navigator.of(context).pop();
                                },
                                icon: const Icon(Icons.check_rounded, size: 19),
                                label: const Text(
                                  'Terapkan Warna',
                                  style: TextStyle(fontWeight: FontWeight.w700),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildModeOption({
    required String label,
    required IconData icon,
    required bool selected,
    required Color accent,
    required Color borderColor,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: selected ? accent.withValues(alpha: 0.14) : Colors.transparent,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? accent : borderColor,
              width: selected ? 1.8 : 1,
            ),
          ),
          child: Column(
            children: [
              Icon(icon, size: 20, color: selected ? accent : null),
              const SizedBox(height: 4),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                  color: selected ? accent : null,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}