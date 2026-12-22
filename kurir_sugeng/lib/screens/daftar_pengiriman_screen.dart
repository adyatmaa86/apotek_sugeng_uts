import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:skeletonizer/skeletonizer.dart';

import '../providers/kurir_provider.dart';
import '../widgets/kartu_tugas_pengiriman.dart';

class DaftarPengirimanScreen extends StatefulWidget {
  const DaftarPengirimanScreen({super.key});

  @override
  State<DaftarPengirimanScreen> createState() => _DaftarPengirimanScreenState();
}

class _DaftarPengirimanScreenState extends State<DaftarPengirimanScreen> {
  String _filter = 'semua';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final kurir = context.read<KurirProvider>();
      kurir.perbaruiLokasiGps();
    });
  }

  List<Map<String, dynamic>> _terfilter(List<Map<String, dynamic>> semua) {
    if (_filter == 'diambil') {
      return semua.where((p) {
        final s = p['status']?.toString().toLowerCase() ?? '';
        return s == 'diproses' || p['kurir_user_id'] == null;
      }).toList();
    }
    if (_filter == 'diantar') {
      return semua.where((p) {
        final s = p['status']?.toString().toLowerCase() ?? '';
        return s == 'dikirim' && p['kurir_user_id'] != null;
      }).toList();
    }
    return semua;
  }

  Future<void> _konfirmasiLogout(BuildContext context) async {
    final ya = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Keluar Akun?'),
        content: const Text('Anda harus login kembali untuk melihat pesanan.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.redAccent,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
    if (ya == true && context.mounted) {
      await context.read<KurirProvider>().logout();
    }
  }

  @override
  Widget build(BuildContext context) {
    final kurir = context.watch<KurirProvider>();
    final semua = kurir.daftarPesanan;
    final list = _terfilter(semua);
    final pos = kurir.posisiSekarang;

    return Scaffold(
      backgroundColor: const Color(0xFFF4F7FA),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0077C2),
        foregroundColor: Colors.white,
        elevation: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Halo, ${kurir.namaKurir.isEmpty ? 'Kurir' : kurir.namaKurir}',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
            Text(
              kurir.noHpKurir.isEmpty ? 'Kurir Apotek Sugeng' : kurir.noHpKurir,
              style: const TextStyle(fontSize: 11.5, color: Colors.white70),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Perbarui GPS',
            onPressed: () async {
              final err = await kurir.perbaruiLokasiGps();
              if (!context.mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(err ?? 'Koordinat GPS berhasil diperbarui!'),
                ),
              );
            },
            icon: const Icon(Icons.my_location_rounded),
          ),
          IconButton(
            tooltip: 'Muat Ulang Pesanan',
            onPressed: kurir.sedangMemuat ? null : () => kurir.muatPesanan(),
            icon: const Icon(Icons.refresh_rounded),
          ),
          IconButton(
            tooltip: 'Keluar',
            onPressed: () => _konfirmasiLogout(context),
            icon: const Icon(Icons.logout_rounded),
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            color: pos != null
                ? const Color(0xFFE8F5E9)
                : const Color(0xFFFFF8E1),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: Row(
              children: [
                Icon(
                  pos != null ? Icons.gps_fixed_rounded : Icons.gps_off_rounded,
                  size: 16,
                  color: pos != null
                      ? const Color(0xFF2E7D32)
                      : const Color(0xFFE65100),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    pos != null
                        ? (kurir.alamatSekarang ??
                            'GPS Aktif (${pos.latitude.toStringAsFixed(4)}, ${pos.longitude.toStringAsFixed(4)})')
                        : 'GPS belum aktif — tekan ikon lokasi di kanan atas',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: pos != null
                          ? const Color(0xFF2E7D32)
                          : const Color(0xFFE65100),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 6),
            child: Row(
              children: [
                _chipFilter('semua', 'Semua (${semua.length})'),
                const SizedBox(width: 8),
                _chipFilter('diambil', 'Perlu Diambil'),
                const SizedBox(width: 8),
                _chipFilter('diantar', 'Sedang Diantar'),
              ],
            ),
          ),
          if (kurir.galat != null)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.red.shade50,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.red.shade200),
              ),
              child: Text(
                kurir.galat!,
                style: TextStyle(fontSize: 12, color: Colors.red.shade800),
              ),
            ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () => kurir.muatPesanan(),
              child: kurir.sedangMemuat && list.isEmpty
                  ? Skeletonizer(
                      enabled: true,
                      effect: const ShimmerEffect(
                        baseColor: Color(0xFFE2E8F0),
                        highlightColor: Color(0xFFF8FAFC),
                      ),
                      child: ListView.builder(
                        padding: const EdgeInsets.fromLTRB(14, 6, 14, 24),
                        itemCount: 3,
                        itemBuilder: (_, _) => const KartuTugasPengiriman(
                          pesanan: {
                            'id': 0,
                            'nomor_pesanan': 'APT-20261222-XXXX',
                            'status': 'diproses',
                            'nama_penerima': 'Nama Pelanggan',
                            'no_hp_penerima': '081234567890',
                            'alamat': 'Jl. Contoh Alamat Pengiriman Malang',
                            'metode_pembayaran': 'QRIS',
                            'total': 50000,
                          },
                        ),
                      ),
                    )
                  : list.isEmpty
                      ? ListView(
                          children: const [
                            SizedBox(height: 100),
                            Icon(
                              Icons.inventory_2_outlined,
                              size: 56,
                              color: Colors.black26,
                            ),
                            SizedBox(height: 12),
                            Center(
                              child: Text(
                                'Belum ada tugas pengiriman.',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: Colors.black54,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            SizedBox(height: 4),
                            Center(
                              child: Text(
                                'Tarik ke bawah untuk memuat ulang.',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.black38,
                                ),
                              ),
                            ),
                          ],
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.fromLTRB(14, 6, 14, 24),
                          itemCount: list.length,
                          itemBuilder: (_, i) =>
                              KartuTugasPengiriman(pesanan: list[i]),
                        ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _chipFilter(String key, String label) {
    final aktif = _filter == key;
    return ChoiceChip(
      label: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: aktif ? Colors.white : const Color(0xFF0077C2),
        ),
      ),
      selected: aktif,
      selectedColor: const Color(0xFF0077C2),
      backgroundColor: Colors.white,
      side: BorderSide(
        color: aktif ? const Color(0xFF0077C2) : Colors.grey.shade300,
      ),
      onSelected: (_) => setState(() => _filter = key),
    );
  }
}
