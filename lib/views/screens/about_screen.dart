import 'package:flutter/material.dart';

class TeamMember {
  final String name;
  final String npm;
  final String kelas;
  final String github;
  final String role;
  final String contribution;
  final String photoAsset;

  const TeamMember({
    required this.name,
    required this.npm,
    required this.kelas,
    this.github = '',
    required this.role,
    required this.contribution,
    this.photoAsset = '',
  });

  String get githubUrl {
    final clean = github.trim().replaceAll('@', '');
    if (clean.isEmpty) return '';
    return 'https://github.com/$clean';
  }

  String get initials {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts[1][0]}'.toUpperCase();
  }
}

/// Edit data tim di sini saja — otomatis ikut tampil di Profil & Tentang Aplikasi.
const koskuTeamMembers = [
  TeamMember(
    name: 'Affifah Putri Deza',
    npm: '714240001',
    kelas: '3A D4 Teknik Informatika',
    github: '@affifahputri',
    role: 'Tema, Auth Lokal, Beranda & Transaksi',
    contribution: 'Menyiapkan tema dinamis, splash & login lokal, dashboard Beranda, serta fitur tambah, ubah, hapus, dan filter transaksi.',
    photoAsset: 'assets/images/affifah.jpeg',
  ),
  TeamMember(
    name: "Al Yasmin Assa'diyah",
    npm: '714240014',
    kelas: '3A D4 Teknik Informatika',
    github: '@ysmndiyah',
    role: 'UI/UX Budget, Profil Tim & Tentang Aplikasi',
    contribution: 'Merancang halaman Budget Bulanan & Mode Tanggal Tua, Profil ID Card 3D dengan QR GitHub, serta halaman Tentang Aplikasi.',
    photoAsset: 'assets/images/yasmin.jpeg',
  ),
];

class TeamMemberAvatar extends StatelessWidget {
  final TeamMember member;
  final double size;
  final Color accentColor;

  const TeamMemberAvatar({
    super.key,
    required this.member,
    required this.size,
    required this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    final fallback = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: accentColor.withAlpha(38),
        shape: BoxShape.circle,
      ),
      alignment: Alignment.center,
      child: Text(
        member.initials,
        style: TextStyle(
          fontSize: size * 0.34,
          fontWeight: FontWeight.w800,
          color: accentColor,
        ),
      ),
    );

    if (member.photoAsset.trim().isEmpty) {
      return fallback;
    }

    return ClipOval(
      child: Image.asset(
        member.photoAsset,
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => fallback,
      ),
    );
  }
}

class _AppFeature {
  final IconData icon;
  final String title;
  final String subtitle;

