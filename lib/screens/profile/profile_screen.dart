import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/notifications/fcm_service.dart';
import '../../core/theme/app_theme.dart';
import '../../providers/auth_provider.dart';
import '../../providers/finance_provider.dart';
import '../../providers/kesantrian_provider.dart';
import '../../providers/student_provider.dart';
import '../../services/nearby_mosque_service.dart';
import '../../widgets/guardian_card_widget.dart';
import '../../widgets/parent_photo_picker.dart';
import '../registration/history_screen.dart';
import 'edit_profile_screen.dart';
import 'faq_screen.dart';
import 'terms_screen.dart';

/// Halaman Profil Wali Santri (Tab ke-4 pada bottom navigation)
class ProfileScreen extends StatelessWidget {
  final VoidCallback onLogout;

  const ProfileScreen({super.key, required this.onLogout});

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    final studentProvider = context.watch<StudentProvider>();
    final user = authProvider.currentUser;
    final profile = user?.profile;

    final fullName = (profile != null && profile.fullName.isNotEmpty)
        ? profile.fullName
        : (user?.name.isNotEmpty == true ? user!.name : 'Wali Santri');

    final initial = fullName.isNotEmpty ? fullName[0].toUpperCase() : 'W';

    return Scaffold(
      backgroundColor: AppTheme.slate50,
      body: CustomScrollView(
        slivers: [
          // Header Profil
          SliverToBoxAdapter(
            child: Container(
              width: double.infinity,
              padding: EdgeInsets.only(
                top: MediaQuery.of(context).padding.top + 20,
                left: 20,
                right: 20,
                bottom: 28,
              ),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [AppTheme.emerald800, AppTheme.emerald600],
                ),
                borderRadius: const BorderRadius.only(
                  bottomLeft: Radius.circular(30),
                  bottomRight: Radius.circular(30),
                ),
              ),
              child: Column(
                children: [
                  _ProfileHeaderAvatar(
                    photoUrl: profile?.photoUrl,
                    initial: initial,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    fullName,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 6),
                  if (profile?.nik != null && profile!.nik!.isNotEmpty)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        'NIK: ${profile.nik}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),

          SliverPadding(
            padding: const EdgeInsets.all(20),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                // 1. Kartu Tanda Wali Santri Digital
                if (profile != null) ...[
                  GuardianCardWidget(
                    profile: profile,
                    students: studentProvider.students,
                    cardSetting: studentProvider.cardSetting,
                  ),
                  const SizedBox(height: 20),
                ],

                // 2. Informasi Akun
                _SectionCard(
                  title: 'Informasi Akun',
                  action: TextButton.icon(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const EditProfileScreen(initialTab: 0),
                        ),
                      );
                    },
                    icon: const Icon(Icons.edit_outlined, size: 16),
                    label: const Text('Edit'),
                    style: TextButton.styleFrom(
                      foregroundColor: AppTheme.emerald600,
                      textStyle: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                      visualDensity: VisualDensity.compact,
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    ),
                  ),
                  children: [
                    _InfoRow(
                      icon: Icons.person_outline_rounded,
                      label: 'Nama Lengkap',
                      value: fullName,
                    ),
                    _InfoRow(
                      icon: Icons.badge_outlined,
                      label: 'NIK',
                      value: profile?.nik ?? '-',
                    ),
                    _InfoRow(
                      icon: Icons.email_outlined,
                      label: 'Email',
                      value: user?.email ?? '-',
                    ),
                    _InfoRow(
                      icon: Icons.phone_outlined,
                      label: 'No. Telepon',
                      value: profile?.phone ?? '-',
                      isLast: true,
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // 3. Pengaturan Akun
                _SectionCard(
                  title: 'Pengaturan Akun',
                  children: [
                    _MenuRow(
                      icon: Icons.person_outline_rounded,
                      label: 'Ubah Data Profil',
                      subtitle: 'Perbarui nama, email, dan no. telepon',
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const EditProfileScreen(initialTab: 0),
                          ),
                        );
                      },
                    ),
                    _MenuRow(
                      icon: Icons.lock_outline_rounded,
                      label: 'Ganti Password',
                      subtitle: 'Perbarui kata sandi login Anda',
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const EditProfileScreen(initialTab: 1),
                          ),
                        );
                      },
                    ),
                    _MenuRow(
                      icon: Icons.delete_forever_outlined,
                      label: 'Hapus Akun',
                      subtitle: 'Hapus akun akses aplikasi E-Panyeppen Anda',
                      isDanger: true,
                      isLast: true,
                      onTap: () => _showDeleteAccountDialog(context, authProvider),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Layanan
                _SectionCard(
                  title: 'Layanan',
                  children: [
                    _MenuRow(
                      icon: Icons.how_to_reg_rounded,
                      label: 'Pendaftaran PSB',
                      subtitle: 'Riwayat pendaftaran santri baru',
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const RegistrationHistoryScreen(),
                          ),
                        );
                      },
                    ),
                    _MenuRow(
                      icon: Icons.notifications_none_rounded,
                      label: 'Notifikasi',
                      subtitle: 'Daftar pemberitahuan aplikasi',
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const _DummyNotifScreen(),
                          ),
                        );
                      },
                    ),
                    _MenuRow(
                      icon: Icons.help_outline_rounded,
                      label: 'FAQ (Tanya Jawab)',
                      subtitle: 'Pertanyaan umum seputar aplikasi E-Panyeppen',
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const FaqScreen(),
                          ),
                        );
                      },
                    ),
                    _MenuRow(
                      icon: Icons.description_outlined,
                      label: 'Syarat & Ketentuan',
                      subtitle:
                          'Ketentuan penggunaan layanan & privasi E-Panyeppen',
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const TermsScreen(),
                          ),
                        );
                      },
                    ),
                    _MenuRow(
                      icon: Icons.support_agent_rounded,
                      label: 'Hubungi Admin (WhatsApp)',
                      subtitle: '+62 851 1141 0197 • Layanan Bantuan E-Panyeppen',
                      onTap: () => _openAdminWhatsApp(context),
                      isLast: true,
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Tentang Aplikasi
                _SectionCard(
                  title: 'Tentang Aplikasi',
                  children: [
                    _InfoRow(
                      icon: Icons.mosque_rounded,
                      label: 'Aplikasi',
                      value: 'E-Panyeppen v1.0.0',
                    ),
                    _InfoRow(
                      icon: Icons.local_hospital_outlined,
                      label: 'Fungsi Push',
                      value: PushNotificationService().fcmToken != null
                          ? 'Aktif'
                          : 'Tidak aktif',
                      isLast: true,
                    ),
                  ],
                ),
                const SizedBox(height: 20),

                // Tombol Logout
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton.icon(
                    onPressed: () => _confirmLogout(context, authProvider),
                    icon: const Icon(Icons.logout_rounded, size: 18),
                    label: const Text(
                      'Keluar dari Akun',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.rose500,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                  ),
                ),
              ]),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _openAdminWhatsApp(BuildContext context) async {
    const adminPhoneDisplay = '+62 851 1141 0197';
    const waUrl =
        'https://wa.me/6285111410197?text=Assalamu%27alaikum%20Admin%20E-Panyeppen%2C%20saya%20butuh%20bantuan.';
    final opened = await NearbyMosqueService.openExternalUrl(waUrl);
    if (!opened && context.mounted) {
      await Clipboard.setData(const ClipboardData(text: adminPhoneDisplay));
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'WhatsApp tidak dapat dibuka. Nomor admin $adminPhoneDisplay telah disalin.',
          ),
          backgroundColor: AppTheme.emerald700,
        ),
      );
    }
  }

  void _showDeleteAccountDialog(
    BuildContext context,
    AuthProvider authProvider,
  ) {
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _DeleteAccountDialog(
        authProvider: authProvider,
        onDeleted: () {
          context.read<StudentProvider>().reset();
          context.read<FinanceProvider>().reset();
          context.read<KesantrianProvider>().reset();
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Akun Anda berhasil dihapus.'),
              backgroundColor: AppTheme.emerald700,
            ),
          );
          onLogout();
        },
      ),
    );
  }

  void _confirmLogout(BuildContext context, AuthProvider authProvider) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
        title: const Text('Keluar dari Akun?'),
        content: const Text(
          'Anda akan keluar dari aplikasi E-Panyeppen dan perlu login kembali.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () {
              // Reset state seluruh provider sebelum logout
              context.read<StudentProvider>().reset();
              context.read<FinanceProvider>().reset();
              context.read<KesantrianProvider>().reset();
              Navigator.of(ctx).pop();
              onLogout();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.rose500,
              foregroundColor: Colors.white,
            ),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
  }
}

