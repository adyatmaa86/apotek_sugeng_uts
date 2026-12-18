import 'dart:async';

import 'package:flutter/material.dart';

import '../models/produk_model.dart';
import '../repositories/produk_repository.dart';
import '../services/layanan_api.dart';
import '../utils/app_state.dart';

/// Controller untuk katalog produk.
class KatalogController extends ChangeNotifier {
  KatalogController._() {
    muatConfig();
    muatData();
  }
  static final KatalogController to = KatalogController._();

  final ProdukRepository _produkRepo = ProdukRepositoryImpl();

  final ValueNotifier<KeadaanMuat> keadaan =
      ValueNotifier<KeadaanMuat>(KeadaanMuat.memuat);
  final ValueNotifier<InfoGalat?> galat = ValueNotifier<InfoGalat?>(null);
  final ValueNotifier<List<ProdukModel>> daftarProduk =
      ValueNotifier<List<ProdukModel>>([]);

  final ValueNotifier<String> kategoriDipilih = ValueNotifier<String>('Semua');
  final List<String> kategoriList = const ['Semua', 'Obat', 'Alat Kesehatan'];
  final TextEditingController searchController = TextEditingController();
  Timer? _debounce;

  final ValueNotifier<int> halamanSekarang = ValueNotifier<int>(1);
  final ValueNotifier<bool> hasMore = ValueNotifier<bool>(true);
  final ValueNotifier<bool> sedangMuatLebih = ValueNotifier<bool>(false);
  final ValueNotifier<bool> modeUtsAktif = ValueNotifier<bool>(false);

  @override
  void dispose() {
    _debounce?.cancel();
    searchController.dispose();
    super.dispose();
  }

  void cariDenganDebounce() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () {
      muatData();
    });
  }

  Future<void> muatConfig() async {
    try {
      final config = await LayananApi.getAppConfig();
      modeUtsAktif.value = config['mode_uts'] == true;
    } catch (e) {
      debugPrint('Gagal memuat app config di KatalogController: $e');
    }
  }

  Future<void> muatData() async {
    await muatConfig();
    keadaan.value = KeadaanMuat.memuat;
    galat.value = null;
    halamanSekarang.value = 1;
    hasMore.value = true;
    sedangMuatLebih.value = false;

    try {
      final produk = await _produkRepo.ambilDaftarProduk(
        kategori: kategoriDipilih.value,
        cari: searchController.text.trim(),
        page: 1,
      );

      daftarProduk.value = produk;
      hasMore.value = produk.length >= 8;
      keadaan.value = produk.isEmpty ? KeadaanMuat.kosong : KeadaanMuat.berhasil;
    } catch (e) {
      galat.value = e is InfoGalat
          ? e
          : InfoGalat(jenis: JenisGalat.lainnya, pesan: e.toString());
      keadaan.value = KeadaanMuat.galat;
    }
  }

  Future<void> muatLebih() async {
    if (sedangMuatLebih.value || !hasMore.value || keadaan.value == KeadaanMuat.memuat) {
      return;
    }

    sedangMuatLebih.value = true;

    try {
      final nextPage = halamanSekarang.value + 1;
      final itemsBaru = await LayananApi.getProduk(
        kategori: kategoriDipilih.value,
        cari: searchController.text.trim(),
        page: nextPage,
        perPage: 8,
      );

      sedangMuatLebih.value = false;
      if (itemsBaru.isEmpty) {
        hasMore.value = false;
      } else {
        halamanSekarang.value = nextPage;
        daftarProduk.value = [...daftarProduk.value, ...itemsBaru];
        if (itemsBaru.length < 8) {
          hasMore.value = false;
        }
      }
    } catch (e) {
      debugPrint('Gagal muat lebih produk di KatalogController: $e');
      sedangMuatLebih.value = false;
    }
  }

  void gantiKategori(String kategori) {
    if (kategoriDipilih.value == kategori) return;
    kategoriDipilih.value = kategori;
    muatData();
  }
}
