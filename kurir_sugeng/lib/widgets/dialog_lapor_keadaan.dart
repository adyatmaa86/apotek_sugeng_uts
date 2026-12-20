import 'package:flutter/material.dart';

class DialogLaporKeadaan {
  static Future<Map<String, String>?> tampilkan(BuildContext context) async {
    final judulCtrl = TextEditingController();
    final deskCtrl = TextEditingController();

    const presetStatus = [
      'Menuju ke alamat Anda',
      'Berhenti sebentar / macet',
      'Hampir sampai lokasi',
      'Sedang mencari alamat',
    ];

    final hasil = await showDialog<Map<String, String>>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setStateDialog) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: const Row(
            children: [
              Icon(Icons.track_changes_rounded, color: Color(0xFF0077C2)),
              SizedBox(width: 8),
              Text(
                'Lapor Keadaan Pengiriman',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Pilih status cepat atau tulis sendiri:',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.black54,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: presetStatus.map((preset) {
                    final terpilih = judulCtrl.text == preset;
                    return ActionChip(
                      label: Text(
                        preset,
                        style: TextStyle(
                          fontSize: 11.5,
                          color: terpilih
                              ? Colors.white
                              : const Color(0xFF0077C2),
                        ),
                      ),
                      backgroundColor: terpilih
                          ? const Color(0xFF0077C2)
                          : const Color(0xFFE3F2FD),
                      side: BorderSide.none,
                      onPressed: () {
                        setStateDialog(() {
                          judulCtrl.text = preset;
                        });
                      },
                    );
                  }).toList(),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: judulCtrl,
                  onChanged: (_) => setStateDialog(() {}),
                  decoration: InputDecoration(
                    labelText: 'Judul Status',
                    hintText: 'Contoh: Menuju ke alamat Anda',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: deskCtrl,
                  maxLines: 2,
                  decoration: InputDecoration(
                    labelText: 'Catatan Tambahan (Opsional)',
                    hintText: 'Contoh: Perkiraan sampai 10 menit lagi',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    isDense: true,
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Batal'),
            ),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF0077C2),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              onPressed: () {
                final judul = judulCtrl.text.trim();
                if (judul.isEmpty) {
                  ScaffoldMessenger.of(ctx).showSnackBar(
                    const SnackBar(
                      content: Text('Judul status tidak boleh kosong.'),
                    ),
                  );
                  return;
                }
                Navigator.pop(ctx, {
                  'judul': judul,
                  'deskripsi': deskCtrl.text.trim(),
                });
              },
              icon: const Icon(Icons.send_rounded, size: 16),
              label: const Text('Kirim Update'),
            ),
          ],
        ),
      ),
    );

    judulCtrl.dispose();
    deskCtrl.dispose();
    return hasil;
  }
}
