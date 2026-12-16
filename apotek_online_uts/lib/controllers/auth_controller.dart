import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../utils/app_state.dart';

/// GetX controller pengganti [SesiAuth].
/// Didaftarkan sekali di main.dart dengan Get.put(AuthController()).
class AuthController extends GetxController {
  static AuthController get to => Get.find<AuthController>();

  static const String _kunciToken = 'auth_token';
  static const String _kunciPengguna = 'auth_pengguna';
  static const FlutterSecureStorage _secureStorage = FlutterSecureStorage();

  final RxString token = ''.obs;
  final Rx<ProfilPengguna?> pengguna = Rx<ProfilPengguna?>(null);

  bool get sedangLogin => token.value.isNotEmpty;

  /// True bila sesi aktif adalah akun admin (dipakai untuk gerbang
  /// Kelola Produk Mode UTS — server juga menolak non-admin).
  bool get adminAktif =>
      sedangLogin && (pengguna.value?.isAdmin ?? false);

  /// Item keranjang guest (sebelum login) yang perlu di-merge ke akun.
  List<Map<String, int>> keranjangGuestTertunda = [];

  /// Muat sesi tersimpan saat aplikasi pertama dijalankan.
  Future<void> muat() async {
    final prefs = await SharedPreferences.getInstance();
    String? tokenAman;
    try {
      tokenAman = await _secureStorage.read(key: _kunciToken);
    } catch (_) {
      // Fallback ke SharedPreferences jika plugin native belum ter-build (mis. hot restart).
    }
    token.value = tokenAman ?? prefs.getString(_kunciToken) ?? '';
    final jsonPengguna = prefs.getString(_kunciPengguna);
    if (jsonPengguna != null) {
      try {
        pengguna.value = ProfilPengguna.fromJson(
          jsonDecode(jsonPengguna) as Map<String, dynamic>,
        );
      } catch (_) {
        pengguna.value = null;
      }
    }
  }

  Future<void> simpanSesi(
    String tkn,
    Map<String, dynamic> dataPengguna,
  ) async {
    token.value = tkn;
    pengguna.value = ProfilPengguna.fromJson(dataPengguna);

    try {
      await _secureStorage.write(key: _kunciToken, value: tkn);
    } catch (_) {}
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kunciPengguna, jsonEncode(dataPengguna));
  }

  /// Perbarui data profil (mis. setelah edit foto) tanpa mengganti token.
  Future<void> perbaruiProfil(Map<String, dynamic> dataPengguna) async {
    pengguna.value = ProfilPengguna.fromJson(dataPengguna);

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kunciPengguna, jsonEncode(dataPengguna));
  }

  Future<void> keluar() async {
    token.value = '';
    pengguna.value = null;

    try {
      await _secureStorage.delete(key: _kunciToken);
    } catch (_) {}
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kunciToken);
    await prefs.remove(_kunciPengguna);
  }
}
