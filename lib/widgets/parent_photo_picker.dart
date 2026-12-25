import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../core/theme/app_theme.dart';

/// Menampilkan pilihan sumber foto (Kamera / Galeri), mengunggah foto ke server,
/// lalu menampilkan notifikasi sukses atau error.
Future<void> pickAndUploadParentPhoto({
  required BuildContext context,
  required Future<String?> Function(String filePath) onUpload,
  required ValueChanged<bool> onUploadingChanged,
  VoidCallback? onSuccess,
}) async {
  final source = await showModalBottomSheet<ImageSource>(
    context: context,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(6)),
    ),
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Pilih Sumber Foto Wali',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppTheme.slate800,
              ),
            ),
            const SizedBox(height: 14),
            ListTile(
              leading: const CircleAvatar(
                backgroundColor: AppTheme.emerald50,
                child: Icon(
                  Icons.camera_alt_rounded,
                  color: AppTheme.emerald600,
                ),
              ),
              title: const Text(
                'Kamera',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              onTap: () => Navigator.pop(ctx, ImageSource.camera),
            ),
            ListTile(
              leading: const CircleAvatar(
                backgroundColor: AppTheme.emerald50,
                child: Icon(
                  Icons.photo_library_rounded,
                  color: AppTheme.emerald600,
                ),
              ),
              title: const Text(
                'Galeri Foto',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              onTap: () => Navigator.pop(ctx, ImageSource.gallery),
            ),
          ],
        ),
      ),
    ),
  );

  if (source == null || !context.mounted) return;

  try {
    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: source,
      maxWidth: 1200,
      maxHeight: 1200,
      imageQuality: 85,
    );
    if (picked == null || !context.mounted) return;

    onUploadingChanged(true);
    final error = await onUpload(picked.path);
    if (!context.mounted) return;
    onUploadingChanged(false);

    if (error == null) {
      onSuccess?.call();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Row(
            children: [
              Icon(Icons.check_circle_rounded, color: Colors.white, size: 20),
              SizedBox(width: 10),
              Expanded(child: Text('Foto wali berhasil diperbarui.')),
            ],
          ),
          backgroundColor: AppTheme.emerald600,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(
                Icons.error_outline_rounded,
                color: Colors.white,
                size: 20,
              ),
              const SizedBox(width: 10),
              Expanded(child: Text(error)),
            ],
          ),
          backgroundColor: AppTheme.rose500,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
        ),
      );
    }
  } catch (e) {
    if (!context.mounted) return;
    onUploadingChanged(false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Gagal memilih foto: $e'),
        backgroundColor: AppTheme.rose500,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
      ),
    );
  }
}

/// Avatar foto profil wali dengan fallback huruf inisial, overlay loading,
/// dan tombol badge kamera opsional untuk mengganti foto.
Widget buildParentAvatar({
  required String? photoUrl,
  required String initial,
  double radius = 38,
  bool isUploading = false,
  VoidCallback? onEditTap,
  Color? backgroundColor,
  Color foregroundColor = Colors.white,
}) {
  final diameter = radius * 2;
  final fallback = Center(
    child: Text(
      initial.isNotEmpty ? initial[0].toUpperCase() : 'W',
      style: TextStyle(
        fontSize: radius * 0.82,
        fontWeight: FontWeight.w900,
        color: foregroundColor,
      ),
    ),
  );

  final avatarCircle = Container(
    width: diameter,
    height: diameter,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: backgroundColor ?? Colors.white.withValues(alpha: 0.16),
      border: Border.all(
        color: Colors.white.withValues(alpha: 0.5),
        width: 2,
      ),
    ),
    child: ClipOval(
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (photoUrl != null && photoUrl.isNotEmpty)
            Image.network(
              photoUrl,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => fallback,
            )
          else
            fallback,
          if (isUploading)
            Container(
              color: Colors.black.withValues(alpha: 0.45),
              child: const Center(
                child: SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.2,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
        ],
      ),
    ),
  );

  if (onEditTap == null) {
    return avatarCircle;
  }

  return Stack(
    clipBehavior: Clip.none,
    children: [
      GestureDetector(
        onTap: isUploading ? null : onEditTap,
        child: avatarCircle,
      ),
      Positioned(
        right: -2,
        bottom: -2,
        child: Tooltip(
          message: 'Ubah Foto Wali',
          child: Material(
            color: AppTheme.emerald700,
            shape: CircleBorder(
              side: BorderSide(color: Colors.white, width: 2),
            ),
            elevation: 2,
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: isUploading ? null : onEditTap,
              child: const Padding(
                padding: EdgeInsets.all(6),
                child: Icon(
                  Icons.camera_alt_rounded,
                  size: 14,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ),
      ),
    ],
  );
}
