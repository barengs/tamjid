import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_theme.dart';
import '../../services/nearby_mosque_service.dart';

class _FaqEntry {
  final String category;
  final String question;
  final String answer;

  const _FaqEntry({
    required this.category,
    required this.question,
    required this.answer,
  });
}

class FaqScreen extends StatefulWidget {
  const FaqScreen({super.key});

  @override
  State<FaqScreen> createState() => _FaqScreenState();
}

class _FaqScreenState extends State<FaqScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  String _selectedCategory = 'Semua';

  static const List<String> _categories = [
    'Semua',
    'Akun',
    'Keuangan',
    'Santri',
    'Ibadah',
  ];

  static const List<_FaqEntry> _entries = [
    // Akun
    _FaqEntry(
      category: 'Akun',
      question: 'Bagaimana cara login ke aplikasi E-Panyeppen?',
      answer:
          'Wali santri dapat login menggunakan NIK, nomor HP yang terdaftar pada data wali di pesantren, atau alamat email beserta password akun Anda. Jika mengalami kendala login, silakan hubungi admin melalui WhatsApp.',
    ),
    _FaqEntry(
      category: 'Akun',
      question: 'Bagaimana cara mengubah profil atau password?',
      answer:
          'Buka tab Profil → Pengaturan Akun → pilih "Ubah Data Profil" untuk memperbarui nama, email, dan nomor telepon, atau pilih "Ganti Password" untuk memperbarui kata sandi login Anda.',
    ),
    _FaqEntry(
      category: 'Akun',
      question: 'Apakah data santri ikut terhapus jika saya memilih Hapus Akun?',
      answer:
          'Tidak. Menu "Hapus Akun" hanya menonaktifkan akun login aplikasi E-Panyeppen milik wali santri secara permanen. Data akademik, presensi, perizinan, dan catatan kepesantrenan santri tetap tersimpan aman di sistem pesantren.',
    ),
    // Keuangan
    _FaqEntry(
      category: 'Keuangan',
      question: 'Ke rekening mana transfer top-up & pembayaran dilakukan?',
      answer:
          'Pilih rekening sesuai program santri Anda:\n'
          '• Ma\'had Kubar: BSI 7352581048 a.n. BMS MA\'HAD KUBAR\n'
          '• Ma\'had Tibyan: BSI 7352551001 a.n. BMS MA\'HAD TIBYAN\n'
          'Pastikan nama penerima dan nominal transfer sudah sesuai sebelum mengunggah bukti transfer.',
    ),
    _FaqEntry(
      category: 'Keuangan',
      question: 'Berapa lama proses verifikasi bukti transfer top-up?',
      answer:
          'Pengajuan top-up atau pembayaran paket akan diperiksa oleh petugas keuangan pesantren (BMS). Anda dapat memantau status verifikasi melalui menu Riwayat Top-Up pada tab Keuangan.',
    ),
    _FaqEntry(
      category: 'Keuangan',
      question: 'Apa itu Add-On Infaq Pengembangan Aplikasi Pesantren?',
      answer:
          'Pada pembayaran paket pesantren, sistem menyertakan add-on otomatis Infaq Pengembangan Aplikasi Pesantren (dapat disesuaikan nominalnya atau dinonaktifkan sesuai keinginan) untuk mendukung pengembangan layanan digital E-Panyeppen.',
    ),
    _FaqEntry(
      category: 'Keuangan',
      question: 'Di mana saya bisa melihat saldo tabungan dan mutasi santri?',
      answer:
          'Buka tab Keuangan pada navigasi bawah untuk melihat ringkasan saldo tabungan santri, riwayat mutasi masuk/keluar, tagihan SPP, serta riwayat pengajuan top-up.',
    ),
    // Santri
    _FaqEntry(
      category: 'Santri',
      question: 'Bagaimana cara melihat biodata dan presensi KBM anak?',
      answer:
          'Buka tab Anak pada navigasi bawah, geser kartu santri jika memiliki lebih dari satu anak, lalu pilih tab Biodata atau Presensi. Data presensi KBM diambil langsung dari sistem Tarbiyah pesantren.',
    ),
    _FaqEntry(
      category: 'Santri',
      question: 'Bagaimana cara memantau perizinan dan catatan kamtib santri?',
      answer:
          'Pada tab Anak, pilih tombol cepat Kepesantrenan / Kamtib untuk melihat riwayat izin keluar/pulang serta catatan kedisiplinan santri yang tercatat di sistem pesantren.',
    ),
    _FaqEntry(
      category: 'Santri',
      question: 'Bagaimana cara melihat riwayat pendaftaran santri baru (PSB)?',
      answer:
          'Buka tab Profil → bagian Layanan → pilih "Pendaftaran PSB" untuk melihat status dan riwayat pendaftaran santri baru Anda.',
    ),
    // Ibadah
    _FaqEntry(
      category: 'Ibadah',
      question: 'Apakah kitab Sirrun Najah dan Majmu\' bisa dibaca tanpa internet?',
      answer:
          'Ya. Seluruh teks kitab Sirrun Najah Wa Salamah (Rahasia Sukses dan Selamat), Amalan Harian, Doa Orang Tua, dan Majmu\' tersimpan secara lokal di aplikasi sehingga dapat dibaca offline kapan saja.',
    ),
    _FaqEntry(
      category: 'Ibadah',
      question: 'Bagaimana cara mengaktifkan suara adzan dan jadwal di Top Bar?',
      answer:
          'Buka menu Jadwal Sholat dari Beranda, lalu aktifkan switch "Audio & Notifikasi Adzan" untuk pengingat suara adzan penuh dan switch "Tampilkan Jadwal di Top Bar" agar waktu sholat berikutnya tampil permanen dengan hitung mundur di status bar smartphone.',
    ),
    _FaqEntry(
      category: 'Ibadah',
      question: 'Standar perhitungan apa yang digunakan Jadwal Sholat?',
      answer:
          'Jadwal sholat dihitung menggunakan standar Kementerian Agama RI (Subuh 20°, Isya 18°, Ashar mazhab Syafi\'i, ihtiyat ±2 menit) sesuai kota atau koordinat GPS pilihan Anda.',
    ),
    _FaqEntry(
      category: 'Ibadah',
      question: 'Bagaimana cara mencari arah kiblat dan masjid terdekat?',
      answer:
          'Buka menu Kompas Kiblat dari Beranda. Fitur ini menampilkan arah Ka\'bah (real-time bila sensor kompas tersedia, atau mode statis) serta daftar masjid terdekat di sekitar lokasi Anda dengan tautan rute peta.',
    ),
  ];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _openAdminWhatsApp() async {
    const adminPhoneDisplay = '+62 851 1141 0197';
    const waUrl =
        'https://wa.me/6285111410197?text=Assalamu%27alaikum%20Admin%20E-Panyeppen%2C%20saya%20butuh%20bantuan.';
    final opened = await NearbyMosqueService.openExternalUrl(waUrl);
    if (!opened && mounted) {
      await Clipboard.setData(const ClipboardData(text: adminPhoneDisplay));
      if (!mounted) return;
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

  @override
  Widget build(BuildContext context) {
    final query = _searchQuery.trim().toLowerCase();
    final filtered = _entries.where((e) {
      if (_selectedCategory != 'Semua' && e.category != _selectedCategory) {
        return false;
      }
      if (query.isEmpty) return true;
      return e.question.toLowerCase().contains(query) ||
          e.answer.toLowerCase().contains(query) ||
          e.category.toLowerCase().contains(query);
    }).toList();

    return Scaffold(
      backgroundColor: AppTheme.slate50,
      appBar: AppBar(
        title: const Text('FAQ & Tanya Jawab'),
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
          TextField(
            controller: _searchController,
            onChanged: (val) => setState(() => _searchQuery = val),
            decoration: InputDecoration(
              hintText: 'Cari pertanyaan...',
              hintStyle:
                  const TextStyle(fontSize: 13, color: AppTheme.slate400),
              prefixIcon: const Icon(
                Icons.search_rounded,
                color: AppTheme.slate500,
                size: 20,
              ),
              suffixIcon: _searchQuery.isNotEmpty
                  ? IconButton(
                      icon: const Icon(
                        Icons.clear_rounded,
                        color: AppTheme.slate400,
                        size: 18,
                      ),
                      onPressed: () {
                        _searchController.clear();
                        setState(() => _searchQuery = '');
                      },
                    )
                  : null,
              filled: true,
              fillColor: Colors.white,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 12,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(6),
                borderSide: const BorderSide(color: AppTheme.slate200),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(6),
                borderSide: const BorderSide(color: AppTheme.slate200),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(6),
                borderSide:
                    const BorderSide(color: AppTheme.emerald600, width: 1.5),
              ),
            ),
          ),
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: _categories.map((cat) {
                final selected = _selectedCategory == cat;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(cat),
                    selected: selected,
                    onSelected: (_) => setState(() => _selectedCategory = cat),
                    selectedColor: AppTheme.emerald700,
                    backgroundColor: Colors.white,
                    side: BorderSide(
                      color:
                          selected ? AppTheme.emerald700 : AppTheme.slate200,
                    ),
                    labelStyle: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: selected ? Colors.white : AppTheme.slate700,
                    ),
                    showCheckmark: false,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(5),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 14),
          if (filtered.isEmpty)
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: AppTheme.slate200),
              ),
              child: const Column(
                children: [
                  Icon(
                    Icons.search_off_rounded,
                    size: 36,
                    color: AppTheme.slate400,
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Pertanyaan tidak ditemukan',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.slate700,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Coba gunakan kata kunci atau kategori lain.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 12, color: AppTheme.slate500),
                  ),
                ],
              ),
            )
          else
            ...filtered.map(
              (entry) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Material(
                  color: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(6),
                    side: const BorderSide(color: AppTheme.slate200),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Theme(
                    data: Theme.of(context)
                        .copyWith(dividerColor: Colors.transparent),
                    child: ExpansionTile(
                    tilePadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 4,
                    ),
                    childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
                    iconColor: AppTheme.emerald700,
                    collapsedIconColor: AppTheme.slate500,
                    title: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          margin: const EdgeInsets.only(bottom: 5),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: AppTheme.emerald50,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            entry.category,
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.emerald800,
                            ),
                          ),
                        ),
                        Text(
                          entry.question,
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.slate900,
                            height: 1.35,
                          ),
                        ),
                      ],
                    ),
                    children: [
                      const Divider(height: 1, color: AppTheme.slate100),
                      const SizedBox(height: 10),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          entry.answer,
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppTheme.slate600,
                            height: 1.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                ),
              ),
            ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppTheme.emerald50,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: AppTheme.emerald100),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Masih butuh bantuan?',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.emerald900,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Tim layanan E-Panyeppen siap membantu melalui WhatsApp di nomor +62 851 1141 0197.',
                  style: TextStyle(
                    fontSize: 12.2,
                    color: AppTheme.slate700,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  height: 42,
                  child: ElevatedButton.icon(
                    onPressed: _openAdminWhatsApp,
                    icon: const Icon(Icons.support_agent_rounded, size: 18),
                    label: const Text(
                      'Hubungi Admin via WhatsApp',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.emerald700,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(5),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
