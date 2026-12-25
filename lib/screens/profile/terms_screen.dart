import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_theme.dart';

class _TermsSection {
  final String number;
  final String title;
  final List<String> paragraphs;

  const _TermsSection({
    required this.number,
    required this.title,
    required this.paragraphs,
  });
}

class TermsScreen extends StatelessWidget {
  const TermsScreen({super.key});

  static const List<_TermsSection> _sections = [
    _TermsSection(
      number: '1',
      title: 'Ketentuan Umum & Penerimaan',
      paragraphs: [
        'Dengan mengakses dan menggunakan aplikasi E-Panyeppen (Aplikasi Wali Santri Pondok Pesantren Miftahul Ulum Panyeppen), Anda menyetujui seluruh syarat dan ketentuan yang berlaku ini.',
        'Aplikasi ini disediakan khusus bagi wali santri, orang tua, dan pengguna yang memiliki hubungan resmi dengan Pondok Pesantren Miftahul Ulum Panyeppen, Palengaan, Pamekasan, Madura.',
      ],
    ),
    _TermsSection(
      number: '2',
      title: 'Akun Wali Santri & Keamanan Akses',
      paragraphs: [
        'Anda wajib menjaga kerahasiaan data login (NIK, nomor HP, email, dan password). Seluruh aktivitas yang terjadi melalui akun Anda menjadi tanggung jawab pemilik akun.',
        'Apabila menemukan aktivitas mencurigakan atau lupa akses akun, segera ubah password atau hubungi admin resmi pesantren.',
      ],
    ),
    _TermsSection(
      number: '3',
      title: 'Layanan Informasi Santri',
      paragraphs: [
        'Aplikasi menampilkan informasi biodata, presensi KBM dari sistem Tarbiyah, perizinan keluar/pulang, catatan kedisiplinan (kamtib), serta riwayat pendaftaran santri baru (PSB).',
        'Pesantren berupaya menjaga keakuratan dan pembaruan data; jika terdapat ketidaksesuaian informasi, wali santri dipersilakan melakukan konfirmasi kepada pengurus atau admin pesantren.',
      ],
    ),
    _TermsSection(
      number: '4',
      title: 'Layanan Keuangan, Top-Up & Pembayaran Paket (BMS)',
      paragraphs: [
        'Seluruh transfer manual wajib dikirimkan hanya ke rekening resmi sesuai program santri:\n'
            '• Ma\'had Kubar: BSI 7352581048 a.n. BMS MA\'HAD KUBAR\n'
            '• Ma\'had Tibyan: BSI 7352551001 a.n. BMS MA\'HAD TIBYAN',
        'Pengajuan top-up maupun pembayaran paket diproses setelah verifikasi bukti transfer oleh petugas Bank Mini Santri (BMS). Pada pembayaran paket disertakan opsi add-on otomatis Infaq Pengembangan Aplikasi Pesantren yang dapat disesuaikan atau dinonaktifkan.',
      ],
    ),
    _TermsSection(
      number: '5',
      title: 'Fitur Ibadah, Audio Adzan & Akses Lokasi',
      paragraphs: [
        'Fitur Jadwal Sholat menggunakan kalkulasi standar Kementerian Agama RI sesuai kota pilihan atau izin lokasi GPS perangkat. Pengguna dapat mengaktifkan pengingat audio adzan dan tampilan jadwal permanen di top bar sesuai kebutuhan.',
        'Akses lokasi hanya digunakan di perangkat untuk perhitungan jadwal sholat, arah kiblat, dan pencarian masjid terdekat.',
      ],
    ),
    _TermsSection(
      number: '6',
      title: 'Privasi Data & Penghapusan Akun',
      paragraphs: [
        'Data pribadi wali santri dan santri hanya digunakan untuk kepentingan layanan pendidikan, kepesantrenan, komunikasi resmi, dan administrasi keuangan di lingkungan Pondok Pesantren Miftahul Ulum Panyeppen.',
        'Wali santri dapat mengajukan penghapusan akun login kapan saja melalui menu Profil → Pengaturan Akun → Hapus Akun dengan konfirmasi password. Penghapusan akun tidak menghilangkan arsip akademik atau administrasi santri di sistem pesantren.',
      ],
    ),
    _TermsSection(
      number: '7',
      title: 'Larangan Penyalahgunaan & Hak Cipta Konten',
      paragraphs: [
        'Pengguna dilarang menyalahgunakan akses aplikasi, memanipulasi bukti transaksi, mencoba mengakses data milik wali santri lain, atau mendistribusikan ulang konten resmi tanpa izin.',
        'Seluruh naskah kitab, doa, silsilah, identitas visual, dan materi di dalam aplikasi merupakan milik atau dikelola oleh Pondok Pesantren Miftahul Ulum Panyeppen.',
      ],
    ),
    _TermsSection(
      number: '8',
      title: 'Perubahan Ketentuan & Kontak Resmi',
      paragraphs: [
        'Pesantren berhak memperbarui syarat dan ketentuan ini sewaktu-waktu guna menyesuaikan perkembangan layanan. Pembaruan akan diinformasikan melalui aplikasi.',
        'Kontak resmi:\n'
            'Pondok Pesantren Miftahul Ulum Panyeppen\n'
            'Jl. Poto\'an Laok, Kec. Palengaan, KM. 11 Pamekasan 69362\n'
            'WhatsApp Admin: +62 851 1141 0197',
      ],
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.slate50,
      appBar: AppBar(
        title: const Text('Syarat & Ketentuan'),
        backgroundColor: AppTheme.emerald700,
        foregroundColor: Colors.white,
        iconTheme: const IconThemeData(color: Colors.white),
        titleTextStyle: const TextStyle(
          color: Colors.white,
          fontSize: 18,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.2,
        ),
        systemOverlayStyle: SystemUiOverlayStyle.light,
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [AppTheme.emerald800, AppTheme.emerald600],
            ),
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [AppTheme.emerald900, AppTheme.emerald700],
              ),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Row(
              children: [
                Image.asset(
                  'assets/logo.png',
                  width: 48,
                  height: 48,
                  fit: BoxFit.contain,
                ),
                const SizedBox(width: 14),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Syarat & Ketentuan Penggunaan',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                      SizedBox(height: 3),
                      Text(
                        'E-Panyeppen • Pondok Pesantren Miftahul Ulum Panyeppen',
                        style: TextStyle(
                          fontSize: 11.5,
                          color: Colors.white70,
                          height: 1.3,
                        ),
                      ),
                      SizedBox(height: 6),
                      Text(
                        'Pembaruan terakhir: Desember 2026',
                        style: TextStyle(
                          fontSize: 10.8,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFFFEF9C3),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          ..._sections.map(
            (section) => Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(15),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: AppTheme.slate200),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 24,
                        height: 24,
                        decoration: BoxDecoration(
                          color: AppTheme.emerald50,
                          borderRadius: BorderRadius.circular(5),
                          border: Border.all(color: AppTheme.emerald100),
                        ),
                        child: Center(
                          child: Text(
                            section.number,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.emerald800,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          section.title,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.slate900,
                            height: 1.35,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  for (var i = 0; i < section.paragraphs.length; i++) ...[
                    if (i > 0) const SizedBox(height: 8),
                    Text(
                      section.paragraphs[i],
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppTheme.slate600,
                        height: 1.5,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
