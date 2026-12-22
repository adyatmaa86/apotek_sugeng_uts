import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/pesanan_model.dart';
import '../services/dio_client.dart';
import 'ruang_chat_screen.dart';

/// Halaman Lacak Paket dengan Google Maps, estimasi tiba, info kurir, dan timeline pengiriman.
class LacakPesananScreen extends StatefulWidget {
  final PesananModel pesanan;

  const LacakPesananScreen({super.key, required this.pesanan});

  @override
  State<LacakPesananScreen> createState() => _LacakPesananScreenState();
}

class _LacakPesananScreenState extends State<LacakPesananScreen> {
  bool _tampilkanSemua = false;
  bool _sudahPusatkanKamera = false;
  Timer? _pollingTimer;
  LatLng _posisiKurirSekarang = _posisiKurir;
  LatLng _posisiTujuanSekarang = _posisiTujuanDefault;
  String? _kurirNamaLive;
  String? _kurirTelpLive;
  String? _statusLive;
  GoogleMapController? _mapController;
  List<_TimelineItem> _timelineLive = [];
  List<LatLng> _ruteJalan = [];
  BitmapDescriptor? _ikonMotor;

  // Contoh posisi awal kurir / tujuan (fallback jika koordinat belum tersedia)
  static const LatLng _posisiKurir = LatLng(-7.963500, 112.625800);
  static const LatLng _posisiTujuanDefault = LatLng(-7.971200, 112.630500);

  @override
  void initState() {
    super.initState();
    _muatIkonMotor();
    _muatTrackingLive();
    _pollingTimer = Timer.periodic(
      const Duration(seconds: 6),
      (_) => _muatTrackingLive(),
    );
  }

  @override
  void dispose() {
    _pollingTimer?.cancel();
    super.dispose();
  }

  Future<void> _muatIkonMotor() async {
    try {
      final data = await rootBundle.load('assets/images/shoope-rider.png');
      final ikon = BitmapDescriptor.bytes(
        data.buffer.asUint8List(),
        width: 44,
        height: 44,
      );
      if (mounted) setState(() => _ikonMotor = ikon);
    } catch (e) {
      debugPrint('Gagal muat ikon motor: $e');
    }
  }

