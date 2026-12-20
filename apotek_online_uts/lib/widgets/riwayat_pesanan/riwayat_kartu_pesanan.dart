import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../models/pesanan_model.dart';
import '../../services/dio_client.dart';
import '../../utils/format_rupiah.dart';
import '../../utils/url_berkas.dart';

/// Kartu tampilan riwayat pesanan individual (gaya Foto 2 & Foto 3, tema biru).
class RiwayatKartuPesanan extends StatefulWidget {
  final PesananModel pesanan;
  final VoidCallback onLihatResep;
  final VoidCallback onDetail;
  final VoidCallback onBeliLagiAtauLacak;

  const RiwayatKartuPesanan({
    super.key,
    required this.pesanan,
    required this.onLihatResep,
    required this.onDetail,
    required this.onBeliLagiAtauLacak,
  });

  @override
  State<RiwayatKartuPesanan> createState() => _RiwayatKartuPesananState();
}

class _RiwayatKartuPesananState extends State<RiwayatKartuPesanan> {
  bool _tampilkanSemua = false;

  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'selesai':
        return const Color(0xFF16A34A);
      case 'dibayar':
      case 'diproses':
        return const Color(0xFF0284C7);
      case 'dikirim':
        return const Color(0xFF4F46E5);
      case 'menunggu_pembayaran':
      case 'menunggu_konfirmasi':
        return const Color(0xFFD97706);
      case 'dibatalkan':
        return const Color(0xFFDC2626);
      default:
        return const Color(0xFF64748B);
    }
  }

  String _formatStatusLabel(String status) {
    switch (status.toLowerCase()) {
      case 'menunggu_pembayaran':
        return 'Belum Bayar';
      case 'menunggu_konfirmasi':
        return 'Menunggu Konfirmasi';
      case 'diproses':
      case 'dibayar':
        return 'Dikemas';
      case 'dikirim':
        return 'Dikirim';
      case 'selesai':
        return 'Selesai';
      case 'dibatalkan':
        return 'Dibatalkan';
      default:
        return status.replaceAll('_', ' ');
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.pesanan;
    final details = p.details;
    final int totalProduk = details.length;
    final List<PesananDetailModel> itemDitampilkan =
        _tampilkanSemua || details.length <= 1 ? details : [details.first];

    return Container(
      margin: const EdgeInsets.fromLTRB(14, 6, 14, 6),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: InkWell(
        onTap: widget.onDetail,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header: Nama Apotek & Status
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Row(
                  children: [
                    Icon(
                      Icons.local_pharmacy_outlined,
                      size: 16,
                      color: Color(0xFF0284C7),
                    ),
                    SizedBox(width: 6),
                    Text(
                      'Apotek Sugeng',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13.5,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                  ],
                ),
                Text(
                  _formatStatusLabel(p.status),
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: _getStatusColor(p.status),
                  ),
                ),
              ],
            ),
            const Divider(height: 18, color: Color(0xFFF1F5F9)),

            // Daftar Produk (1 item atau semua saat expand)
            ...itemDitampilkan.map((item) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        color: const Color(0xFFF0F9FF),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: const Color(0xFFE0F2FE)),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: () {
                        final fotoUrl = UrlBerkas.dari(item.fotoUrl);
                        if (fotoUrl != null && fotoUrl.isNotEmpty) {
                          return CachedNetworkImage(
                            imageUrl: fotoUrl,
                            fit: BoxFit.cover,
                            memCacheWidth: 200,
                            errorWidget: (_, _, _) => const Icon(
                              Icons.medication_outlined,
                              color: Color(0xFF0284C7),
                              size: 26,
                            ),
                          );
                        }
                        return const Icon(
                          Icons.medication_outlined,
                          color: Color(0xFF0284C7),
                          size: 26,
                        );
                      }(),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.namaProduk,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 13.5,
                              color: Color(0xFF0F172A),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'x${item.jumlah}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: Color(0xFF64748B),
                                ),
                              ),
                              Text(
                                formatRupiah(item.hargaSaatBeli),
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF0F172A),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            }),

            // Tombol Lihat Semua jika item > 1
            if (details.length > 1)
              Center(
                child: InkWell(
                  onTap: () =>
                      setState(() => _tampilkanSemua = !_tampilkanSemua),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          _tampilkanSemua ? 'Sembunyikan' : 'Lihat Semua',
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: Color(0xFF64748B),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(width: 2),
                        Icon(
                          _tampilkanSemua
                              ? Icons.keyboard_arrow_up
                              : Icons.keyboard_arrow_down,
                          size: 16,
                          color: const Color(0xFF64748B),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

            const SizedBox(height: 6),
            // Total Produk & Harga
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Text(
                  'Total $totalProduk produk: ',
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: Color(0xFF475569),
                  ),
                ),
                Text(
                  formatRupiah(p.total),
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF0F172A),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Tombol Aksi
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                OutlinedButton(
                  onPressed: widget.onDetail,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF334155),
                    side: const BorderSide(color: Color(0xFFCBD5E1)),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: const Text(
                    'Detail',
                    style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                  ),
                ),
                const SizedBox(width: 8),
                if (p.status.toLowerCase() == 'selesai') ...[
                  OutlinedButton(
                    onPressed: () => _tampilkanDialogUlasan(context, p.id),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFFD97706),
                      side: const BorderSide(color: Color(0xFFF59E0B)),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: const Text(
                      'Beri Ulasan',
                      style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                    ),
                  ),
                  const SizedBox(width: 8),
                ],
                OutlinedButton(
                  onPressed: widget.onBeliLagiAtauLacak,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF0284C7),
                    side: const BorderSide(color: Color(0xFF0284C7)),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: Text(
                    p.status.toLowerCase() == 'dikirim' ? 'Lacak' : 'Beli Lagi',
                    style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _tampilkanDialogUlasan(BuildContext context, int pesananId) async {
    int rating = 5;
    final komentarCtrl = TextEditingController();
    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Beri Ulasan Produk'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(5, (i) {
                  final star = i + 1;
                  return IconButton(
                    icon: Icon(
                      star <= rating ? Icons.star_rounded : Icons.star_border_rounded,
                      color: const Color(0xFFF59E0B),
                      size: 32,
                    ),
                    onPressed: () => setDialogState(() => rating = star),
                  );
                }),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: komentarCtrl,
                maxLines: 3,
                decoration: const InputDecoration(
                  hintText: 'Tulis ulasan Anda tentang produk ini...',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: () async {
                try {
                  await DioClient.instance.post(
                    '/pesanan/$pesananId/ulasan',
                    data: {
                      'rating': rating,
                      'komentar': komentarCtrl.text.trim(),
                    },
                  );
                  if (ctx.mounted) Navigator.pop(ctx);
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Terima kasih! Ulasan Anda berhasil dikirim.'),
                        backgroundColor: Color(0xFF16A34A),
                      ),
                    );
                  }
                } catch (_) {}
              },
              child: const Text('Kirim'),
            ),
          ],
        ),
      ),
    );
  }
}
