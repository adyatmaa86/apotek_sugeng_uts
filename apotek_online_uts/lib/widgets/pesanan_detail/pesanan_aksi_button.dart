import 'package:flutter/material.dart';
import '../../models/pesanan_model.dart';

class PesananAksiButton extends StatelessWidget {
  final PesananModel pesanan;
  final bool sedangUbahStatus;
  final void Function(String statusTarget, String pesanSukses) onUbahStatus;

  const PesananAksiButton({
    super.key,
    required this.pesanan,
    required this.sedangUbahStatus,
    required this.onUbahStatus,
  });

  Future<void> _konfirmasiBatal(BuildContext context) async {
    final yakin = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        icon: const Icon(
          Icons.cancel_outlined,
          color: Color(0xFFDC2626),
          size: 40,
        ),
        title: const Text(
          'Batalkan Pesanan?',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        content: const Text(
          'Apakah Anda yakin ingin membatalkan pesanan ini? Tindakan ini tidak dapat dibatalkan.',
          style: TextStyle(fontSize: 13),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Kembali'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFDC2626),
              foregroundColor: Colors.white,
            ),
            child: const Text('Ya, Batalkan'),
          ),
        ],
      ),
    );
    if (yakin == true) {
      onUbahStatus('dibatalkan', 'Pesanan berhasil dibatalkan.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool bisaBayar = pesanan.status == 'menunggu_pembayaran' &&
        ['cod', 'transfer_manual']
            .contains(pesanan.metodePembayaran.toLowerCase());
    final bool bisaBatal = pesanan.status == 'menunggu_pembayaran' ||
        pesanan.status == 'menunggu_konfirmasi';

    if (bisaBayar || bisaBatal) {
      return Padding(
        padding: const EdgeInsets.only(top: 20, bottom: 10),
        child: Column(
          children: [
            if (bisaBayar) ...[
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: sedangUbahStatus
                      ? null
                      : () => onUbahStatus(
                            'menunggu_konfirmasi',
                            'Pembayaran diteruskan! Menunggu konfirmasi admin.',
                          ),
                  icon: sedangUbahStatus
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                      : const Icon(Icons.payments_outlined, size: 18),
                  label: Text(
                    pesanan.metodePembayaran == 'transfer_manual'
                        ? 'Saya Sudah Transfer (Konfirmasi)'
                        : 'Bayar Pesanan (COD)',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF005B82),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
            ],
            if (bisaBatal)
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed:
                      sedangUbahStatus ? null : () => _konfirmasiBatal(context),
                  icon: const Icon(Icons.cancel_outlined, size: 18),
                  label: const Text(
                    'Batalkan Pesanan',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFFDC2626),
                    side: const BorderSide(color: Color(0xFFDC2626)),
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              ),
          ],
        ),
      );
    }

    if (pesanan.status == 'dikirim') {
      return Padding(
        padding: const EdgeInsets.only(top: 20),
        child: SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: sedangUbahStatus
                ? null
                : () => onUbahStatus(
                      'selesai',
                      'Pesanan telah selesai diterima dengan baik.',
                    ),
            icon: sedangUbahStatus
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2,
                    ),
                  )
                : const Icon(Icons.check_circle_outline, size: 18),
            label: const Text(
              'Pesanan Sudah Sampai (Selesai)',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
              ),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF16A34A),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 13),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),
        ),
      );
    }

    return const SizedBox.shrink();
  }
}
