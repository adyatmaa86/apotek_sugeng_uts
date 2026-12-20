import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/pesanan_model.dart';
import '../services/layanan_api.dart';
import '../utils/app_state.dart';
import 'auth_controller.dart';

/// Controller untuk riwayat pesanan obat & resep.
class RiwayatPesananController extends ChangeNotifier {
  RiwayatPesananController._() {
    muatRiwayat();
    AuthController.to.token.addListener(() => muatRiwayat());
  }
  static final RiwayatPesananController to = RiwayatPesananController._();

  final ValueNotifier<KeadaanMuat> keadaan =
      ValueNotifier<KeadaanMuat>(KeadaanMuat.memuat);
  final ValueNotifier<InfoGalat?> galat = ValueNotifier<InfoGalat?>(null);
  final ValueNotifier<List<PesananModel>> semuaPesanan =
      ValueNotifier<List<PesananModel>>([]);

  final ValueNotifier<int> tabFilter = ValueNotifier<int>(0);
  final TextEditingController pencarianController = TextEditingController();
  final ValueNotifier<DateTimeRange?> rentangTanggal =
      ValueNotifier<DateTimeRange?>(null);

  Future<void> muatRiwayat({bool senyap = false}) async {
    final prefs = await SharedPreferences.getInstance();
    const cacheKey = 'riwayat_pesanan_cache';
    if (semuaPesanan.value.isEmpty) {
      final cachedStr = prefs.getString(cacheKey);
      if (cachedStr != null && cachedStr.isNotEmpty) {
        try {
          final decoded = jsonDecode(cachedStr) as List;
          final cachedList = decoded
              .whereType<Map>()
              .map((e) => PesananModel.fromJson(Map<String, dynamic>.from(e)))
              .toList();
          if (cachedList.isNotEmpty) {
            semuaPesanan.value = cachedList;
            keadaan.value = KeadaanMuat.berhasil;
          }
        } catch (_) {}
      }
    }

    if (!senyap && semuaPesanan.value.isEmpty) {
      keadaan.value = KeadaanMuat.memuat;
      galat.value = null;
    }

    try {
      final list = await LayananApi.getPesananList();
      semuaPesanan.value = list;
      keadaan.value = list.isEmpty ? KeadaanMuat.kosong : KeadaanMuat.berhasil;
      await prefs.setString(
        cacheKey,
        jsonEncode(list.map((e) => e.toJson()).toList()),
      );
    } catch (e) {
      if (semuaPesanan.value.isNotEmpty) {
        keadaan.value = KeadaanMuat.berhasil;
        return;
      }
      galat.value = e is InfoGalat
          ? e
          : InfoGalat(jenis: JenisGalat.lainnya, pesan: e.toString());
      keadaan.value = KeadaanMuat.galat;
    }
  }

  static bool apakahPesananBerlangsung(String status) {
    final s = status.toLowerCase();
    return s == 'menunggu_pembayaran' ||
        s == 'menunggu_konfirmasi' ||
        s == 'diproses' ||
        s == 'dikirim' ||
        s == 'dibayar';
  }

  static bool apakahPesananSelesai(String status) {
    final s = status.toLowerCase();
    return s == 'selesai' || s == 'dibatalkan';
  }

  List<PesananModel> get daftarPesananTersaring {
    final keyword = pencarianController.text.trim().toLowerCase();
    final filter = tabFilter.value;
    final rentang = rentangTanggal.value;

    return semuaPesanan.value.where((p) {
      final s = p.status.toLowerCase();
      if (filter == 1 &&
          s != 'menunggu_pembayaran' &&
          s != 'menunggu_konfirmasi') {
        return false;
      }
      if (filter == 2 && s != 'dibayar' && s != 'diproses') return false;
      if (filter == 3 && s != 'dikirim') return false;
      if (filter == 4 && s != 'selesai') return false;
      if (filter == 5 && s != 'dibatalkan') return false;

      if (rentang != null) {
        final parsedDate = DateTime.tryParse(p.createdAt);
        if (parsedDate != null) {
          final start = DateTime(rentang.start.year, rentang.start.month, rentang.start.day);
          final end = DateTime(rentang.end.year, rentang.end.month, rentang.end.day, 23, 59, 59);
          if (parsedDate.isBefore(start) || parsedDate.isAfter(end)) return false;
        }
      }

      if (keyword.isNotEmpty) {
        final cocokNomor = p.nomorPesanan.toLowerCase().contains(keyword);
        final cocokPenerima = p.namaPenerima.toLowerCase().contains(keyword);
        final cocokProduk = p.details.any((d) => d.namaProduk.toLowerCase().contains(keyword));
        final cocokMetode = p.metodePembayaran.toLowerCase().contains(keyword);
        return cocokNomor || cocokPenerima || cocokProduk || cocokMetode;
      }

      return true;
    }).toList();
  }

  int get hitungBerlangsung =>
      semuaPesanan.value.where((p) => apakahPesananBerlangsung(p.status)).length;

  int get hitungSelesai =>
      semuaPesanan.value.where((p) => apakahPesananSelesai(p.status)).length;
}