  Future<void> _muatTrackingLive() async {
    try {
      final res = await DioClient.instance.get(
        '/pesanan/${widget.pesanan.id}/tracking',
      );
      final data = DioClient.prosesData(res);
      if (data is Map<String, dynamic> && mounted) {
        final lat = double.tryParse(data['kurir_lat']?.toString() ?? '');
        final lng = double.tryParse(data['kurir_lng']?.toString() ?? '');
        final tLat = double.tryParse(
          (data['alamat_latitude'] ?? data['tujuan_lat'])?.toString() ?? '',
        );
        final tLng = double.tryParse(
          (data['alamat_longitude'] ?? data['tujuan_lng'])?.toString() ?? '',
        );
        final rawList = (data['trackings'] as List? ?? [])
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();

        final tujuanBerubah =
            tLat != null &&
            tLng != null &&
            (_posisiTujuanSekarang.latitude != tLat ||
                _posisiTujuanSekarang.longitude != tLng);
        final kurirBerubah =
            lat != null &&
            lng != null &&
            (_posisiKurirSekarang.latitude != lat ||
                _posisiKurirSekarang.longitude != lng);
        final perluRute = _ruteJalan.isEmpty || tujuanBerubah || kurirBerubah;

        setState(() {
          if (tLat != null && tLng != null) {
            _posisiTujuanSekarang = LatLng(tLat, tLng);
          }
          if (lat != null && lng != null) {
            _posisiKurirSekarang = LatLng(lat, lng);
            if (!_sudahPusatkanKamera) {
              _sudahPusatkanKamera = true;
              _mapController?.animateCamera(
                CameraUpdate.newLatLng(_posisiKurirSekarang),
              );
            }
          }
          _statusLive = data['status']?.toString().toLowerCase();
          _kurirNamaLive = data['kurir_nama']?.toString();
          _kurirTelpLive = data['kurir_no_hp']?.toString();
          if (rawList.isNotEmpty) {
            _timelineLive = List.generate(rawList.length, (i) {
              final item = rawList[i];
              final dt = DateTime.tryParse(
                item['created_at']?.toString() ?? '',
              )?.toLocal();
              final waktuStr = dt != null
                  ? '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}:${dt.second.toString().padLeft(2, '0')}'
                  : (item['created_at'] ?? '')
                      .toString()
                      .split('T')
                      .last
                      .split('.')
                      .first;
              return _TimelineItem(
                waktu: waktuStr,
                judul: item['judul']?.toString() ?? '',
                deskripsi: item['deskripsi']?.toString() ?? '',
                kurirNama: i == 0 ? _kurirNamaLive : null,
                kurirTelp: i == 0 ? _kurirTelpLive : null,
                aktif: i == 0 && _statusLive == 'selesai',
              );
            });
          }
        });
        if (perluRute) {
          await _ambilRuteJalan();
        }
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

  Future<void> _ambilRuteJalan() async {
    try {
      final res = await DioClient.instance.get(
        '/rute-jalan',
        queryParameters: {
          'origin_lat': _posisiKurirSekarang.latitude,
          'origin_lng': _posisiKurirSekarang.longitude,
          'dest_lat': _posisiTujuanSekarang.latitude,
          'dest_lng': _posisiTujuanSekarang.longitude,
        },
      );
      final data = DioClient.prosesData(res);
      final encoded = (data is Map ? data['encoded_polyline'] : null)?.toString() ?? '';
      if (encoded.isNotEmpty && mounted) {
        setState(() => _ruteJalan = _decodePolyline(encoded));
      }
    } catch (_) {}
  }

  List<LatLng> _decodePolyline(String encoded) {
    final List<LatLng> points = [];
    int index = 0, len = encoded.length;
    int lat = 0, lng = 0;

    while (index < len) {
      int b, shift = 0, result = 0;
      do {
        b = encoded.codeUnitAt(index++) - 63;
        result |= (b & 0x1f) << shift;
        shift += 5;
      } while (b >= 0x20);
      final dlat = (result & 1) != 0 ? ~(result >> 1) : (result >> 1);
      lat += dlat;

      shift = 0;
      result = 0;
      do {
        b = encoded.codeUnitAt(index++) - 63;
        result |= (b & 0x1f) << shift;
        shift += 5;
      } while (b >= 0x20);
      final dlng = (result & 1) != 0 ? ~(result >> 1) : (result >> 1);
      lng += dlng;

      points.add(LatLng(lat / 1E5, lng / 1E5));
    }
    return points;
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
        icon: _ikonMotor ?? BitmapDescriptor.defaultMarker,
        anchor: const Offset(0.5, 0.5),
        flat: true,
        infoWindow: const InfoWindow(title: 'Posisi Kurir'),
      ),
      Marker(
        markerId: const MarkerId('tujuan'),
        position: _posisiTujuanSekarang,
        infoWindow: const InfoWindow(title: 'Alamat Tujuan'),
      ),
    };

    final polylines = <Polyline>{
      Polyline(
        polylineId: const PolylineId('rute_pengiriman'),
        points: _ruteJalan.isNotEmpty
            ? _ruteJalan
            : [_posisiKurirSekarang, _posisiTujuanSekarang],
        color: const Color(0xFF0D9488),
        width: 5,
      ),
    };

    final timeline = <_TimelineItem>[
      _TimelineItem(
        waktu: p.createdAt,
        judul: p.status.toLowerCase() == 'dikirim'
            ? 'Sedang dalam pengiriman'
            : 'Menyiapkan pengiriman',
        deskripsi: p.status.toLowerCase() == 'dikirim'
            ? 'Paket Anda sedang dikirim oleh kurir.'
            : 'Paket sedang disiapkan apoteker.',
        kurirNama: kurirNama,
        kurirTelp: kurirTelp,
        aktif: true,
      ),
    ];

    final activeTimeline = _timelineLive.isNotEmpty ? _timelineLive : timeline;
    final tampilList = _tampilkanSemua
        ? activeTimeline
        : activeTimeline.take(2).toList();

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
                  content: Text(
                    'Hubungi kurir atau apotek jika paket terlambat.',
                  ),
                ),
              );
            },
          ),
        ],
      ),
      body: RefreshIndicator(
        color: const Color(0xFF0284C7),
        onRefresh: _muatTrackingLive,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
          // Peta Rute Pengiriman
          SizedBox(
            height: 220,
            child: GoogleMap(
              onMapCreated: (c) => _mapController = c,
              initialCameraPosition: const CameraPosition(
                target: _posisiKurir,
                zoom: 14,
              ),
              markers: markers,
              polylines: polylines,
              myLocationButtonEnabled: false,
              zoomControlsEnabled: true,
              zoomGesturesEnabled: true,
              scrollGesturesEnabled: true,
              gestureRecognizers: {
                Factory<OneSequenceGestureRecognizer>(
                  () => EagerGestureRecognizer(),
                ),
              },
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
                        kurirNama,
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => RuangChatScreen(
                              room: 'kurir_pesanan_${p.id}',
                              judul: 'Chat: $kurirNama',
                              pengirim: 'pelanggan',
                            ),
                          ),
                        );
                      },
                      icon: const Icon(
                        Icons.chat_bubble_outline_rounded,
                        size: 16,
                        color: Color(0xFF0284C7),
                      ),
                      label: const Text(
                        'Chat',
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
                  final isLast = identical(item, tampilList.last);
                  final judulLower = item.judul.toLowerCase();
                  final tampilCentang =
                      judulLower.contains('menuju ke alamat') ||
                          judulLower.contains('telah sampai') ||
                          judulLower.contains('diterima') ||
                          judulLower.contains('sudah di depan');
                  return IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SizedBox(
                          width: 64,
                          child: Padding(
                            padding: const EdgeInsets.only(bottom: 18),
                            child: Text(
                              item.waktu,
                              style: const TextStyle(
                                fontSize: 11.5,
                                color: Color(0xFF64748B),
                                height: 1.3,
                              ),
                            ),
                          ),
                        ),
                        SizedBox(
                          width: 20,
                          child: Column(
                            children: [
                              Icon(
                                tampilCentang
                                    ? Icons.check_circle
                                    : Icons.circle,
                                size: tampilCentang ? 18 : 10,
                                color: tampilCentang
                                    ? const Color(0xFF0D9488)
                                    : const Color(0xFFCBD5E1),
                              ),
                              if (!isLast)
                                Expanded(
                                  child: Container(
                                    width: 2,
                                    color: tampilCentang
                                        ? const Color(0xFF0D9488)
                                        : const Color(0xFFCBD5E1),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.only(bottom: 18),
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
                                        onTap: () =>
                                            _hubungiKurir(item.kurirTelp ?? ''),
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
