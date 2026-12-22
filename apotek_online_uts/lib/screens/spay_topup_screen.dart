import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:idn_finlogos/idn_finlogos.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../providers/spay_provider.dart';
import '../services/dio_client.dart';

class SpayTopupScreen extends StatefulWidget {
  final Map<String, dynamic>? instruksiAwal;

  const SpayTopupScreen({super.key, this.instruksiAwal});

  @override
  State<SpayTopupScreen> createState() => _SpayTopupScreenState();
}

class _SpayTopupScreenState extends State<SpayTopupScreen> {
  final _nominalCtrl = TextEditingController(text: '50000');
  String _metode = 'BRI';
  bool _memproses = false;
  bool _berhasil = false;
  Map<String, dynamic>? _instruksi;
  Timer? _pollTimer;

  static const _pilihanNominal = [20000, 50000, 100000, 250000];
  static const _metodeList = [
    {'kode': 'BRI', 'nama': 'BRI Virtual Account', 'ikon': Icons.account_balance},
    {'kode': 'BCA', 'nama': 'BCA Virtual Account', 'ikon': Icons.account_balance},
    {'kode': 'MANDIRI', 'nama': 'Mandiri Virtual Account', 'ikon': Icons.account_balance},
    {'kode': 'QRIS', 'nama': 'QRIS (Semua E-Wallet & Bank)', 'ikon': Icons.qr_code_2_rounded},
  ];

  @override
  void initState() {
    super.initState();
    if (widget.instruksiAwal != null) {
      _instruksi = Map<String, dynamic>.from(widget.instruksiAwal!);
      final extId = _instruksi?['external_id']?.toString() ?? '';
      if (extId.isNotEmpty) _mulaiCekStatus(extId);
    }
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _nominalCtrl.dispose();
    super.dispose();
  }

  void _mulaiCekStatus(String externalId) {
    _pollTimer?.cancel();
    _pollTimer = Timer.periodic(const Duration(seconds: 3), (_) async {
      try {
        final res = await DioClient.instance.get('/spay/saldo');
        final data = DioClient.prosesData(res);
        final riwayat = (data is Map ? data['riwayat'] : null) as List? ?? [];
        final sudahPaid = riwayat.any(
          (e) =>
              e is Map &&
              e['external_id']?.toString() == externalId &&
              e['status']?.toString() == 'PAID',
        );
        if (sudahPaid && mounted) {
          _pollTimer?.cancel();
          setState(() => _berhasil = true);
          context.read<SpayProvider>().muatSaldo();
          Future.delayed(const Duration(seconds: 2), () {
            if (mounted) Navigator.pop(context);
          });
        }
      } catch (_) {}
    });
  }

  Future<void> _buatPembayaran() async {
    final nominal = int.tryParse(_nominalCtrl.text.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
    if (nominal < 10000) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Minimal isi saldo Rp10.000')),
      );
      return;
    }

