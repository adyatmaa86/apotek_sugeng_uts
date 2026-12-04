import '../models/produk_model.dart';
import '../services/layanan_api.dart';
import '../services/offline_cache_service.dart';

/// Kontrak repository produk untuk memisahkan sumber data (API & Cache lokal).
abstract class ProdukRepository {
  Future<List<ProdukModel>> ambilDaftarProduk({
    String? kategori,
    String? cari,
    int page = 1,
  });
}

/// Implementasi [ProdukRepository] dengan strategi online-first + fallback cache SQLite.
class ProdukRepositoryImpl implements ProdukRepository {
  @override
  Future<List<ProdukModel>> ambilDaftarProduk({
    String? kategori,
    String? cari,
    int page = 1,
  }) async {
    try {
      final hasil = await LayananApi.getProduk(
        kategori: kategori,
        cari: cari,
        page: page,
      );
      if (page == 1 && (cari == null || cari.isEmpty)) {
        await OfflineCacheService.simpanProduk(hasil);
      }
      return hasil;
    } catch (e) {
      final cached = await OfflineCacheService.ambilProduk();
      if (cached.isNotEmpty) {
        return cached;
      }
      rethrow;
    }
  }
}
