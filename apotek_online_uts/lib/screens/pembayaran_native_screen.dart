import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../services/dio_client.dart';
import 'pesanan_detail_screen.dart';

class PembayaranNativeScreen extends StatefulWidget {
  final int pesananId;
  final String nomorPesanan;
  final String metode;
  final int nominal;
  final String paymentCode;

  const PembayaranNativeScreen({
    super.key,
    required this.pesananId,
    required this.nomorPesanan,
    required this.metode,
    required this.nominal,
    required this.paymentCode,
  });

  @override
  State<PembayaranNativeScreen> createState() => _PembayaranNativeScreenState();
}

class _PembayaranNativeScreenState extends State<PembayaranNativeScreen> {
  Timer? _pollTimer;
  bool _berhasil = false;

  @override
  void initState() {
    super.initState();
    _pollTimer = Timer.periodic(const Duration(seconds: 3), (_) async {
      try {
        final res = await DioClient.instance.get('/pesanan/${widget.pesananId}');
        final data = DioClient.prosesData(res);
        final status =
            (data is Map ? data['status'] : null)?.toString().toLowerCase() ??
                '';
        if (status.isNotEmpty && status != 'menunggu_pembayaran' && mounted) {
          _pollTimer?.cancel();
          setState(() => _berhasil = true);
          Future.delayed(const Duration(seconds: 2), () {
            if (!mounted) return;
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (_) =>
                    PesananDetailScreen(pesananId: widget.pesananId),
              ),
            );
          });
        }
      } catch (_) {}
    });
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF0F172A),
        elevation: 0,
        title: const Text(
          'Pembayaran Pesanan',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
        ),
      ),
      body: _berhasil ? _tampilanBerhasil() : _tampilanInstruksi(),
    );
  }

  Widget _tampilanBerhasil() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0.0, end: 1.0),
            duration: const Duration(milliseconds: 500),
            curve: Curves.elasticOut,
            builder: (_, scale, child) =>
                Transform.scale(scale: scale, child: child),
            child: const CircleAvatar(
              radius: 44,
              backgroundColor: Color(0xFFDCFCE7),
              child: Icon(
                Icons.check_circle_rounded,
                color: Color(0xFF16A34A),
                size: 64,
              ),
            ),
          ),
          const SizedBox(height: 18),
          const Text(
            'Pembayaran Berhasil!',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 6),
          const Text(
            'Mengarahkan ke rincian pesanan...',
            style: TextStyle(fontSize: 13.5, color: Color(0xFF64748B)),
          ),
        ],
      ),
    );
  }

  Widget _tampilanInstruksi() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Column(
              children: [
                Text(
                  'Pembayaran via ${widget.metode}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Total: Rp${widget.nominal}',
                  style: const TextStyle(
                    color: Color(0xFF0284C7),
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  widget.metode == 'QRIS'
                      ? 'Scan QRIS di bawah ini:'
                      : 'Nomor Virtual Account:',
                  style: const TextStyle(fontSize: 12, color: Colors.black54),
                ),
                const SizedBox(height: 10),
                if (widget.metode == 'QRIS')
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: QrImageView(
                      data: widget.paymentCode,
                      version: QrVersions.auto,
                      size: 210,
                    ),
                  )
                else
                  SelectableText(
                    widget.paymentCode,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.1,
                    ),
                  ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: widget.paymentCode));
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Kode pembayaran disalin!')),
                    );
                  },
                  icon: const Icon(Icons.copy_rounded, size: 16),
                  label: const Text('Salin Kode'),
                ),
                const SizedBox(height: 8),
                Text(
                  'No. Pesanan: ${widget.nomorPesanan}',
                  style: const TextStyle(fontSize: 11, color: Colors.black45),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF00A859),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            onPressed: () => Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (_) =>
                    PesananDetailScreen(pesananId: widget.pesananId),
              ),
            ),
            child: const Text(
              'Lihat Rincian Pesanan',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}
