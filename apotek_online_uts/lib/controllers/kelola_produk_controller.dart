import 'dart:async';

import 'package:flutter/material.dart';

import '../models/produk_model.dart';
import '../services/layanan_api.dart';
import '../utils/app_state.dart';

/// Controller untuk pengelolaan produk (Mode UTS).
class KelolaProdukController extends ChangeNotifier {
  KelolaProdukController() {
    muatProduk();
  }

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

  @override
  void dispose() {
    _debounce?.cancel();
    searchController.dispose();
    super.dispose();
  }

  void cariDenganDebounce() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () {
      muatProduk();
    });
  }

  Future<void> muatProduk() async {
    keadaan.value = KeadaanMuat.memuat;
    galat.value = null;
    halamanSekarang.value = 1;
    hasMore.value = true;
    sedangMuatLebih.value = false;

    try {
      final list = await LayananApi.getProduk(
        kategori: kategoriDipilih.value,
        cari: searchController.text.trim(),
        page: 1,
        perPage: 8,
      );

      daftarProduk.value = list;
      hasMore.value = list.length >= 8;
      keadaan.value = list.isEmpty ? KeadaanMuat.kosong : KeadaanMuat.berhasil;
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
      debugPrint('Gagal muat lebih produk di KelolaProdukController: $e');
      sedangMuatLebih.value = false;
    }
  }

  void gantiKategori(String kat) {
    if (kategoriDipilih.value == kat) return;
    kategoriDipilih.value = kat;
    muatProduk();
  }

  Future<bool> hapusProduk(int id) async {
    try {
      await LayananApi.hapusProduk(id);
      daftarProduk.value = daftarProduk.value.where((p) => p.id != id).toList();
      return true;
    } catch (e) {
      debugPrint('Gagal menghapus produk: $e');
      return false;
    }
  }
}
