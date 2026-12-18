import 'package:flutter/material.dart';

import '../controllers/auth_controller.dart';
import '../controllers/keranjang_controller.dart';
import '../controllers/produk_detail_controller.dart';
import '../models/keranjang_model.dart';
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
