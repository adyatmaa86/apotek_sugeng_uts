import 'package:flutter/material.dart';

import '../../models/produk_model.dart';
import '../katalog/katalog_produk_card.dart';

/// Bagian Rekomendasi Alat Medis (Header + SliverGrid 2 kolom).
class BerandaAlatMedisList extends StatelessWidget {
  final List<ProdukModel> produkList;
  final bool hasMore;
  final ValueChanged<ProdukModel> onTapProduk;
  final ValueChanged<ProdukModel> onTambahKeranjang;

  const BerandaAlatMedisList({
    super.key,
    required this.produkList,
    required this.hasMore,
    required this.onTapProduk,
    required this.onTambahKeranjang,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 24, 16, 8),
          child: Row(
            children: [
              const Icon(
                Icons.verified_user_outlined,
                color: Color(0xFF0284C7),
                size: 20,
              ),
              const SizedBox(width: 6),
              const Text(
                'Rekomendasi Alat Medis',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF0F172A),
                ),
              ),
              const Spacer(),
              const Row(
                children: [
                  Icon(
                    Icons.check_circle_outline,
                    size: 13,
                    color: Color(0xFF0284C7),
                  ),
                  SizedBox(width: 4),
                  Text(
                    'Teruji Klinis',
                    style: TextStyle(
                      fontSize: 11,
                      color: Color(0xFF0284C7),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Sliver grid 2 kolom untuk item produk alat medis.
class BerandaAlatMedisSliverList extends StatelessWidget {
  final List<ProdukModel> produkList;
  final bool hasMore;
  final ValueChanged<ProdukModel> onTapProduk;
  final ValueChanged<ProdukModel> onTambahKeranjang;

  const BerandaAlatMedisSliverList({
    super.key,
    required this.produkList,
    required this.hasMore,
    required this.onTapProduk,
    required this.onTambahKeranjang,
  });

  @override
  Widget build(BuildContext context) {
    if (produkList.isEmpty) {
      return const SliverToBoxAdapter(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Center(
            child: Text(
              'Tidak ada alat kesehatan tersedia.',
              style: TextStyle(color: Colors.grey),
            ),
          ),
        ),
      );
    }

    final isLandscape =
        MediaQuery.of(context).orientation == Orientation.landscape;

    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      sliver: SliverGrid(
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: isLandscape ? 4 : 2,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: isLandscape ? 0.76 : 0.72,
        ),
        delegate: SliverChildBuilderDelegate(
          (context, index) {
            if (index == produkList.length) {
              return const Center(
                child: SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Color(0xFF0284C7),
                  ),
                ),
              );
            }

            final produk = produkList[index];
            return KatalogProdukCard(
              produk: produk,
              onTap: () => onTapProduk(produk),
              onTambahKeranjang: () => onTambahKeranjang(produk),
            );
          },
          childCount: produkList.length + (hasMore ? 1 : 0),
        ),
      ),
    );
  }
}