    setState(() => _memproses = true);
    try {
      final res = await DioClient.instance.post(
        '/spay/topup',
        data: {'nominal': nominal, 'metode': _metode},
      );
      final data = DioClient.prosesData(res);
      if (data is Map && mounted) {
        final map = Map<String, dynamic>.from(data);
        setState(() => _instruksi = map);
        final extId = map['external_id']?.toString() ?? '';
        if (extId.isNotEmpty) _mulaiCekStatus(extId);
      }
    } catch (e) {
      if (mounted) {
        String pesan = 'Gagal membuat pembayaran. Silakan coba lagi.';
        if (e is DioException &&
            e.response?.data is Map &&
            e.response?.data['message'] != null) {
          pesan = e.response!.data['message'].toString();
        } else if (e is DioException &&
            (e.type == DioExceptionType.connectionTimeout ||
                e.type == DioExceptionType.connectionError)) {
          pesan = 'Koneksi ke server terputus. Periksa internet Anda.';
        }
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(pesan), backgroundColor: Colors.red.shade700),
        );
      }
    }
    if (mounted) setState(() => _memproses = false);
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
          'Isi Saldo S Pay',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
        ),
      ),
      body: _berhasil
          ? _tampilanBerhasil()
          : (_instruksi != null ? _tampilanInstruksi() : _tampilanForm()),
    );
  }

  Widget _tampilanBerhasil() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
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
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: Color(0xFF0F172A),
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Saldo S Pay Anda sudah otomatis bertambah.',
              style: TextStyle(fontSize: 13.5, color: Color(0xFF64748B)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _tampilanForm() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text(
          'Nominal Isi Saldo',
          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _nominalCtrl,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(
            prefixText: 'Rp ',
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          children: _pilihanNominal.map((n) {
            return ActionChip(
              label: Text('Rp${n ~/ 1000}rb'),
              onPressed: () => setState(() => _nominalCtrl.text = '$n'),
            );
          }).toList(),
        ),
        const SizedBox(height: 20),
        const Text(
          'Pilih Metode Pembayaran (Xendit Native)',
          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
        ),
        const SizedBox(height: 8),
        ..._metodeList.map((m) {
          final kode = m['kode'] as String;
          final terpilih = _metode == kode;
          final slug = kode.toLowerCase();
          final meta = IdnFinLogos.get(slug);
          return Card(
            margin: const EdgeInsets.only(bottom: 8),
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: BorderSide(
                color: terpilih
                    ? const Color(0xFF0284C7)
                    : const Color(0xFFE2E8F0),
                width: terpilih ? 1.5 : 1,
              ),
            ),
            child: ListTile(
              leading: meta != null
                  ? SizedBox(
                      width: 44,
                      height: 28,
                      child: SvgPicture.asset(
                        meta.assetPath,
                        fit: BoxFit.contain,
                      ),
                    )
                  : Icon(
                      m['ikon'] as IconData,
                      color: terpilih
                          ? const Color(0xFF0284C7)
                          : const Color(0xFF64748B),
                    ),
              title: Text(
                m['nama'] as String,
                style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
              ),
              trailing: Icon(
                terpilih
                    ? Icons.radio_button_checked
                    : Icons.radio_button_off,
                color: const Color(0xFF0284C7),
              ),
              onTap: () => setState(() => _metode = kode),
            ),
          );
        }),
        const SizedBox(height: 20),
        SizedBox(
          height: 48,
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF0284C7),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            onPressed: _memproses ? null : _buatPembayaran,
            child: _memproses
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Text(
                    'Bayar Sekarang',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                  ),
          ),
        ),
      ],
    );
  }

  Widget _tampilanInstruksi() {
    final metode = _instruksi?['metode']?.toString() ?? '-';
    final kode = _instruksi?['payment_code']?.toString() ?? '-';
    final extId = _instruksi?['external_id']?.toString() ?? '-';
    final nominal = _instruksi?['nominal']?.toString() ?? '0';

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
                  'Pembayaran via $metode',
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 6),
                Text('Nominal: Rp$nominal',
                    style: const TextStyle(color: Color(0xFF0284C7), fontWeight: FontWeight.w700)),
                const SizedBox(height: 16),
                Text(
                  metode == 'QRIS' ? 'Scan QRIS di bawah ini:' : 'Nomor Virtual Account:',
                  style: const TextStyle(fontSize: 12, color: Colors.black54),
                ),
                const SizedBox(height: 10),
                if (metode == 'QRIS')
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: QrImageView(
                      data: kode,
                      version: QrVersions.auto,
                      size: 210,
                    ),
                  )
                else
                  SelectableText(
                    kode,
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
                    Clipboard.setData(ClipboardData(text: kode));
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Kode pembayaran disalin!')),
                    );
                  },
                  icon: const Icon(Icons.copy_rounded, size: 16),
                  label: const Text('Salin Kode'),
                ),
                const SizedBox(height: 8),
                Text(
                  'ID Transaksi: $extId',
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
            onPressed: () => Navigator.pop(context),
            child: const Text(
              'Selesai / Cek Saldo',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}
