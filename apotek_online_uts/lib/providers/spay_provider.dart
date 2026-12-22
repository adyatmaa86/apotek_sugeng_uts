import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../controllers/auth_controller.dart';
import '../services/dio_client.dart';

/// Provider terpusat untuk saldo dan riwayat Sugeng Pay (S Pay).
class SpayProvider extends ChangeNotifier {
  SpayProvider() {
    AuthController.to.addListener(_saatAuthBerubah);
    muatSaldo();
  }

  static const String _kunciCacheSaldo = 'spay_saldo_cache';

  int _saldo = 0;
  bool _memuat = false;
  List<Map<String, dynamic>> _riwayat = [];

  int get saldo => _saldo;
  bool get memuat => _memuat;
  List<Map<String, dynamic>> get riwayat => List.unmodifiable(_riwayat);

  void _saatAuthBerubah() {
    muatSaldo();
  }

  Future<void> muatSaldo() async {
    final prefs = await SharedPreferences.getInstance();
    if (!AuthController.to.sedangLogin) {
      await prefs.remove(_kunciCacheSaldo);
      _saldo = 0;
      _riwayat = [];
      _memuat = false;
      notifyListeners();
      return;
    }

    final cached = prefs.getInt(_kunciCacheSaldo);
    if (cached != null && _saldo != cached) {
      _saldo = cached;
      notifyListeners();
    }

    _memuat = true;
    notifyListeners();

    try {
      final res = await DioClient.instance.get('/spay/saldo');
      final data = DioClient.prosesData(res);
      if (data is Map) {
        final baru = int.tryParse(data['saldo_spay']?.toString() ?? '0') ?? 0;
        _saldo = baru;
        _riwayat = (data['riwayat'] as List? ?? [])
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
        await prefs.setInt(_kunciCacheSaldo, baru);
      }
    } catch (_) {
      // Pertahankan cache terakhir jika jaringan bermasalah.
    } finally {
      _memuat = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    AuthController.to.removeListener(_saatAuthBerubah);
    super.dispose();
  }
}
