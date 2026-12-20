import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/kurir_provider.dart';

class LengkapiNoHpScreen extends StatefulWidget {
  const LengkapiNoHpScreen({super.key});

  @override
  State<LengkapiNoHpScreen> createState() => _LengkapiNoHpScreenState();
}

class _LengkapiNoHpScreenState extends State<LengkapiNoHpScreen> {
  final _hpCtrl = TextEditingController();

  @override
  void dispose() {
    _hpCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final kurir = context.watch<KurirProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Lengkapi Nomor HP Kurir',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
        ),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF0F172A),
        elevation: 0,
      ),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Icon(
              Icons.phone_android_rounded,
              size: 64,
              color: Color(0xFF0284C7),
            ),
            const SizedBox(height: 16),
            const Text(
              'Satu Langkah Lagi',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Color(0xFF0F172A),
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Masukkan nomor HP / WhatsApp aktif Anda agar pelanggan dapat menghubungi Anda saat pengantaran pesanan.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Color(0xFF64748B), fontSize: 13.5),
            ),
            const SizedBox(height: 20),
            if (kurir.galat != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(
                  kurir.galat!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Color(0xFFDC2626)),
                ),
              ),
            TextField(
              controller: _hpCtrl,
              keyboardType: TextInputType.phone,
              decoration: InputDecoration(
                labelText: 'Nomor HP / WhatsApp',
                hintText: '0812xxxxxxxx',
                prefixIcon: const Icon(Icons.phone_outlined),
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 48,
              child: ElevatedButton(
                onPressed: kurir.sedangMemuat
                    ? null
                    : () async {
                        final hp = _hpCtrl.text.trim();
                        if (hp.isEmpty) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Nomor HP tidak boleh kosong.'),
                            ),
                          );
                          return;
                        }
                        await kurir.simpanNoHp(hp);
                      },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF0284C7),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: kurir.sedangMemuat
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text(
                        'Simpan & Lanjutkan',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
