import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:kosku_app/providers/auth_provider.dart';
import 'package:kosku_app/views/widgets/user_avatar.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';

Future<void> showEditProfileSheet(BuildContext context) {
  final colorScheme = Theme.of(context).colorScheme;
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: colorScheme.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    clipBehavior: Clip.antiAlias,
    builder: (_) => const EditProfileSheet(),
  );
}

enum _PhotoAction { gallery, camera, remove }

class EditProfileSheet extends StatefulWidget {
  const EditProfileSheet({super.key});

  @override
  State<EditProfileSheet> createState() => _EditProfileSheetState();
}

class _EditProfileSheetState extends State<EditProfileSheet> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _imagePicker = ImagePicker();

  String? _previewAvatarPath;
  XFile? _pickedImage;
  bool _removeAvatar = false;
  bool _isSaving = false;
  bool _isPicking = false;

  @override
  void initState() {
    super.initState();
    final auth = context.read<AuthProvider>();
    _nameController.text = auth.displayName;
    _previewAvatarPath = auth.avatarPath;
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _showMessage(String message, {bool isError = false}) {
    if (!mounted) return;
    final colorScheme = Theme.of(context).colorScheme;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: isError
              ? colorScheme.errorContainer
              : colorScheme.primary,
          content: Text(
            message,
            style: TextStyle(
              color: isError
                  ? colorScheme.onErrorContainer
                  : colorScheme.onPrimary,
            ),
          ),
        ),
      );
  }

  Future<_PhotoAction?> _showPhotoActions() {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final canRemove = _previewAvatarPath != null || _pickedImage != null;

    return showModalBottomSheet<_PhotoAction>(
      context: context,
      backgroundColor: colorScheme.surface,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: Icon(
                Icons.photo_library_outlined,
                color: colorScheme.primary,
              ),
              title: Text(
                'Pilih dari Galeri',
                style: TextStyle(color: colorScheme.onSurface),
              ),
              onTap: () => Navigator.pop(sheetContext, _PhotoAction.gallery),
            ),
            ListTile(
              leading: Icon(
                Icons.photo_camera_outlined,
                color: colorScheme.primary,
              ),
              title: Text(
                'Ambil dari Kamera',
                style: TextStyle(color: colorScheme.onSurface),
              ),
              onTap: () => Navigator.pop(sheetContext, _PhotoAction.camera),
            ),
            if (canRemove)
              ListTile(
                leading: Icon(
                  Icons.delete_outline_rounded,
                  color: colorScheme.error,
                ),
                title: Text(
                  'Hapus Foto',
                  style: TextStyle(color: colorScheme.error),
                ),
                onTap: () => Navigator.pop(sheetContext, _PhotoAction.remove),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _selectPhoto() async {
    if (_isPicking || _isSaving) return;
    if (kIsWeb) {
      _showMessage(
        'Ganti foto profil hanya tersedia di aplikasi mobile atau desktop.',
        isError: true,
      );
      return;
    }

    final action = await _showPhotoActions();
    if (!mounted || action == null) return;
    if (action == _PhotoAction.remove) {
      setState(() {
        _pickedImage = null;
        _previewAvatarPath = null;
        _removeAvatar = true;
      });
      return;
    }

    setState(() => _isPicking = true);
    try {
      final image = await _imagePicker.pickImage(
        source: action == _PhotoAction.gallery
            ? ImageSource.gallery
            : ImageSource.camera,
        maxWidth: 512,
        maxHeight: 512,
        imageQuality: 80,
      );
      if (!mounted || image == null) return;
      setState(() {
        _pickedImage = image;
        _previewAvatarPath = image.path;
        _removeAvatar = false;
      });
    } on PlatformException catch (error) {
      if (!mounted) return;
      final errorCode = error.code.toLowerCase();
      final permissionDenied =
          errorCode.contains('permission') || errorCode.contains('denied');
      final message = permissionDenied
          ? 'Izin kamera atau galeri ditolak. Periksa pengaturan perangkat.'
          : 'Foto tidak dapat dibuka. Coba pilih sumber foto lain.';
      _showMessage(message, isError: true);
    } on Exception {
      if (!mounted) return;
      _showMessage(
        'Terjadi kendala saat memilih foto. Silakan coba lagi.',
        isError: true,
      );
    } finally {
      if (mounted) setState(() => _isPicking = false);
    }
  }

  Future<String> _copyPickedImage(XFile image) async {
    final safeUsername = context.read<AuthProvider>().username.replaceAll(
      RegExp(r'[^a-zA-Z0-9_-]'),
      '_',
    );
    final documents = await getApplicationDocumentsDirectory();
    final avatarsDirectory = Directory(p.join(documents.path, 'avatars'));
    await avatarsDirectory.create(recursive: true);

    final timestamp = DateTime.now().microsecondsSinceEpoch;
    var destination = File(
      p.join(avatarsDirectory.path, '${safeUsername}_$timestamp.jpg'),
    );
    var suffix = 1;
    while (await destination.exists()) {
      destination = File(
        p.join(
          avatarsDirectory.path,
          '${safeUsername}_${timestamp}_$suffix.jpg',
        ),
      );
      suffix++;
    }

    await destination.writeAsBytes(await image.readAsBytes(), flush: true);
    return destination.path;
  }

  Future<void> _deleteCopiedImage(String? path) async {
    if (path == null) return;
    try {
      await File(path).delete();
    } on FileSystemException {
      if (mounted) {
        _showMessage(
          'Foto baru tidak tersimpan dan file sementara gagal dibersihkan.',
          isError: true,
        );
      }
    }
  }

  Future<void> _saveProfile() async {
    if (_isSaving || !_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() => _isSaving = true);

    String? copiedAvatarPath;
    var shouldClose = false;
    var resultMessage = 'Profil berhasil diperbarui.';
    var resultIsError = false;

    try {
      final auth = context.read<AuthProvider>();
      if (_pickedImage != null) {
        copiedAvatarPath = await _copyPickedImage(_pickedImage!);
      }
      final error = await auth.updateProfile(
        displayName: _nameController.text,
        avatarPath: copiedAvatarPath,
        removeAvatar: _removeAvatar,
      );
      if (error != null) {
        if (error.startsWith('Profil tersimpan,')) {
          resultMessage = error;
          resultIsError = true;
          shouldClose = true;
        } else {
          await _deleteCopiedImage(copiedAvatarPath);
          if (mounted) _showMessage(error, isError: true);
        }
      } else {
        shouldClose = true;
      }
    } on PlatformException {
      await _deleteCopiedImage(copiedAvatarPath);
      if (mounted) {
        _showMessage(
          'Penyimpanan foto tidak tersedia. Silakan coba lagi.',
          isError: true,
        );
      }
    } on FileSystemException {
      await _deleteCopiedImage(copiedAvatarPath);
      if (mounted) {
        _showMessage('Foto gagal disimpan. Silakan coba lagi.', isError: true);
      }
    } on Exception {
      await _deleteCopiedImage(copiedAvatarPath);
      if (mounted) {
        _showMessage(
          'Profil gagal disimpan. Silakan coba lagi.',
          isError: true,
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }

    if (shouldClose && mounted) {
      final messenger = ScaffoldMessenger.of(context);
      final colorScheme = Theme.of(context).colorScheme;
      final snackBar = SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: resultIsError
            ? colorScheme.errorContainer
            : colorScheme.primary,
        content: Text(
          resultMessage,
          style: TextStyle(
            color: resultIsError
                ? colorScheme.onErrorContainer
                : colorScheme.onPrimary,
          ),
        ),
      );
      Navigator.of(context).pop();
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(snackBar);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final auth = context.watch<AuthProvider>();
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return AnimatedPadding(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOutCubic,
      padding: EdgeInsets.only(bottom: bottomInset),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 20),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Column(
                    children: [
                      ValueListenableBuilder<TextEditingValue>(
                        valueListenable: _nameController,
                        builder: (context, value, _) => UserAvatar(
                          displayName: value.text.trim().isEmpty
                              ? auth.displayName
                              : value.text,
                          avatarPath: _previewAvatarPath,
                          radius: 52,
                          showEditBadge: true,
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextButton.icon(
                        onPressed: _isPicking || _isSaving
                            ? null
                            : _selectPhoto,
                        icon: Icon(
                          Icons.add_a_photo_outlined,
                          color: colorScheme.primary,
                        ),
                        label: Text(
                          _isPicking ? 'Memuat foto...' : 'Ganti foto',
                          style: TextStyle(color: colorScheme.primary),
                        ),
                      ),
                      if (kIsWeb)
                        Text(
                          'Unggah foto tersedia di aplikasi mobile atau desktop.',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Edit Profil',
                  style: theme.textTheme.titleLarge?.copyWith(
                    color: colorScheme.onSurface,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Nama Panggilan',
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: colorScheme.onSurface,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _nameController,
                  enabled: !_isSaving,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.done,
                  maxLength: 30,
                  inputFormatters: [LengthLimitingTextInputFormatter(30)],
                  decoration: InputDecoration(
                    hintText: 'Masukkan nama panggilan',
                    filled: true,
                    fillColor: colorScheme.surfaceContainerHighest,
                    prefixIcon: Icon(
                      Icons.badge_outlined,
                      color: colorScheme.onSurfaceVariant,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide.none,
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide(
                        color: colorScheme.primary,
                        width: 1.6,
                      ),
                    ),
                  ),
                  validator: (value) {
                    final name = value?.trim() ?? '';
                    if (name.isEmpty) return 'Nama panggilan wajib diisi.';
                    if (name.length > 30) {
                      return 'Nama panggilan maksimal 30 karakter.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 4),
                Text(
                  '@${auth.username}',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 22),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _isSaving
                            ? null
                            : () => Navigator.of(context).pop(),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: colorScheme.primary,
                          side: BorderSide(color: colorScheme.outline),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                        child: const Text('Batal'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton(
                        onPressed: _isSaving ? null : _saveProfile,
                        style: FilledButton.styleFrom(
                          backgroundColor: colorScheme.primary,
                          foregroundColor: colorScheme.onPrimary,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                        child: _isSaving
                            ? SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: colorScheme.onPrimary,
                                ),
                              )
                            : const Text('Simpan Perubahan'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
