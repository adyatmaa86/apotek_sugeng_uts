import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../controllers/auth_controller.dart';
import '../controllers/profil_controller.dart';
import '../controllers/riwayat_pesanan_controller.dart';
import '../utils/url_berkas.dart';
import '../widgets/nav_bar_bawah.dart';
import 'login_screen.dart';
import 'riwayat_pesanan_screen.dart';

/// Halaman akun: profil saat login, ajakan masuk saat belum login.
/// Menggunakan GetX [ProfilController] dan [AuthController] reaktif penuh tanpa setState.
class ProfilScreen extends StatelessWidget {
  const ProfilScreen({super.key});

  Future<void> _masuk(BuildContext context) async {
    final berhasil = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (context) => const LoginScreen()),
    );
    if (berhasil == true && context.mounted) {
      Navigator.pop(context, true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = ProfilController.to;

    return Scaffold(
      extendBody: true,
      backgroundColor: const Color(0xFFF8FAFC),
      body: SafeArea(
        bottom: false,
        child: ListenableBuilder(
          listenable: Listenable.merge([
            AuthController.to.pengguna,
            ctrl.sedangSimpanFoto,
            ctrl.sedangKeluar,
          ]),
          builder: (context, _) {
        final pengguna = AuthController.to.pengguna.value;

        if (pengguna == null) {
          return Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  width: 90,
                  height: 90,
                  decoration: const BoxDecoration(
                    color: Color(0xFFE0F2FE),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.person_outline_rounded,
                    size: 50,
                    color: Color(0xFF0284C7),
                  ),
                ),
                const SizedBox(height: 20),
                const Text(
                  'Anda Belum Masuk',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF0F172A),
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Masuk untuk menyimpan riwayat pesanan obat, resep dokter, dan menyinkronkan keranjang di semua perangkat.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Color(0xFF64748B),
                    fontSize: 13,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 24),
                FilledButton.icon(
                  onPressed: () => _masuk(context),
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF005B82),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  icon: const Icon(Icons.login_rounded),
                  label: const Text(
                    'Masuk / Daftar Akun',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
          );
        }

        final fotoUrl = UrlBerkas.dari(pengguna.fotoUrl);

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Header Profil Card
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFF1F5F9)),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x06000000),
                    blurRadius: 10,
                    offset: Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                children: [
                  Center(
                    child: Stack(
                      children: [
                        CircleAvatar(
                          radius: 44,
                          backgroundColor: const Color(0xFF0284C7),
                          backgroundImage:
                              fotoUrl != null && fotoUrl.isNotEmpty
                                  ? CachedNetworkImageProvider(fotoUrl)
                                  : null,
                          onBackgroundImageError:
                              fotoUrl != null && fotoUrl.isNotEmpty
                                  ? (err, _) => debugPrint(
                                        'Gagal muat foto profil $fotoUrl -> $err',
                                      )
                                  : null,
                          child: fotoUrl == null || fotoUrl.isEmpty
                              ? Text(
                                  pengguna.nama.isNotEmpty
                                      ? pengguna.nama[0].toUpperCase()
                                      : '?',
                                  style: const TextStyle(
                                    fontSize: 34,
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                  ),
                                )
                              : null,
                        ),
                        ListenableBuilder(
              listenable: Listenable.merge([
                AuthController.to.pengguna,
                ctrl.sedangSimpanFoto,
                ctrl.sedangKeluar,
                RiwayatPesananController.to.semuaPesanan,
              ]),
              builder: (context, _) {
                          if (!ctrl.sedangSimpanFoto.value) {
                            return const SizedBox.shrink();
                          }
                          return const Positioned.fill(
                            child: CircleAvatar(
                              radius: 44,
                              backgroundColor: Colors.black38,
                              child: SizedBox(
                                width: 24,
                                height: 24,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          );
                        }),
                        Positioned(
                          bottom: 0,
                          right: 0,
                          child: InkWell(
                            onTap: ctrl.sedangSimpanFoto.value
                                ? null
                                : () => ctrl.editFotoProfil(context),
                            child: Container(
                              padding: const EdgeInsets.all(6),
                              decoration: const BoxDecoration(
                                color: Color(0xFF005B82),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.camera_alt,
                                color: Colors.white,
                                size: 16,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    pengguna.nama,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    pengguna.email,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Color(0xFF64748B),
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFDCFCE7),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.verified, size: 14, color: Color(0xFF16A34A)),
                        SizedBox(width: 4),
                        Text(
                          'Pasien Terverifikasi Apotek Sugeng',
                          style: TextStyle(
                            color: Color(0xFF16A34A),
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Menu Opsi Akun
            // Card Pesanan Saya (Foto 1)
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFF1F5F9)),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Pesanan Saya',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14.5,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                      InkWell(
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const RiwayatPesananScreen(),
                          ),
                        ),
                        child: const Row(
                          children: [
                            Text(
                              'Lihat Riwayat Pesanan',
                              style: TextStyle(
                                fontSize: 12,
                                color: Color(0xFF64748B),
                              ),
                            ),
                            SizedBox(width: 2),
                            Icon(
                              Icons.chevron_right,
                              size: 16,
                              color: Color(0xFF64748B),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  ListenableBuilder(
              listenable: Listenable.merge([
                AuthController.to.pengguna,
                ctrl.sedangSimpanFoto,
                ctrl.sedangKeluar,
                RiwayatPesananController.to.semuaPesanan,
              ]),
              builder: (context, _) {
                    final riwayatCtrl = RiwayatPesananController.to;
                    final semua = riwayatCtrl.semuaPesanan.value;
                    final countBelumBayar = semua
                        .where((p) {
                          final s = p.status.toLowerCase();
                          return s == 'menunggu_pembayaran' ||
                              s == 'menunggu_konfirmasi';
                        })
                        .length;
                    final countDikemas = semua
                        .where((p) {
                          final s = p.status.toLowerCase();
                          return s == 'dibayar' || s == 'diproses';
                        })
                        .length;
                    final countDikirim = semua
                        .where((p) => p.status.toLowerCase() == 'dikirim')
                        .length;

                    return Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _buildMenuPesanan(
                          context,
                          icon: Icons.account_balance_wallet_outlined,
                          label: 'Belum Bayar',
                          tabIndex: 1,
                          badgeCount: countBelumBayar,
                        ),
                        _buildMenuPesanan(
                          context,
                          icon: Icons.inventory_2_outlined,
                          label: 'Dikemas',
                          tabIndex: 2,
                          badgeCount: countDikemas,
                        ),
                        _buildMenuPesanan(
                          context,
                          icon: Icons.local_shipping_outlined,
                          label: 'Dikirim',
                          tabIndex: 3,
                          badgeCount: countDikirim,
                        ),
                        _buildMenuPesanan(
                          context,
                          icon: Icons.stars_outlined,
                          label: 'Selesai',
                          tabIndex: 4,
                        ),
                      ],
                    );
                  }),
                ],
              ),
            ),
            const SizedBox(height: 14),

            Material(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              clipBehavior: Clip.antiAlias,
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFF1F5F9)),
                ),
                child: Column(
                  children: [
                    ListTile(
                      leading: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE0F2FE),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(
                          Icons.receipt_long_outlined,
                          color: Color(0xFF0284C7),
                          size: 20,
                        ),
                      ),
                      title: const Text(
                        'Riwayat Pesanan Obat',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                      ),
                      subtitle: const Text(
                        'Lihat nota, status pengiriman & resep',
                        style: TextStyle(fontSize: 12),
                      ),
                      trailing: const Icon(Icons.chevron_right, size: 20),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const RiwayatPesananScreen(),
                          ),
                        );
                      },
                    ),
                    const Divider(
                      height: 1,
                      indent: 56,
                      color: Color(0xFFF1F5F9),
                    ),
                    ListTile(
                      leading: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: const Color(0xFFEFF6FF),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(
                          Icons.edit_outlined,
                          color: Color(0xFF0284C7),
                          size: 20,
                        ),
                      ),
                      title: const Text(
                        'Ubah Foto Profil',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                      ),
                      subtitle: const Text(
                        'Ganti foto akun dari kamera atau galeri',
                        style: TextStyle(fontSize: 12),
                      ),
                      trailing: const Icon(Icons.chevron_right, size: 20),
                      onTap: () => ctrl.editFotoProfil(context),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),

            // Tombol Keluar
            ListenableBuilder(
              listenable: Listenable.merge([
                AuthController.to.pengguna,
                ctrl.sedangSimpanFoto,
                ctrl.sedangKeluar,
                RiwayatPesananController.to.semuaPesanan,
              ]),
              builder: (context, _) {
              final keluarLoading = ctrl.sedangKeluar.value;
              return OutlinedButton.icon(
                onPressed: keluarLoading ? null : () => ctrl.keluar(context),
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFFDC2626),
                  side: const BorderSide(color: Color(0xFFFECACA)),
                  backgroundColor: const Color(0xFFFEF2F2),
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                icon: keluarLoading
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Color(0xFFDC2626),
                        ),
                      )
                    : const Icon(Icons.logout_rounded, size: 18),
                label: const Text(
                  'Keluar dari Akun',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5),
                ),
              );
            }),
            const SizedBox(height: 110),
          ],
        );
      }),
      ),
      bottomNavigationBar: const NavBarBawah(currentIndex: 4),
    );
  }

  Widget _buildMenuPesanan(
    BuildContext context, {
    required IconData icon,
    required String label,
    required int tabIndex,
    int badgeCount = 0,
  }) {
    final badgeText = badgeCount > 9 ? '9+' : '$badgeCount';
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => RiwayatPesananScreen(initialTab: tabIndex),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
        child: Column(
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                Icon(icon, size: 24, color: const Color(0xFF334155)),
                if (badgeCount > 0)
                  Positioned(
                    top: -6,
                    right: -10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 5,
                        vertical: 1.5,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF0284C7),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      constraints: const BoxConstraints(
                        minWidth: 16,
                        minHeight: 16,
                      ),
                      child: Text(
                        badgeText,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 9,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              label,
              style: const TextStyle(
                fontSize: 11.5,
                color: Color(0xFF334155),
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
