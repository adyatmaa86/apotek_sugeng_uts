import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/pesanan_model.dart';
import '../services/dio_client.dart';

/// Halaman Lacak Paket dengan Google Maps, estimasi tiba, info kurir, dan timeline pengiriman.
class LacakPesananScreen extends StatefulWidget {
  final PesananModel pesanan;

  const LacakPesananScreen({super.key, required this.pesanan});

  @override
  State<LacakPesananScreen> createState() => _LacakPesananScreenState();
}

class _LacakPesananScreenState extends State<LacakPesananScreen> {
  bool _tampilkanSemua = false;
  Timer? _pollingTimer;
  LatLng _posisiKurirSekarang = _posisiKurir;
  String? _kurirNamaLive;
  String? _kurirTelpLive;
  List<_TimelineItem> _timelineLive = [];

  // Koordinat Apotek Sugeng (asal) dan contoh posisi kurir / tujuan
  static const LatLng _posisiApotek = LatLng(-7.956889, 112.622714);
  static const LatLng _posisiKurir = LatLng(-7.963500, 112.625800);
  static const LatLng _posisiTujuan = LatLng(-7.971200, 112.630500);

  @override
  void initState() {
    super.initState();
    _muatTrackingLive();
    _pollingTimer = Timer.periodic(
      const Duration(seconds: 10),
      (_) => _muatTrackingLive(),
    );
  }

  @override
  void dispose() {
    _pollingTimer?.cancel();
    super.dispose();
  }

  Future<void> _muatTrackingLive() async {
    try {
      final res = await DioClient.instance
          .get('/pesanan/${widget.pesanan.id}/tracking');
      final data = DioClient.prosesData(res);
      if (data is Map<String, dynamic> && mounted) {
        final lat = (data['kurir_lat'] as num?)?.toDouble();
        final lng = (data['kurir_lng'] as num?)?.toDouble();
        final rawList = (data['trackings'] as List? ?? [])
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();

        setState(() {
          if (lat != null && lng != null) {
            _posisiKurirSekarang = LatLng(lat, lng);
          }
          _kurirNamaLive = data['kurir_nama']?.toString();
          _kurirTelpLive = data['kurir_no_hp']?.toString();
          if (rawList.isNotEmpty) {
            _timelineLive = List.generate(rawList.length, (i) {
              final item = rawList[i];
              return _TimelineItem(
                waktu: (item['created_at'] ?? '').toString().split('T').last.split('.').first,
                judul: item['judul']?.toString() ?? '',
                deskripsi: item['deskripsi']?.toString() ?? '',
                kurirNama: i == 0 ? _kurirNamaLive : null,
                kurirTelp: i == 0 ? _kurirTelpLive : null,
                aktif: i == 0,
              );
            });
          }
        });
      }
    } catch (_) {}
  }

