import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/produk_model.dart';
import '../screens/keranjang_screen.dart';
import '../services/layanan_api.dart';
import '../utils/app_state.dart';

/// Controller untuk Detail Produk.
class ProdukDetailController extends ChangeNotifier {
  final ValueNotifier<KeadaanMuat> keadaan =
      ValueNotifier<KeadaanMuat>(KeadaanMuat.memuat);
  final ValueNotifier<InfoGalat?> galat = ValueNotifier<InfoGalat?>(null);
  final ValueNotifier<ProdukModel?> produk = ValueNotifier<ProdukModel?>(null);
  final ValueNotifier<int> jumlah = ValueNotifier<int>(1);
  final ValueNotifier<bool> sedangMenambah = ValueNotifier<bool>(false);

  void inisialisasi(int id, {ProdukModel? awal}) {
    if (awal != null) {
      produk.value = awal;
      keadaan.value = KeadaanMuat.berhasil;
    }
    muatDetail(id);
  }

  Future<void> muatDetail(int id) async {
    final prefs = await SharedPreferences.getInstance();
    final cacheKey = 'produk_detail_$id';
    final cachedStr = prefs.getString(cacheKey);
    if (produk.value == null && cachedStr != null && cachedStr.isNotEmpty) {
      try {
        produk.value = ProdukModel.fromJson(
          jsonDecode(cachedStr) as Map<String, dynamic>,
        );
        keadaan.value = KeadaanMuat.berhasil;
      } catch (_) {}
    }

    if (produk.value == null) {
      keadaan.value = KeadaanMuat.memuat;
      galat.value = null;
    }

    try {
      final p = await LayananApi.getProdukDetail(id);
      produk.value = p;
      keadaan.value = KeadaanMuat.berhasil;
      await prefs.setString(cacheKey, jsonEncode(p.toJson()));
    } catch (e) {
      if (produk.value == null) {
        galat.value = e is InfoGalat
            ? e
            : InfoGalat(jenis: JenisGalat.lainnya, pesan: e.toString());
        keadaan.value = KeadaanMuat.galat;
      }
    }
  }

  void tambahJumlah() {
    final p = produk.value;
    if (p == null) return;
    if (jumlah.value < p.stok && jumlah.value < p.batasPerPembelian) {
      jumlah.value++;
    }
  }

  void kurangJumlah() {
    if (jumlah.value > 1) {
      jumlah.value--;
    }
  }

  Future<void> tambahKeKeranjang(BuildContext context) async {
    final p = produk.value;
    if (p == null) return;

    sedangMenambah.value = true;

    try {
      await LayananApi.tambahKeranjang(p.id, jumlah.value);
      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${jumlah.value} ${p.satuan} berhasil ditambahkan ke keranjang',
          ),
          backgroundColor: const Color(0xFF0284C7),
          behavior: SnackBarBehavior.floating,
        ),
      );

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => const KeranjangScreen()),
      );
    } catch (e) {
      if (!context.mounted) return;
      final pesan = e is InfoGalat ? e.pesan : e.toString();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(pesan),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      sedangMenambah.value = false;
    }
  }
}
