import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/produk_model.dart';
import '../services/layanan_api.dart';
import '../utils/app_state.dart';

/// Controller untuk halaman Beranda.
class BerandaController extends ChangeNotifier {
  BerandaController._() {
    muatData();
    muatConfig();
  }
  static final BerandaController to = BerandaController._();

  final ValueNotifier<KeadaanMuat> keadaan =
      ValueNotifier<KeadaanMuat>(KeadaanMuat.memuat);
  final ValueNotifier<InfoGalat?> galat = ValueNotifier<InfoGalat?>(null);
  final ValueNotifier<List<ProdukModel>> daftarProduk =
      ValueNotifier<List<ProdukModel>>([]);

  final ValueNotifier<String> kategoriDipilih = ValueNotifier<String>('Semua');
  final List<String> kategoriList = const ['Semua', 'Obat', 'Alat Kesehatan'];
  final TextEditingController searchController = TextEditingController();

  final ValueNotifier<int> halamanSekarang = ValueNotifier<int>(1);
  final ValueNotifier<bool> hasMore = ValueNotifier<bool>(true);
  final ValueNotifier<bool> sedangMuatLebih = ValueNotifier<bool>(false);
  final ValueNotifier<bool> modeUtsAktif = ValueNotifier<bool>(false);

  Future<void> muatConfig() async {
    try {
      final config = await LayananApi.getAppConfig();
      modeUtsAktif.value = config['mode_uts'] == true;
    } catch (e) {
      debugPrint('Gagal memuat app config di BerandaController: $e');
    }
  }

  Future<void> muatData() async {
    keadaan.value = KeadaanMuat.memuat;
    galat.value = null;
    halamanSekarang.value = 1;
    hasMore.value = true;
    sedangMuatLebih.value = false;

    try {
      final produk = await LayananApi.getProduk(
        kategori: kategoriDipilih.value,
        cari: searchController.text.trim(),
        page: 1,
        perPage: 10,
      );
      SharedPreferences.getInstance().then((prefs) {
        for (final item in produk) {
          prefs.setString('produk_detail_${item.id}', jsonEncode(item.toJson()));
        }
      });

      daftarProduk.value = produk;
      hasMore.value = produk.length >= 10;
      keadaan.value = produk.isEmpty ? KeadaanMuat.kosong : KeadaanMuat.berhasil;
    } catch (e) {
      galat.value = e is InfoGalat
          ? e
          : InfoGalat(jenis: JenisGalat.tidakAdaSambungan, pesan: e.toString());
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
        perPage: 10,
      );

      sedangMuatLebih.value = false;
      if (itemsBaru.isEmpty) {
        hasMore.value = false;
      } else {
        halamanSekarang.value = nextPage;
        daftarProduk.value = [...daftarProduk.value, ...itemsBaru];
        if (itemsBaru.length < 10) {
          hasMore.value = false;
        }
      }
    } catch (e) {
      debugPrint('Gagal muat lebih produk di BerandaController: $e');
      sedangMuatLebih.value = false;
    }
  }

  void gantiKategori(String kategori) {
    if (kategoriDipilih.value == kategori) return;
    kategoriDipilih.value = kategori;
    muatData();
  }
}
