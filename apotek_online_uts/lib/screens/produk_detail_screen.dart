import 'package:flutter/material.dart';

import '../controllers/auth_controller.dart';
import '../controllers/keranjang_controller.dart';
import '../controllers/produk_detail_controller.dart';
import '../models/keranjang_model.dart';
import '../services/dio_client.dart';
import '../widgets/produk_detail/produk_bottom_bar.dart';
import '../widgets/produk_detail/produk_deskripsi_card.dart';
import '../widgets/produk_detail/produk_gambar_card.dart';
import '../widgets/produk_detail/produk_info_card.dart';
import '../widgets/produk_detail/produk_spesifikasi_card.dart';
import '../widgets/widget_keadaan.dart';
import 'checkout_screen.dart';
import 'keranjang_screen.dart';
import 'profil_screen.dart';

class ProdukDetailScreen extends StatefulWidget {
  final int produkId;

  const ProdukDetailScreen({super.key, required this.produkId});

  @override
  State<ProdukDetailScreen> createState() => _ProdukDetailScreenState();
}

class _ProdukDetailScreenState extends State<ProdukDetailScreen> {
  late final ProdukDetailController _c;

  @override
  void initState() {
    super.initState();
    _c = ProdukDetailController();
    _c.inisialisasi(widget.produkId);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: const Text(
          'Detail Produk',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 17,
            color: Color(0xFF0F172A),
          ),
        ),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF0F172A),
        elevation: 0,
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, color: Color(0xFFE2E8F0)),
        ),
        actions: [
          Stack(
            alignment: Alignment.center,
            children: [
              IconButton(
                icon: const Icon(Icons.shopping_bag_outlined, color: Color(0xFF334155)),
                tooltip: 'Keranjang',
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const KeranjangScreen(),
                    ),
                  );
                },
              ),
              ListenableBuilder(
              listenable: Listenable.merge([
                _c.keadaan,
                _c.galat,
                _c.produk,
                _c.jumlah,
                _c.sedangMenambah,
              ]),
              builder: (context, _) {
                final totalItem = KeranjangController.to.totalItem;
                if (totalItem <= 0) return const SizedBox.shrink();
                return Positioned(
                  top: 6,
                  right: 6,
                  child: Container(
                    padding: const EdgeInsets.all(3),
                    decoration: const BoxDecoration(
                      color: Color(0xFF0284C7),
                      shape: BoxShape.circle,
                    ),
                    constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
                    child: Text(
                      '$totalItem',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 8.5,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                );
              }),
            ],
          ),
        ],
      ),
      body: ListenableBuilder(
              listenable: Listenable.merge([
                _c.keadaan,
                _c.galat,
                _c.produk,
                _c.jumlah,
                _c.sedangMenambah,
              ]),
              builder: (context, _) {
        final p = _c.produk.value;
        return WidgetKeadaan(
          keadaan: _c.keadaan.value,
          galat: _c.galat.value,
          onCobaLagi: () => _c.muatDetail(widget.produkId),
          child: p == null
              ? const SizedBox()
              : SingleChildScrollView(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ProdukGambarCard(produk: p),
                      const SizedBox(height: 16),
                      ProdukInfoCard(produk: p),
                      const SizedBox(height: 14),
                      ProdukSpesifikasiCard(produk: p),
                      const SizedBox(height: 14),
                      ProdukDeskripsiCard(produk: p),
                      const SizedBox(height: 14),
                      _UlasanProdukSection(produkId: p.id),
                      const SizedBox(height: 24),
                    ],
                  ),
                ),
        );
      }),
      bottomNavigationBar: ListenableBuilder(
              listenable: Listenable.merge([
                _c.keadaan,
                _c.galat,
                _c.produk,
                _c.jumlah,
                _c.sedangMenambah,
              ]),
              builder: (context, _) {
        return ProdukBottomBar(
          produk: _c.produk.value,
          jumlah: _c.jumlah.value,
          sedangMenambah: _c.sedangMenambah.value,
          onKurang: _c.kurangJumlah,
          onTambah: _c.tambahJumlah,
          onTambahKeKeranjang: () => _c.tambahKeKeranjang(context),
          onBeliLangsung: () async {
            if (!AuthController.to.sedangLogin) {
              final yakin = await showDialog<bool>(
                context: context,
                builder: (ctx) => AlertDialog(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  icon: const Icon(
                    Icons.lock_outline,
                    color: Color(0xFF0284C7),
                    size: 44,
                  ),
                  title: const Text('Masuk Terlebih Dahulu'),
                  content: const Text(
                    'Anda perlu masuk ke akun untuk melanjutkan proses checkout pesanan.',
                    style: TextStyle(fontSize: 13),
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(ctx, false),
                      child: const Text('Batal'),
                    ),
                    FilledButton(
                      onPressed: () => Navigator.pop(ctx, true),
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFF0284C7),
                      ),
                      child: const Text('Masuk Sekarang'),
                    ),
                  ],
                ),
              );
              if (yakin != true || !context.mounted) return;
              await Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const ProfilScreen()),
              );
              if (!context.mounted || !AuthController.to.sedangLogin) return;
            }

            final p = _c.produk.value;
            if (p == null) return;
            final qty = _c.jumlah.value;
            final dataLangsung = KeranjangDataModel(
              items: [
                ItemKeranjangModel(
                  id: 0,
                  pelangganId: '',
                  produkId: p.id,
                  jumlah: qty,
                  subtotalItem: p.harga * qty,
                  produk: p,
                ),
              ],
              totalItem: qty,
              subtotal: p.harga * qty,
            );
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => CheckoutScreen(keranjangData: dataLangsung),
              ),
            );
          },
        );
      }),
    );
  }
}

class _UlasanProdukSection extends StatelessWidget {
  final int produkId;

  const _UlasanProdukSection({required this.produkId});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Ulasan Pembeli',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: Color(0xFF0F172A),
            ),
          ),
          const SizedBox(height: 12),
          FutureBuilder<List<Map<String, dynamic>>>(
            future: DioClient.instance
                .get('/produk/$produkId/ulasan')
                .then((res) {
                  final raw = DioClient.prosesData(res);
                  if (raw is List) {
                    return raw
                        .whereType<Map>()
                        .map((e) => Map<String, dynamic>.from(e))
                        .toList();
                  }
                  return <Map<String, dynamic>>[];
                })
                .catchError((_) => <Map<String, dynamic>>[]),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: Center(
                    child: SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  ),
                );
              }
              final list = snapshot.data ?? [];
              if (list.isEmpty) {
                return const Text(
                  'Belum ada ulasan untuk produk ini.',
                  style: TextStyle(fontSize: 13, color: Color(0xFF64748B)),
                );
              }
              return Column(
                children: list.map((u) {
                  final nama = (u['user']?['name'] ?? 'Pembeli').toString();
                  final rating = (u['rating'] as num?)?.toInt() ?? 5;
                  final komentar = (u['komentar'] ?? '').toString();
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              nama,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 13,
                                color: Color(0xFF0F172A),
                              ),
                            ),
                            Row(
                              children: List.generate(
                                5,
                                (i) => Icon(
                                  i < rating
                                      ? Icons.star_rounded
                                      : Icons.star_border_rounded,
                                  size: 16,
                                  color: const Color(0xFFF59E0B),
                                ),
                              ),
                            ),
                          ],
                        ),
                        if (komentar.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            komentar,
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: Color(0xFF475569),
                            ),
                          ),
                        ],
                        const Divider(height: 16, color: Color(0xFFF1F5F9)),
                      ],
                    ),
                  );
                }).toList(),
              );
            },
          ),
        ],
      ),
    );
  }
}
