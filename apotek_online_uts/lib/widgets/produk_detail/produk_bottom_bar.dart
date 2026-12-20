import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../../models/produk_model.dart';
import '../../utils/format_rupiah.dart';
import '../../utils/url_berkas.dart';

class ProdukBottomBar extends StatelessWidget {
  final ProdukModel? produk;
  final int jumlah;
  final bool sedangMenambah;
  final VoidCallback onKurang;
  final VoidCallback onTambah;
  final VoidCallback onTambahKeKeranjang;
  final VoidCallback? onBeliLangsung;

  const ProdukBottomBar({
    super.key,
    required this.produk,
    required this.jumlah,
    required this.sedangMenambah,
    required this.onKurang,
    required this.onTambah,
    required this.onTambahKeKeranjang,
    this.onBeliLangsung,
  });

  void _tampilkanSheetKeranjang(
    BuildContext context,
    ProdukModel p, {
    bool isBeliLangsung = false,
  }) {
    final foto = UrlBerkas.dari(p.fotoUrl);
    int localJumlah = jumlah;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 72,
                          height: 72,
                          decoration: BoxDecoration(
                            color: const Color(0xFFF8FAFC),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: const Color(0xFFE2E8F0)),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: foto != null && foto.isNotEmpty
                              ? CachedNetworkImage(
                                  imageUrl: foto,
                                  fit: BoxFit.cover,
                                  memCacheWidth: 200,
                                  fadeInDuration: Duration.zero,
                                  fadeOutDuration: Duration.zero,
                                )
                              : const Icon(
                                  Icons.medication_liquid_outlined,
                                  color: Color(0xFF0284C7),
                                  size: 32,
                                ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                p.nama,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                  color: Color(0xFF0F172A),
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                formatRupiah(p.harga),
                                style: const TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF0284C7),
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Stok: ${p.stok}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: Color(0xFF64748B),
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close),
                          onPressed: () => Navigator.pop(ctx),
                        ),
                      ],
                    ),
                    const Divider(height: 24, color: Color(0xFFF1F5F9)),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Jumlah',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF0F172A),
                          ),
                        ),
                        Container(
                          height: 38,
                          decoration: BoxDecoration(
                            color: const Color(0xFFF8FAFC),
                            border: Border.all(color: const Color(0xFFE2E8F0)),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: const Icon(Icons.remove, size: 16),
                                onPressed: localJumlah > 1
                                    ? () {
                                        onKurang();
                                        setSheetState(() => localJumlah--);
                                      }
                                    : null,
                              ),
                              Text(
                                '$localJumlah',
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              IconButton(
                                icon: const Icon(Icons.add, size: 16),
                                onPressed: (localJumlah < p.stok &&
                                        localJumlah < p.batasPerPembelian)
                                    ? () {
                                        onTambah();
                                        setSheetState(() => localJumlah++);
                                      }
                                    : null,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      height: 46,
                      child: ElevatedButton(
                        onPressed: sedangMenambah
                            ? null
                            : () {
                                Navigator.pop(ctx);
                                if (isBeliLangsung && onBeliLangsung != null) {
                                  onBeliLangsung!();
                                } else {
                                  onTambahKeKeranjang();
                                }
                              },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF0284C7),
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        child: Text(
                          isBeliLangsung ? 'Checkout' : 'Masukkan Keranjang',
                          style: const TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = produk;
    final isHabis = p == null || !p.tersedia || p.stok <= 0;

    if (isHabis) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: const BoxDecoration(
          color: Color(0xFFF1F5F9),
          border: Border(top: BorderSide(color: Color(0xFFE2E8F0))),
        ),
        child: const Text(
          'Produk saat ini sedang habis atau tidak tersedia untuk dibeli.',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Color(0xFF64748B),
            fontWeight: FontWeight.bold,
            fontSize: 13,
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Color(0xFFE2E8F0))),
        boxShadow: [
          BoxShadow(
            color: Color(0x08000000),
            blurRadius: 10,
            offset: Offset(0, -3),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: SizedBox(
              height: 46,
              child: OutlinedButton.icon(
                onPressed: sedangMenambah
                    ? null
                    : () => _tampilkanSheetKeranjang(context, p),
                icon: const Icon(Icons.shopping_bag_outlined, size: 18),
                label: const Text(
                  'Tambah ke Keranjang',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF0284C7),
                  side: const BorderSide(color: Color(0xFF0284C7), width: 1.4),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: SizedBox(
              height: 46,
              child: ElevatedButton(
                onPressed: sedangMenambah
                    ? null
                    : () => _tampilkanSheetKeranjang(
                          context,
                          p,
                          isBeliLangsung: true,
                        ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF005B82),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                child: const Text(
                  'Beli',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
