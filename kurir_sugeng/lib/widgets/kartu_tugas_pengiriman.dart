import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../providers/kurir_provider.dart';
import '../screens/chat_kurir_screen.dart';
import '../screens/lapor_lokasi_screen.dart';

class KartuTugasPengiriman extends StatelessWidget {
  final Map<String, dynamic> pesanan;

  const KartuTugasPengiriman({super.key, required this.pesanan});

  String _formatRupiah(dynamic nilai) {
    final angka = double.tryParse(nilai?.toString() ?? '0')?.toInt() ?? 0;
    final str = angka.toString();
    final buf = StringBuffer();
    for (int i = 0; i < str.length; i++) {
      final pos = str.length - i;
      buf.write(str[i]);
      if (pos > 1 && pos % 3 == 1) buf.write('.');
    }
    return 'Rp $buf';
  }

  Future<void> _bukaPeta(BuildContext context, String alamat) async {
    final lat = pesanan['alamat_latitude'];
    final lng = pesanan['alamat_longitude'];
    final uri = (lat != null && lng != null)
        ? Uri.parse(
            'https://www.google.com/maps/dir/?api=1&destination=$lat,$lng&travelmode=driving',
          )
        : Uri.parse(
            'https://www.google.com/maps/dir/?api=1&destination=${Uri.encodeComponent(alamat)}&travelmode=driving',
          );

    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tidak dapat membuka Google Maps.')),
      );
    }
  }

  Future<void> _teleponPenerima(BuildContext context, String noHp) async {
    final bersih = noHp.replaceAll(RegExp(r'[^0-9+]'), '');
    if (bersih.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Nomor HP penerima tidak tersedia.')),
      );
      return;
    }
    final uri = Uri.parse('tel:$bersih');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    } else if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tidak dapat membuka aplikasi telepon.')),
      );
    }
  }

  Future<void> _terimaPesanan(BuildContext context, int id) async {
    final kurir = context.read<KurirProvider>();
    final err = await kurir.terimaPesanan(id);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          err ?? 'Pesanan berhasil diterima. Status kini Sedang Diantar!',
        ),
        backgroundColor:
            err == null ? const Color(0xFF00A859) : Colors.red.shade700,
      ),
    );
  }

  Future<void> _uploadBuktiSampai(BuildContext context, int id) async {
    final picker = ImagePicker();
    final foto = await picker.pickImage(
      source: ImageSource.camera,
      imageQuality: 75,
      maxWidth: 1280,
    );
    if (foto == null || !context.mounted) return;

    final kurir = context.read<KurirProvider>();
    final err = await kurir.selesaikanDenganFoto(id, File(foto.path));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(err ?? 'Pesanan selesai! Bukti foto berhasil diunggah.'),
        backgroundColor:
            err == null ? const Color(0xFF00A859) : Colors.red.shade700,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final kurir = context.watch<KurirProvider>();
    final id = int.tryParse(pesanan['id']?.toString() ?? '0') ?? 0;
    final nomor = pesanan['nomor_pesanan']?.toString() ?? '#$id';
    final status = pesanan['status']?.toString().toLowerCase() ?? 'diproses';
    final sudahDiambil = status == 'dikirim' && pesanan['kurir_user_id'] != null;
    final penerima = pesanan['nama_penerima']?.toString() ?? 'Pelanggan';
    final noHp = pesanan['no_hp_penerima']?.toString() ?? '';
    final alamat = (pesanan['alamat'] ??
            pesanan['alamat_pengiriman'] ??
            pesanan['alamat_lengkap'] ??
            '-')
        .toString();
    final metode = pesanan['metode_pembayaran']?.toString().toUpperCase() ?? '-';
    final isCod = metode == 'COD';
    final total = _formatRupiah(
      pesanan['total_harga'] ?? pesanan['total_bayar'] ?? pesanan['total'] ?? 0,
    );
    final sedangProses = kurir.sedangProsesPesananId == id;

    final badgeColor =
        sudahDiambil ? const Color(0xFF0077C2) : const Color(0xFFEF6C00);
    final badgeBg =
        sudahDiambil ? const Color(0xFFE3F2FD) : const Color(0xFFFFF3E0);
    final badgeLabel = sudahDiambil ? 'SEDANG DIANTAR' : 'PERLU DIAMBIL';

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: Colors.grey.shade200),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  nomor,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                    color: Color(0xFF1A202C),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: badgeBg,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    badgeLabel,
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: badgeColor,
                    ),
                  ),
                ),
              ],
            ),
            const Divider(height: 18),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.person_rounded,
                  size: 18,
                  color: Color(0xFF0077C2),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        penerima,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 13.5,
                        ),
                      ),
                      if (noHp.isNotEmpty)
                        Text(
                          noHp,
                          style: const TextStyle(
                            fontSize: 12,
                            color: Colors.black54,
                          ),
                        ),
                    ],
                  ),
                ),
                if (noHp.isNotEmpty)
                  IconButton(
                    tooltip: 'Telepon Penerima',
                    onPressed: () => _teleponPenerima(context, noHp),
                    icon: const Icon(
                      Icons.call_rounded,
                      color: Color(0xFF00A859),
                      size: 20,
                    ),
                    visualDensity: VisualDensity.compact,
                  ),
                Builder(
                  builder: (_) {
                    final room = 'kurir_pesanan_$id';
                    final unread = kurir.unreadCount(room);
                    return Stack(
                      clipBehavior: Clip.none,
                      children: [
                        IconButton(
                          tooltip: 'Chat Pelanggan',
                          onPressed: () {
                            kurir.resetUnread(room);
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => ChatKurirScreen(
                                  room: room,
                                  namaPelanggan: penerima,
                                ),
                              ),
                            );
                          },
                          icon: const Icon(
                            Icons.chat_bubble_rounded,
                            color: Color(0xFF0077C2),
                            size: 20,
                          ),
                          visualDensity: VisualDensity.compact,
                        ),
                        if (unread > 0)
                          Positioned(
                            right: 2,
                            top: 2,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 5,
                                vertical: 1,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.red.shade600,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                '$unread',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),
                      ],
                    );
                  },
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.location_on_rounded,
                  size: 18,
                  color: Colors.redAccent,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    alamat,
                    style: const TextStyle(fontSize: 12.5, height: 1.35),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: isCod
                    ? const Color(0xFFFFF8E1)
                    : const Color(0xFFF1F8E9),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    isCod ? 'Bayar di Tempat (COD)' : 'Sudah Dibayar ($metode)',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: isCod
                          ? const Color(0xFFE65100)
                          : const Color(0xFF2E7D32),
                    ),
                  ),
                  Text(
                    total,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF1A202C),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            if (sedangProses)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: Center(
                  child: SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(strokeWidth: 2.5),
                  ),
                ),
              )
            else if (!sudahDiambil)
              Row(
                children: [
                  OutlinedButton.icon(
                    onPressed: () => _bukaPeta(context, alamat),
                    icon: const Icon(Icons.map_rounded, size: 17),
                    label: const Text('Peta'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFF0077C2),
                      side: const BorderSide(color: Color(0xFF0077C2)),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () => _terimaPesanan(context, id),
                      icon: const Icon(
                        Icons.delivery_dining_rounded,
                        size: 18,
                      ),
                      label: const Text('Terima & Antar'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF0077C2),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                  ),
                ],
              )
            else
              Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _bukaPeta(context, alamat),
                          icon: const Icon(Icons.navigation_rounded, size: 16),
                          label: const Text('Navigasi'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: const Color(0xFF0077C2),
                            side: const BorderSide(color: Color(0xFF0077C2)),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => LaporLokasiScreen(
                                  pesananId: id,
                                  nomorPesanan: nomor,
                                ),
                              ),
                            );
                          },
                          icon: const Icon(
                            Icons.edit_location_alt_rounded,
                            size: 16,
                          ),
                          label: const Text('Lapor Lokasi'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF0077C2),
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () => _uploadBuktiSampai(context, id),
                      icon: const Icon(Icons.camera_alt_rounded, size: 17),
                      label: const Text('Selesaikan (Foto Bukti Sampai)'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF00A859),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