  const _AppFeature({
    required this.icon,
    required this.title,
    required this.subtitle,
  });
}

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  static const _goals = [
    'Membantu mahasiswa dan anak kos mencatat pemasukan serta pengeluaran harian secara cepat dan rapi.',
    'Memantau persentase pemakaian anggaran bulanan dan batas aman jajan harian (Mode Tanggal Tua) hingga kiriman berikutnya.',
    'Melatih kebiasaan mengatur uang saku mandiri lewat antarmuka yang ringan, nyaman, dan dapat dipersonalisasi.',
  ];

  static const _features = [
    _AppFeature(
      icon: Icons.receipt_long_rounded,
      title: 'Catatan Pemasukan & Pengeluaran',
      subtitle:
          'Tambah, ubah, dan hapus transaksi harian dengan kategori warna.',
    ),
    _AppFeature(
      icon: Icons.filter_list_rounded,
      title: 'Pencarian & Filter Kategori',
      subtitle: 'Cari transaksi tertentu lebih cepat dari halaman riwayat.',
    ),
    _AppFeature(
      icon: Icons.savings_rounded,
      title: 'Budget Bulanan & Mode Tanggal Tua',
      subtitle: 'Pantau persentase anggaran dan batas aman pengeluaran harian.',
    ),
    _AppFeature(
      icon: Icons.palette_outlined,
      title: 'Tema Dinamis & Mode Gelap',
      subtitle:
          'Ubah warna utama aplikasi dan mode terang/gelap sesuai selera.',
    ),
    _AppFeature(
      icon: Icons.qr_code_2_rounded,
      title: 'ID Card Tim & QR Code GitHub',
      subtitle: 'Profil pengembang interaktif dengan kartu bolak-balik 3D dan QR menuju profil GitHub.',
    ),
  ];

  static const _techStack = [
    'Flutter',
    'Dart',
    'Material 3',
    'Provider',
    'Curved Navigation Bar',
    'QR Flutter',
    'Intl (id_ID)',
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Tentang Aplikasi'), centerTitle: false),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header Identitas Aplikasi
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: scheme.surfaceContainerLow,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: scheme.outlineVariant.withAlpha(128)),
              ),
              child: Column(
                children: [
                  Container(
                    width: 68,
                    height: 68,
                    decoration: BoxDecoration(
                      color: scheme.primary,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Icon(
                      Icons.account_balance_wallet_rounded,
                      color: scheme.onPrimary,
                      size: 34,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'Budgetin',
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Atur uang saku anak kos lebih tenang',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: scheme.primary.withAlpha(28),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      'Versi 1.0.0',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: scheme.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Deskripsi Aplikasi
            _buildSectionCard(
              theme: theme,
              scheme: scheme,
              title: 'Deskripsi Aplikasi',
              icon: Icons.info_outline_rounded,
              child: Text(
                'Budgetin adalah aplikasi pengelola keuangan pribadi berbasis mobile yang dirancang khusus untuk mahasiswa dan anak kos. Seluruh fitur pencatatan, pemantauan anggaran, dan personalisasi tema berjalan langsung di perangkat tanpa backend server terpisah.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  height: 1.5,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Tujuan Aplikasi
            _buildSectionCard(
              theme: theme,
              scheme: scheme,
              title: 'Tujuan Aplikasi',
              icon: Icons.flag_rounded,
              child: Column(
                children: _goals.asMap().entries.map((entry) {
                  final isLast = entry.key == _goals.length - 1;
                  return Padding(
                    padding: EdgeInsets.only(bottom: isLast ? 0 : 10),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 22,
                          height: 22,
                          margin: const EdgeInsets.only(top: 1),
                          decoration: BoxDecoration(
                            color: scheme.primary.withAlpha(26),
                            shape: BoxShape.circle,
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            '${entry.key + 1}',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: scheme.primary,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            entry.value,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              height: 1.45,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 16),

            // Fitur Utama
            _buildSectionCard(
              theme: theme,
              scheme: scheme,
              title: 'Fitur Utama',
              icon: Icons.auto_awesome_rounded,
              child: Column(
                children: _features.asMap().entries.map((entry) {
                  final isLast = entry.key == _features.length - 1;
                  final item = entry.value;
                  return Padding(
                    padding: EdgeInsets.only(bottom: isLast ? 0 : 12),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: scheme.primary.withAlpha(26),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(
                            item.icon,
                            color: scheme.primary,
                            size: 19,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.title,
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                item.subtitle,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 16),

            // Tim Pembuat
            Text(
              'Tim Pembuat',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 10),
            ...koskuTeamMembers.map(
              (member) => Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: scheme.outlineVariant.withAlpha(128),
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TeamMemberAvatar(
                      member: member,
                      size: 52,
                      accentColor: scheme.primary,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            member.name,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${member.npm} • ${member.kelas}',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                          if (member.github.trim().isNotEmpty) ...[
                            const SizedBox(height: 3),
                            Row(
                              children: [
                                Icon(
                                  Icons.code_rounded,
                                  size: 13,
                                  color: scheme.onSurfaceVariant,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  'GitHub: ${member.github}',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: scheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ],
                          const SizedBox(height: 4),
                          Text(
                            member.role,
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: scheme.primary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            member.contribution,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                              height: 1.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),

            // Teknologi
            _buildSectionCard(
              theme: theme,
              scheme: scheme,
              title: 'Teknologi yang Digunakan',
              icon: Icons.code_rounded,
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _techStack.map((tech) {
                  return Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: scheme.surface,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: scheme.outlineVariant.withAlpha(140),
                      ),
                    ),
                    child: Text(
                      tech,
                      style: theme.textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 20),

            Text(
              'Tugas Besar Mata Kuliah Pemrograman IV (Pemrograman Mobile)\nSemester 5 • D4 Teknik Informatika\nUniversitas Logistik dan Bisnis Internasional (ULBI) • 2026',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
                height: 1.45,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionCard({
    required ThemeData theme,
    required ColorScheme scheme,
    required String title,
    required IconData icon,
    required Widget child,
  }) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: scheme.outlineVariant.withAlpha(128)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 20, color: scheme.primary),
              const SizedBox(width: 8),
              Text(
                title,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}