class _ProfileHeaderAvatar extends StatefulWidget {
  final String? photoUrl;
  final String initial;

  const _ProfileHeaderAvatar({
    required this.photoUrl,
    required this.initial,
  });

  @override
  State<_ProfileHeaderAvatar> createState() => _ProfileHeaderAvatarState();
}

class _ProfileHeaderAvatarState extends State<_ProfileHeaderAvatar> {
  bool _isUploading = false;

  @override
  Widget build(BuildContext context) {
    return buildParentAvatar(
      photoUrl: widget.photoUrl,
      initial: widget.initial,
      radius: 38,
      isUploading: _isUploading,
      onEditTap: () {
        final auth = context.read<AuthProvider>();
        pickAndUploadParentPhoto(
          context: context,
          onUpload: (path) => auth.updateParentPhoto(filePath: path),
          onUploadingChanged: (val) {
            if (mounted) {
              setState(() => _isUploading = val);
            }
          },
        );
      },
    );
  }
}

class _SectionCard extends StatelessWidget {
  final String title;
  final Widget? action;
  final List<Widget> children;

  const _SectionCard({
    required this.title,
    this.action,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: AppTheme.slate200),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.slate900,
                ),
              ),
              ?action,
            ],
          ),
          const SizedBox(height: 8),
          ...children,
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final bool isLast;

  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
    this.isLast = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 11),
      decoration: BoxDecoration(
        border: isLast
            ? null
            : const Border(
                bottom: BorderSide(color: AppTheme.slate100, width: 1),
              ),
      ),
      child: Row(
        children: [
          Icon(icon, size: 19, color: AppTheme.emerald600),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 13,
                color: AppTheme.slate600,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppTheme.slate900,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MenuRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String subtitle;
  final VoidCallback onTap;
  final bool isLast;
  final bool isDanger;

  const _MenuRow({
    required this.icon,
    required this.label,
    required this.subtitle,
    required this.onTap,
    this.isLast = false,
    this.isDanger = false,
  });

  @override
  Widget build(BuildContext context) {
    final accentColor = isDanger ? AppTheme.rose500 : AppTheme.teal600;
    final labelColor = isDanger ? AppTheme.rose500 : AppTheme.slate900;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(5),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            border: isLast
                ? null
                : const Border(
                    bottom: BorderSide(color: AppTheme.slate100, width: 1),
                  ),
          ),
          child: Row(
            children: [
              isDanger
                  ? Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        color: AppTheme.rose500.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(5),
                      ),
                      child: Icon(icon, size: 18, color: accentColor),
                    )
                  : Icon(icon, size: 19, color: accentColor),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: labelColor,
                      ),
                    ),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppTheme.slate500,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                size: 20,
                color: AppTheme.slate400,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Placeholder notifikasi — mengarahkan ke NotificationScreen
