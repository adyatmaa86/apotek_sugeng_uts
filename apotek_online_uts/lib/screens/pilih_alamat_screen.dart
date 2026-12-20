import 'package:flutter/material.dart';

import '../controllers/alamat_controller.dart';
import '../controllers/checkout_controller.dart';
import '../models/alamat_model.dart';
import 'tambah_alamat_screen.dart';

/// Halaman untuk memilih, mengubah, atau menambah alamat pengiriman milik user aktif (GetX).
class PilihAlamatScreen extends StatelessWidget {
  final String? alamatDipilihId;

  const PilihAlamatScreen({super.key, this.alamatDipilihId});

  Future<void> _bukaTambahAtauUbah(
    BuildContext context,
    AlamatController ctrl, {
    AlamatModel? alamat,
  }) async {
    final checkoutCtrl = CheckoutController.to;
    ctrl.siapkanForm(alamat, checkoutCtrl);
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => TambahAlamatScreen(alamatAwal: alamat)),
    );
    if (!context.mounted) return;
    await ctrl.muatDaftarAlamat(force: true);
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = AlamatController.to;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ctrl.muatDaftarAlamat();
    });

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: const Text(
          'Pilih Alamat',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
        ),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF0F172A),
        elevation: 0,
      ),
      body: ListenableBuilder(
        listenable: Listenable.merge([
          ctrl.sedangMemuat,
          ctrl.daftarAlamat,
          ctrl.alamatDipilih,
        ]),
        builder: (context, _) {
          if (ctrl.sedangMemuat.value) {
            return const Center(
              child: CircularProgressIndicator(color: Color(0xFF0284C7)),
            );
          }

          if (ctrl.daftarAlamat.value.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.location_off_outlined,
                      size: 64,
                      color: Colors.grey.shade400,
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Belum ada alamat tersimpan',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF334155),
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Tambahkan alamat pengiriman Anda terlebih dahulu.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 13, color: Color(0xFF64748B)),
                    ),
                  ],
                ),
              ),
            );
          }

          return ListView(
            padding: const EdgeInsets.only(top: 8, bottom: 24),
            children: [
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Text(
                  'Alamat',
                  style: TextStyle(
                    fontSize: 13,
                    color: Color(0xFF64748B),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              ...ctrl.daftarAlamat.value.map((item) {
                final isSelected =
                    item.id ==
                    (ctrl.alamatDipilih.value?.id ?? alamatDipilihId);
                return Dismissible(
                  key: ValueKey(item.id),
                  direction: DismissDirection.endToStart,
                  background: Container(
                    color: const Color(0xFFDC2626),
                    alignment: Alignment.centerRight,
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.delete_outline_rounded, color: Colors.white),
                        SizedBox(width: 6),
                        Text(
                          'Hapus',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                  confirmDismiss: (_) async {
                    return await showDialog<bool>(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        title: const Text('Hapus Alamat?'),
                        content: Text(
                          'Alamat atas nama ${item.namaPenerima} akan dihapus.',
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(ctx, false),
                            child: const Text('Batal'),
                          ),
                          TextButton(
                            onPressed: () => Navigator.pop(ctx, true),
                            style: TextButton.styleFrom(
                              foregroundColor: const Color(0xFFDC2626),
                            ),
                            child: const Text('Hapus'),
                          ),
                        ],
                      ),
                    );
                  },
                  onDismissed: (_) => ctrl.hapusAlamat(item.id),
                  child: Container(
                    color: Colors.white,
                    child: Column(
                      children: [
                        InkWell(
                          onTap: () => Navigator.pop(context, item),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 14,
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Padding(
                                  padding: const EdgeInsets.only(top: 2),
                                  child: Icon(
                                    isSelected
                                        ? Icons.radio_button_checked
                                        : Icons.radio_button_unchecked,
                                    color: isSelected
                                        ? const Color(0xFF0284C7)
                                        : const Color(0xFF94A3B8),
                                    size: 22,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      RichText(
                                        text: TextSpan(
                                          style: const TextStyle(
                                            fontSize: 14,
                                            color: Color(0xFF0F172A),
                                          ),
                                          children: [
                                            TextSpan(
                                              text: item.namaPenerima,
                                              style: const TextStyle(
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                            const TextSpan(
                                              text: '  |  ',
                                              style: TextStyle(
                                                color: Color(0xFFCBD5E1),
                                              ),
                                            ),
                                            TextSpan(
                                              text: item.noHp,
                                              style: const TextStyle(
                                                color: Color(0xFF64748B),
                                                fontSize: 13,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        item.alamatBarisLengkap,
                                        style: const TextStyle(
                                          fontSize: 13,
                                          color: Color(0xFF334155),
                                          height: 1.35,
                                        ),
                                      ),
                                      if (item.wilayahRingkas.isNotEmpty) ...[
                                        const SizedBox(height: 2),
                                        Text(
                                          item.wilayahRingkas.toUpperCase(),
                                          style: const TextStyle(
                                            fontSize: 12.5,
                                            color: Color(0xFF475569),
                                            height: 1.35,
                                          ),
                                        ),
                                      ],
                                      if (item.isUtama) ...[
                                        const SizedBox(height: 8),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 2,
                                          ),
                                          decoration: BoxDecoration(
                                            border: Border.all(
                                              color: const Color(0xFF0284C7),
                                            ),
                                            borderRadius: BorderRadius.circular(
                                              4,
                                            ),
                                          ),
                                          child: const Text(
                                            'Utama',
                                            style: TextStyle(
                                              fontSize: 11,
                                              color: Color(0xFF0284C7),
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                TextButton(
                                  onPressed: () => _bukaTambahAtauUbah(
                                    context,
                                    ctrl,
                                    alamat: item,
                                  ),
                                  style: TextButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 4,
                                    ),
                                    minimumSize: Size.zero,
                                    tapTargetSize:
                                        MaterialTapTargetSize.shrinkWrap,
                                  ),
                                  child: const Text(
                                    'Ubah',
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: Color(0xFF64748B),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const Divider(height: 1, color: Color(0xFFF1F5F9)),
                      ],
                    ),
                  ),
                );
              }),
            ],
          );
        },
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.all(16),
          color: Colors.white,
          child: OutlinedButton.icon(
            onPressed: () => _bukaTambahAtauUbah(context, ctrl),
            style: OutlinedButton.styleFrom(
              foregroundColor: const Color(0xFF0284C7),
              side: const BorderSide(color: Color(0xFF0284C7)),
              padding: const EdgeInsets.symmetric(vertical: 13),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            icon: const Icon(Icons.add_rounded, size: 20),
            label: const Text(
              'Tambah Alamat Baru',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
            ),
          ),
        ),
      ),
    );
  }
}
