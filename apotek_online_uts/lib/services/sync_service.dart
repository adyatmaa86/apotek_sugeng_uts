import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:uuid/uuid.dart';

import 'dio_client.dart';
import 'offline_cache_service.dart';

/// Layanan sinkronisasi antrean offline (pesanan/aksi tertunda) saat sinyal kembali ada.
class SyncService {
  SyncService._();

  static bool _sedangSinkron = false;

  /// Simpan permintaan checkout ke antrean lokal saat perangkat sedang offline.
  static Future<void> antrekanCheckout(Map<String, dynamic> payload) async {
    final data = Map<String, dynamic>.from(payload);
    data['idempotency_key'] ??= const Uuid().v4();
    await OfflineCacheService.tambahAntreanSinkronisasi(
      endpoint: '/checkout',
      method: 'POST',
      payload: data,
    );
  }

  /// Kirim seluruh antrean tertunda ke server secara berurutan.
  static Future<int> sinkronkanAntrean() async {
    if (_sedangSinkron) return 0;
    _sedangSinkron = true;
    int terkirim = 0;

    try {
      final antrean = await OfflineCacheService.ambilAntreanSinkronisasi();
      for (final item in antrean) {
        final id = item['id'] as int;
        final endpoint = item['endpoint'] as String;
        final method = (item['method'] as String).toUpperCase();
        final payload =
            jsonDecode(item['payload'] as String) as Map<String, dynamic>;
        final idempotencyKey =
            (payload['idempotency_key'] as String?) ?? const Uuid().v4();

        try {
          await DioClient.instance.request(
            endpoint,
            data: payload,
            options: Options(
              method: method,
              headers: {'Idempotency-Key': idempotencyKey},
            ),
          );
          await OfflineCacheService.hapusAntrean(id);
          terkirim++;
        } catch (_) {
          // Hentikan sementara jika koneksi masih bermasalah agar urutan tetap terjaga.
          break;
        }
      }
    } finally {
      _sedangSinkron = false;
    }

    return terkirim;
  }
}
