import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/kurir_provider.dart';

class LaporLokasiScreen extends StatefulWidget {
  final int pesananId;
  final String nomorPesanan;

  const LaporLokasiScreen({
    super.key,
    required this.pesananId,
    required this.nomorPesanan,
  });

  @override
  State<LaporLokasiScreen> createState() => _LaporLokasiScreenState();
}

class _LaporLokasiScreenState extends State<LaporLokasiScreen> {
  String _statusPilihan = 'Menuju ke alamat Anda';
  final _lokasiCtrl = TextEditingController();
  final _deskCtrl = TextEditingController();
  bool _mengirim = false;

  static const List<String> _daftarStatus = [
    'Pesanan diambil kurir',
    'Menuju ke alamat Anda',
    'Dalam perjalanan',
    'Berhenti sebentar / macet',
    'Hampir sampai lokasi',
    'Sudah di depan rumah / lokasi',
  ];

  @override
  void dispose() {
    _lokasiCtrl.dispose();
    _deskCtrl.dispose();
    super.dispose();
  }

  Future<void> _kirim() async {
    final lokasi = _lokasiCtrl.text.trim();
    final judul = _statusPilihan;
    final deskripsiGabung = [
      if (lokasi.isNotEmpty) 'Lokasi: $lokasi',
      if (_deskCtrl.text.trim().isNotEmpty) _deskCtrl.text.trim(),
    ].join(' — ');

    setState(() => _mengirim = true);
    final err = await context.read<KurirProvider>().laporKeadaan(
          widget.pesananId,
          judul: judul,
          deskripsi: deskripsiGabung,
        );
    if (!mounted) return;
    setState(() => _mengirim = false);

    if (err == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Timeline lacak pesanan berhasil diperbarui!'),
          backgroundColor: Color(0xFF00A859),
        ),
      );
      Navigator.pop(context, true);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(err),
          backgroundColor: Colors.red.shade700,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F7FA),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0077C2),
        foregroundColor: Colors.white,
        elevation: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Lapor Lokasi Sekarang',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
            Text(
              widget.nomorPesanan,
              style: const TextStyle(fontSize: 11.5, color: Colors.white70),
            ),
          ],
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'Status Pengiriman:',
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: Colors.black54,
            ),
          ),
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(
            initialValue: _statusPilihan,
            decoration: InputDecoration(
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            items: _daftarStatus
                .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                .toList(),
            onChanged: (val) {
              if (val != null) setState(() => _statusPilihan = val);
            },
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _lokasiCtrl,
            decoration: InputDecoration(
              labelText: 'Lokasi Terkini (Opsional)',
              hintText: 'Contoh: Sudah melewati Jl. Diponegoro',
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              suffixIcon: IconButton(
                tooltip: 'Ambil Posisi GPS Sekarang',
                icon: const Icon(
                  Icons.my_location_rounded,
                  color: Color(0xFF0077C2),
                ),
                onPressed: () async {
                  final messenger = ScaffoldMessenger.of(context);
                  final kurir = context.read<KurirProvider>();
                  final err = await kurir.perbaruiLokasiGps();
                  if (!mounted) return;
                  if (err != null) {
                    messenger.showSnackBar(
                      SnackBar(content: Text(err)),
                    );
                    return;
                  }
                  final pos = kurir.posisiSekarang;
                  if (pos != null) {
                    setState(() {
                      _lokasiCtrl.text = kurir.alamatSekarang ??
                          '${pos.latitude.toStringAsFixed(5)}, ${pos.longitude.toStringAsFixed(5)}';
                    });
                    messenger.showSnackBar(
                      const SnackBar(
                        content: Text('Posisi GPS terbaru berhasil diambil!'),
                        backgroundColor: Color(0xFF00A859),
                      ),
                    );
                  }
                },
              ),
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _deskCtrl,
            maxLines: 3,
            decoration: InputDecoration(
              labelText: 'Deskripsi Tambahan (Opsional)',
              hintText: 'Contoh: Perkiraan sampai 10 menit lagi',
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
          const SizedBox(height: 24),
          SizedBox(
            height: 48,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF0077C2),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: _mengirim ? null : _kirim,
              icon: _mengirim
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.send_rounded),
              label: Text(
                _mengirim ? 'Mengirim...' : 'Kirim Pembaruan Timeline',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