  String _formatRupiah(int angka) {
    final s = angka.toString();
    final buf = StringBuffer();
    for (int i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) buf.write('.');
      buf.write(s[i]);
    }
    return 'Rp$buf';
  }

  Future<void> _hubungiKurir(String telepon) async {
    final uri = Uri(scheme: 'tel', path: telepon);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.pesanan;
    final isCod = p.metodePembayaran.toLowerCase() == 'cod';
    final kurirNama = _kurirNamaLive ?? p.kurir?.nama ?? 'Kurir Apotek Sugeng';
    final kurirTelp = _kurirTelpLive ?? '+62895329354705';
    final resi = p.nomorPesanan;

    final markers = <Marker>{
      Marker(
        markerId: const MarkerId('kurir'),
        position: _posisiKurirSekarang,
        infoWindow: const InfoWindow(title: 'Posisi Kurir'),
      ),
      const Marker(
        markerId: MarkerId('tujuan'),
        position: _posisiTujuan,
        infoWindow: InfoWindow(title: 'Alamat Tujuan'),
      ),
    };

    final polylines = <Polyline>{
      Polyline(
        polylineId: const PolylineId('rute_pengiriman'),
        points: [_posisiApotek, _posisiKurirSekarang, _posisiTujuan],
        color: const Color(0xFF0D9488),
        width: 5,
      ),
    };

    final timeline = <_TimelineItem>[
      _TimelineItem(
        waktu: 'Hari Ini\n1:52 PM',
        judul: 'Sedang dalam pengiriman',
        deskripsi: 'Paket Anda sedang dikirim.',
        kurirNama: kurirNama,
        kurirTelp: kurirTelp,
        aktif: true,
      ),
      const _TimelineItem(
        waktu: '11:16 AM',
        judul: 'Sedang transit',
        deskripsi: 'Paket telah tiba di hub pengantaran di Kota Malang.',
      ),
      const _TimelineItem(
        waktu: '4:26 AM',
        judul: 'Paket telah meninggalkan pusat penyortiran',
        deskripsi: 'Paket telah meninggalkan pusat penyortiran di Kedungkandang, Kota Malang.',
      ),
      const _TimelineItem(
        waktu: '3:44 AM',
        judul: 'Paket telah tiba di pusat penyortiran',
        deskripsi: 'Paket telah tiba di pusat penyortiran di Kedungkandang, Kota Malang.',
      ),
      const _TimelineItem(
        waktu: 'Kemarin\n7:33 PM',
        judul: 'Paket sudah di pick-up',
        deskripsi: 'Paket telah dibawa oleh jasa pengiriman Apotek Sugeng.',
      ),
      const _TimelineItem(
        waktu: 'Kemarin\n3:16 PM',
        judul: 'Menyiapkan pengiriman',
        deskripsi: 'Paket sedang disiapkan apoteker dan akan diserahkan kepada kurir.',
      ),
    ];

    final activeTimeline = _timelineLive.isNotEmpty ? _timelineLive : timeline;
    final tampilList =
        _tampilkanSemua ? activeTimeline : activeTimeline.take(2).toList();

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF0F172A),
        elevation: 0,
        centerTitle: true,
        title: const Text(
          'Lacak paket',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.help_outline_rounded),
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Hubungi kurir atau apotek jika paket terlambat.'),
                ),
              );
            },
          ),
        ],
      ),
      body: ListView(
        children: [
          // Peta Rute Pengiriman
          SizedBox(
            height: 220,
            child: GoogleMap(
              initialCameraPosition: const CameraPosition(
                target: _posisiKurir,
                zoom: 14,
              ),
              markers: markers,
              polylines: polylines,
              myLocationButtonEnabled: false,
              zoomControlsEnabled: false,
            ),
          ),

          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Estimasi tiba
                const Text.rich(
                  TextSpan(
                    text: 'Estimasi tiba: ',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF0F172A),
                    ),
                    children: [
                      TextSpan(
                        text: 'hari ini',
                        style: TextStyle(color: Color(0xFF0D9488)),
                      ),
                    ],
                  ),
                ),

                if (isCod) ...[
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFF10B981),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: const Text(
                          'COD',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 11,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Mohon siapkan uang tunai sejumlah ${_formatRupiah(p.total)}.',
                          style: const TextStyle(
                            fontSize: 13.5,
                            color: Color(0xFF334155),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],

                const Divider(height: 28, color: Color(0xFFE2E8F0)),

                // Info Kurir & Resi
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE0F2FE),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(
                        Icons.local_shipping_outlined,
                        color: Color(0xFF0284C7),
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        p.rajaongkirService ?? 'Kurir Apotek Sugeng',
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: () => _hubungiKurir(kurirTelp),
                      child: const Text(
                        'Hubungi',
                        style: TextStyle(
                          color: Color(0xFF0284C7),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Text(
                      resi,
                      style: const TextStyle(
                        fontSize: 13.5,
                        color: Color(0xFF334155),
                      ),
                    ),
                    const SizedBox(width: 6),
                    InkWell(
                      onTap: () {
                        Clipboard.setData(ClipboardData(text: resi));
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Nomor resi disalin')),
                        );
                      },
                      child: const Icon(
                        Icons.copy_rounded,
                        size: 16,
                        color: Color(0xFF64748B),
                      ),
                    ),
                  ],
                ),

                const Divider(height: 28, color: Color(0xFFE2E8F0)),

                // Timeline Pengiriman
                ...tampilList.map((item) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 18),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          width: 64,
                          child: Text(
                            item.waktu,
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: Color(0xFF64748B),
                              height: 1.3,
                            ),
                          ),
                        ),
                        Column(
                          children: [
                            Icon(
                              item.aktif
                                  ? Icons.check_circle
                                  : Icons.circle,
                              size: item.aktif ? 18 : 10,
                              color: item.aktif
                                  ? const Color(0xFF0D9488)
                                  : const Color(0xFFCBD5E1),
                            ),
                          ],
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.judul,
                                style: TextStyle(
                                  fontWeight: item.aktif
                                      ? FontWeight.bold
                                      : FontWeight.w600,
                                  fontSize: 13.5,
                                  color: const Color(0xFF0F172A),
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                item.deskripsi,
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  color: Color(0xFF475569),
                                ),
                              ),
                              if (item.kurirNama != null) ...[
                                const SizedBox(height: 8),
                                Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFF8FAFC),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Kurir  ${item.kurirNama}',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w600,
                                          fontSize: 13,
                                          color: Color(0xFF0F172A),
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      InkWell(
                                        onTap: () => _hubungiKurir(
                                          item.kurirTelp ?? '',
                                        ),
                                        child: Text(
                                          item.kurirTelp ?? '',
                                          style: const TextStyle(
                                            fontSize: 13,
                                            color: Color(0xFF0284C7),
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                }),

                const Text(
                  'Waktu ditampilkan dalam zona waktu lokal',
                  style: TextStyle(fontSize: 11.5, color: Color(0xFF94A3B8)),
                ),
                const SizedBox(height: 12),

                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: () =>
                        setState(() => _tampilkanSemua = !_tampilkanSemua),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFF0F172A),
                      side: const BorderSide(color: Color(0xFFE2E8F0)),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: Text(
                      _tampilkanSemua
                          ? 'Tampilkan lebih sedikit'
                          : 'Tampilkan lebih banyak',
                      style: const TextStyle(fontWeight: FontWeight.w600),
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

class _TimelineItem {
  final String waktu;
  final String judul;
  final String deskripsi;
  final String? kurirNama;
  final String? kurirTelp;
  final bool aktif;

  const _TimelineItem({
    required this.waktu,
    required this.judul,
    required this.deskripsi,
    this.kurirNama,
    this.kurirTelp,
    this.aktif = false,
  });
}