class _DeleteAccountDialog extends StatefulWidget {
  final AuthProvider authProvider;
  final VoidCallback onDeleted;

  const _DeleteAccountDialog({
    required this.authProvider,
    required this.onDeleted,
  });

  @override
  State<_DeleteAccountDialog> createState() => _DeleteAccountDialogState();
}

class _DeleteAccountDialogState extends State<_DeleteAccountDialog> {
  final _passwordController = TextEditingController();
  final _reasonController = TextEditingController();

  bool _obscurePassword = true;
  bool _confirmed = false;
  bool _isSubmitting = false;
  String? _errorText;

  @override
  void dispose() {
    _passwordController.dispose();
    _reasonController.dispose();
    super.dispose();
  }

  bool get _canSubmit =>
      !_isSubmitting && _confirmed && _passwordController.text.isNotEmpty;

  Future<void> _submit() async {
    if (!_canSubmit) return;
    setState(() {
      _isSubmitting = true;
      _errorText = null;
    });

    final error = await widget.authProvider.deleteAccount(
      password: _passwordController.text,
      reason: _reasonController.text,
    );

    if (!mounted) return;

    if (error != null) {
      setState(() {
        _isSubmitting = false;
        _errorText = error;
      });
      return;
    }

    Navigator.of(context).pop();
    widget.onDeleted();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
      titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
      contentPadding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
      actionsPadding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
      title: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: AppTheme.rose500.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(5),
            ),
            child: const Icon(
              Icons.warning_amber_rounded,
              color: AppTheme.rose500,
              size: 20,
            ),
          ),
          const SizedBox(width: 10),
          const Expanded(
            child: Text(
              'Hapus Akun?',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: AppTheme.slate900,
              ),
            ),
          ),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppTheme.rose500.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(5),
                border: Border.all(
                  color: AppTheme.rose500.withValues(alpha: 0.25),
                ),
              ),
              child: const Text(
                'Akun login E-Panyeppen Anda akan dinonaktifkan secara permanen. '
                'Data akademik dan kepesantrenan santri tetap tersimpan aman di sistem pesantren.',
                style: TextStyle(
                  fontSize: 12,
                  color: AppTheme.slate700,
                  height: 1.4,
                ),
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _passwordController,
              obscureText: _obscurePassword,
              enabled: !_isSubmitting,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                labelText: 'Konfirmasi Password',
                hintText: 'Masukkan password akun Anda',
                isDense: true,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(5),
                ),
                suffixIcon: IconButton(
                  tooltip: _obscurePassword
                      ? 'Tampilkan password'
                      : 'Sembunyikan password',
                  icon: Icon(
                    _obscurePassword
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                    size: 18,
                  ),
                  onPressed: () =>
                      setState(() => _obscurePassword = !_obscurePassword),
                ),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _reasonController,
              enabled: !_isSubmitting,
              maxLines: 2,
              maxLength: 500,
              decoration: InputDecoration(
                labelText: 'Alasan penghapusan (opsional)',
                hintText: 'Contoh: Sudah tidak digunakan / ganti akun',
                isDense: true,
                counterText: '',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(5),
                ),
              ),
            ),
            const SizedBox(height: 8),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              dense: true,
              controlAffinity: ListTileControlAffinity.leading,
              activeColor: AppTheme.rose500,
              value: _confirmed,
              onChanged: _isSubmitting
                  ? null
                  : (val) => setState(() => _confirmed = val == true),
              title: const Text(
                'Saya memahami bahwa penghapusan akun ini bersifat permanen.',
                style: TextStyle(
                  fontSize: 11.8,
                  color: AppTheme.slate700,
                  height: 1.3,
                ),
              ),
            ),
            if (_errorText != null) ...[
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppTheme.rose500.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(5),
                  border: Border.all(
                    color: AppTheme.rose500.withValues(alpha: 0.35),
                  ),
                ),
                child: Text(
                  _errorText!,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.rose500,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSubmitting ? null : () => Navigator.of(context).pop(),
          child: const Text('Batal'),
        ),
        ElevatedButton(
          onPressed: _canSubmit ? _submit : null,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppTheme.rose500,
            foregroundColor: Colors.white,
            disabledBackgroundColor: AppTheme.slate200,
            disabledForegroundColor: AppTheme.slate400,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(5),
            ),
          ),
          child: _isSubmitting
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Text(
                  'Hapus Akun',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
        ),
      ],
    );
  }
}

class _DummyNotifScreen extends StatelessWidget {
  const _DummyNotifScreen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Notifikasi')),
      body: const Center(child: Text('Memuat notifikasi...')),
    );
  }
}
