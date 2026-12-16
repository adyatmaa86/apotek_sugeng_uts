import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../controllers/auth_controller.dart';
import '../models/alamat_model.dart';
import 'dio_client.dart';

/// Layanan penyimpanan daftar alamat pengiriman per user (sinkron dengan API Laravel + cache lokal).
class AlamatService {
  static String _storageKey() {
    final user = AuthController.to.pengguna.value;
    if (user != null && user.id > 0) {
      return 'alamat_pengiriman_user_${user.id}';
    }
    if (user != null && user.email.isNotEmpty) {
      return 'alamat_pengiriman_email_${user.email}';
    }
    return 'alamat_pengiriman_guest';
  }

  static Future<List<AlamatModel>> muatDaftarAlamat() async {
    try {
      final res = await DioClient.instance.get('/alamat');
      final data = DioClient.prosesData(res);
      if (data is List) {
        final list = data
            .whereType<Map>()
            .map((e) => AlamatModel.fromJson(Map<String, dynamic>.from(e)))
            .toList();
        await _simpanCacheLokal(list);
        return list;
      }
    } catch (_) {
      // Fallback ke cache lokal jika offline / gagal konek
    }
    return _muatCacheLokal();
  }

  static Future<List<AlamatModel>> _muatCacheLokal() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_storageKey());
    if (raw == null || raw.isEmpty) return [];
    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded
          .whereType<Map>()
          .map((e) => AlamatModel.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    } catch (_) {
      return [];
    }
  }

  static Future<void> _simpanCacheLokal(List<AlamatModel> list) async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(list.map((e) => e.toJson()).toList());
    await prefs.setString(_storageKey(), encoded);
  }

  static Future<List<AlamatModel>> simpanAlamat(AlamatModel alamat) async {
    final payload = {
      'nama_penerima': alamat.namaPenerima,
      'no_hp': alamat.noHp,
      'alamat_detail': alamat.alamatDetail,
      'kode_pos': alamat.kodePos,
      'provinsi': alamat.provinsi,
      'kota': alamat.kota,
      'kecamatan': alamat.kecamatan,
      'desa': alamat.desa,
      'latitude': alamat.latitude,
      'longitude': alamat.longitude,
      'is_utama': alamat.isUtama,
    };

    final idInt = int.tryParse(alamat.id);
    if (idInt != null && idInt > 0) {
      await DioClient.instance.put('/alamat/$idInt', data: payload);
    } else {
      await DioClient.instance.post('/alamat', data: payload);
    }

    return muatDaftarAlamat();
  }

  static Future<List<AlamatModel>> hapusAlamat(String id) async {
    final idInt = int.tryParse(id);
    if (idInt != null && idInt > 0) {
      await DioClient.instance.delete('/alamat/$idInt');
    }
    return muatDaftarAlamat();
  }
}
