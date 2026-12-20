import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../services/layanan_api.dart';
import '../utils/app_state.dart';
import 'auth_controller.dart';

/// Controller untuk mengelola keadaan Profil Pengguna.
class ProfilController extends ChangeNotifier {
  ProfilController._();
  static final ProfilController to = ProfilController._();

  final ValueNotifier<bool> sedangKeluar = ValueNotifier<bool>(false);
  final ValueNotifier<bool> sedangSimpanFoto = ValueNotifier<bool>(false);

  Future<void> keluar(BuildContext context) async {
    final yakin = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          'Keluar Akun?',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        content: const Text(
          'Keranjang akan dikosongkan setelah Anda keluar dari akun.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: FilledButton.styleFrom(
              backgroundColor: Colors.red,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );

    if (yakin != true || !context.mounted) return;
    sedangKeluar.value = true;

    try {
      await LayananApi.logoutAkun();
      await AuthController.to.keluar();
    } finally {
      sedangKeluar.value = false;
    }

    if (!context.mounted) return;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        icon: const Icon(Icons.check_circle, color: Color(0xFF16A34A), size: 48),
        title: const Text(
          'Berhasil Keluar',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        content: const Text('Anda telah keluar dari akun Apotek Sugeng.'),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext),
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFF0284C7),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: const Text('OK'),
          ),
        ],
      ),
    );

    if (!context.mounted) return;
    Navigator.pop(context, true);
  }

  Future<void> editFotoProfil(BuildContext context) async {
    final bool punyaFoto =
        (AuthController.to.pengguna.value?.fotoUrl ?? '').isNotEmpty;
    final aksi = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          'Ubah Foto Profil',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        content: const Text('Pilih sumber foto profil baru:'),
        actions: [
          if (punyaFoto)
            TextButton.icon(
              onPressed: () => Navigator.pop(dialogContext, 'hapus'),
              icon: const Icon(Icons.delete_outline, color: Color(0xFFDC2626)),
              label: const Text(
                'Hapus Foto',
                style: TextStyle(color: Color(0xFFDC2626)),
              ),
            ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Batal'),
          ),
          OutlinedButton.icon(
            onPressed: () => Navigator.pop(dialogContext, 'kamera'),
            icon: const Icon(Icons.photo_camera_outlined),
            label: const Text('Kamera'),
            style: OutlinedButton.styleFrom(
              foregroundColor: const Color(0xFF0284C7),
              side: const BorderSide(color: Color(0xFFBAE6FD)),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          ),
          FilledButton.icon(
            onPressed: () => Navigator.pop(dialogContext, 'galeri'),
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFF0284C7),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            icon: const Icon(Icons.photo_library_outlined),
            label: const Text('Galeri'),
          ),
        ],
      ),
    );

    if (aksi == null || !context.mounted) return;

    if (aksi == 'hapus') {
      try {
        final data = await LayananApi.hapusFotoProfil();
        await AuthController.to.perbaruiProfil(data);
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Foto profil berhasil dihapus.'),
              backgroundColor: Color(0xFF16A34A),
            ),
          );
        }
      } catch (e) {
        if (context.mounted) {
          final pesan = e is InfoGalat ? e.pesan : e.toString();
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(pesan), backgroundColor: Colors.red.shade700),
          );
        }
      }
      return;
    }

    final sumber =
        aksi == 'kamera' ? ImageSource.camera : ImageSource.gallery;

    try {
      final foto = await ImagePicker().pickImage(
        source: sumber,
        imageQuality: 70,
        maxWidth: 1024,
        maxHeight: 1024,
      );
      if (foto == null || !context.mounted) return;

      sedangSimpanFoto.value = true;
      final pengguna = await LayananApi.perbaruiProfilAkun(foto.path);
      await AuthController.to.perbaruiProfil(pengguna);
      sedangSimpanFoto.value = false;

      if (!context.mounted) return;
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          icon: const Icon(Icons.check_circle, color: Color(0xFF16A34A), size: 48),
          title: const Text(
            'Profil Tersimpan',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          content: const Text('Foto profil berhasil diperbarui.'),
          actions: [
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext),
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF0284C7),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: const Text('OK'),
            ),
          ],
        ),
      );
    } catch (e) {
      sedangSimpanFoto.value = false;
      if (!context.mounted) return;
      final pesan = e is InfoGalat ? e.pesan : e.toString();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(pesan),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }
}
