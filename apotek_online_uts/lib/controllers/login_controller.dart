import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../services/dio_client.dart';
import '../services/layanan_api.dart';
import '../utils/app_state.dart';
import '../utils/konfigurasi_auth.dart';
import 'auth_controller.dart';

/// Controller untuk mengelola keadaan Layar Masuk / Daftar.
class LoginController extends ChangeNotifier {
  final ValueNotifier<int> tabIndex = ValueNotifier<int>(0);
  final ValueNotifier<bool> sedangProses = ValueNotifier<bool>(false);
  final ValueNotifier<bool> sembunyikanPassword = ValueNotifier<bool>(true);
  final ValueNotifier<bool> sembunyikanKonfirmasi = ValueNotifier<bool>(true);
  final ValueNotifier<String?> pesanGalat = ValueNotifier<String?>(null);

  void togglePassword() =>
      sembunyikanPassword.value = !sembunyikanPassword.value;
  void toggleKonfirmasi() =>
      sembunyikanKonfirmasi.value = !sembunyikanKonfirmasi.value;

  void gantiTab(int index) {
    tabIndex.value = index;
    pesanGalat.value = null;
  }

  Future<void> prosesEmail({
    required BuildContext context,
    required GlobalKey<FormState> formKey,
    required String nama,
    required String email,
    required String password,
    String? noHp,
  }) async {
    if (!formKey.currentState!.validate()) return;
    sedangProses.value = true;
    pesanGalat.value = null;

    try {
      final daftar = tabIndex.value == 1;
      if (daftar) {
        await LayananApi.registerAkun(
          nama: nama.trim(),
          email: email.trim(),
          password: password,
          noHp: noHp,
        );
        if (!context.mounted) return;
        await _tampilkanSukses(
          context,
          'Pendaftaran Berhasil',
          'Akun berhasil didaftarkan! Silakan masuk menggunakan email dan kata sandi Anda.',
        );
        tabIndex.value = 0;
        return;
      }

      final sesi = await LayananApi.loginEmail(
        email: email.trim(),
        password: password,
      );

      final userMap = sesi['user'] as Map<String, dynamic>;
      await AuthController.to.simpanSesi(
        sesi['token'] as String,
        userMap,
      );

      if (!context.mounted) return;
      final noHpUser = (userMap['no_hp'] ?? '').toString().trim();
      if (noHpUser.isEmpty) {
        await _mintaNoHpDialog(context);
      }

      if (!context.mounted) return;
      await _tampilkanSukses(
        context,
        'Login Berhasil',
        'Selamat datang, ${AuthController.to.pengguna.value?.nama ?? 'Pengguna'}!',
      );
      if (!context.mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      pesanGalat.value = e is InfoGalat ? e.pesan : e.toString();
    } finally {
      sedangProses.value = false;
    }
  }

  Future<void> prosesGoogle(BuildContext context) async {
    if (!KonfigurasiAuth.googleTerpasang) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text(
          'Google Sign-In belum dikonfigurasi.\n'
          'Isi KonfigurasiAuth.googleWebClientId di '
          'lib/utils/konfigurasi_auth.dart dan GOOGLE_CLIENT_ID di .env server.',
        ),
        duration: Duration(seconds: 5),
        behavior: SnackBarBehavior.floating,
      ));
      return;
    }

    sedangProses.value = true;
    pesanGalat.value = null;

    try {
      final google = GoogleSignIn.instance;
      await google.initialize(
        serverClientId: KonfigurasiAuth.googleWebClientId,
        clientId: kIsWeb ? KonfigurasiAuth.googleWebClientId : null,
      );

      try {
        await google.signOut();
      } catch (_) {
        // Abaikan jika belum ada sesi Google aktif sebelumnya.
      }

      final akun = await google.authenticate();
      final otentikasi = akun.authentication;
      final idToken = otentikasi.idToken;

      if (idToken == null || idToken.isEmpty) {
        throw InfoGalat(
          jenis: JenisGalat.galatServer,
          pesan: 'Google tidak mengirim id_token. Periksa konfigurasi Client ID.',
        );
      }

      final sesi = await LayananApi.loginGoogle(idToken);
      final userMap = sesi['user'] as Map<String, dynamic>;
      await AuthController.to.simpanSesi(
        sesi['token'] as String,
        userMap,
      );

      if (!context.mounted) return;
      final noHpUser = (userMap['no_hp'] ?? '').toString().trim();
      if (noHpUser.isEmpty) {
        await _mintaNoHpDialog(context);
      }

      if (!context.mounted) return;
      await _tampilkanSukses(
        context,
        'Login Berhasil',
        'Selamat datang, ${AuthController.to.pengguna.value?.nama ?? 'Pengguna'}!',
      );
      if (!context.mounted) return;
      Navigator.pop(context, true);
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) {
        sedangProses.value = false;
        return;
      }
      pesanGalat.value = 'Google Sign-In gagal: ${e.description}';
    } catch (e) {
      pesanGalat.value = e is InfoGalat ? e.pesan : e.toString();
    } finally {
      sedangProses.value = false;
    }
  }

  Future<void> _mintaNoHpDialog(BuildContext context) async {
    final hpCtrl = TextEditingController();
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          'Lengkapi Nomor HP',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Masukkan nomor HP / WhatsApp aktif Anda untuk keperluan pengiriman pesanan.',
              style: TextStyle(fontSize: 13, color: Color(0xFF475569)),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: hpCtrl,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                labelText: 'Nomor HP / WhatsApp',
                hintText: '0812xxxxxxxx',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          ElevatedButton(
            onPressed: () async {
              final hp = hpCtrl.text.trim();
              if (hp.isEmpty) return;
              try {
                final res = await DioClient.instance.post(
                  '/auth/profil',
                  data: {'no_hp': hp},
                );
                final updated = DioClient.prosesData(res);
                if (updated is Map<String, dynamic>) {
                  await AuthController.to.perbaruiProfil(updated);
                }
              } catch (_) {}
              if (ctx.mounted) Navigator.pop(ctx);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF0284C7),
              foregroundColor: Colors.white,
            ),
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
  }

  Future<void> _tampilkanSukses(
    BuildContext context,
    String judul,
    String pesan,
  ) async {
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        icon: const Icon(Icons.check_circle, color: Color(0xFF16A34A), size: 48),
        title: Text(judul, style: const TextStyle(fontWeight: FontWeight.bold)),
        content: Text(pesan),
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
  }
}
