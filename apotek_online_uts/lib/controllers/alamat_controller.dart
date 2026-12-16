import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:uuid/uuid.dart';

import '../models/alamat_model.dart';
import '../services/alamat_service.dart';
import 'auth_controller.dart';
import 'checkout_controller.dart';

/// Controller GetX untuk mengelola daftar alamat dan form tambah/ubah alamat.
class AlamatController extends GetxController {
  final daftarAlamat = <AlamatModel>[].obs;
  final alamatDipilih = Rxn<AlamatModel>();
  final sedangMemuat = true.obs;
  final sedangMenyimpan = false.obs;
  final isUtama = false.obs;
  bool _sudahDimuat = false;

  Future<void> muatDaftarAlamat({bool force = false}) async {
    if (_sudahDimuat && !force) return;
    sedangMemuat.value = daftarAlamat.isEmpty;
    try {
      final list = await AlamatService.muatDaftarAlamat();
      daftarAlamat.assignAll(list);
      _sudahDimuat = true;
    } finally {
      sedangMemuat.value = false;
    }
  }

  void siapkanForm(AlamatModel? awal, CheckoutController checkoutCtrl) {
    isUtama.value = awal?.isUtama ?? false;
    if (awal == null) {
      checkoutCtrl.provinsiDipilih.value = null;
      checkoutCtrl.kotaDipilih.value = null;
      checkoutCtrl.kecamatanDipilih.value = null;
      checkoutCtrl.desaDipilih.value = null;
      checkoutCtrl.markers.clear();
      return;
    }

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final prov = _cariById(checkoutCtrl.daftarProvinsi, awal.provinsi);
      checkoutCtrl.provinsiDipilih.value = prov;
      if (prov != null && _cariById(checkoutCtrl.daftarKota, awal.kota) == null) {
        await checkoutCtrl.muatKota(prov['id'].toString());
      }
      final kota = _cariById(checkoutCtrl.daftarKota, awal.kota);
      checkoutCtrl.kotaDipilih.value = kota;
      if (kota != null &&
          _cariById(checkoutCtrl.daftarKecamatan, awal.kecamatan) == null) {
        await checkoutCtrl.muatKecamatan(kota['id'].toString());
      }
      final kec = _cariById(checkoutCtrl.daftarKecamatan, awal.kecamatan);
      checkoutCtrl.kecamatanDipilih.value = kec;
      if (kec != null && _cariById(checkoutCtrl.daftarDesa, awal.desa) == null) {
        await checkoutCtrl.muatDesa(kec['id'].toString());
      }
      checkoutCtrl.desaDipilih.value =
          _cariById(checkoutCtrl.daftarDesa, awal.desa);

      if (awal.latitude != null && awal.longitude != null) {
        final pos = LatLng(awal.latitude!, awal.longitude!);
        checkoutCtrl.posisiPeta.value = pos;
        checkoutCtrl.markers.assignAll({
          Marker(
            markerId: const MarkerId('lokasi_pengiriman'),
            position: pos,
          ),
        });
        checkoutCtrl.mapController?.animateCamera(
          CameraUpdate.newLatLngZoom(pos, 15),
        );
      }
    });
  }

  Map<String, dynamic>? _cariById(
    List<Map<String, dynamic>> list,
    Map<String, dynamic>? target,
  ) {
    final id = target?['id']?.toString();
    if (id == null) return null;
    for (final item in list) {
      if (item['id']?.toString() == id) return item;
    }
    return null;
  }

  Future<AlamatModel?> simpanAlamat({
    required BuildContext context,
    required GlobalKey<FormState> formKey,
    required CheckoutController checkoutCtrl,
    required AlamatModel? alamatAwal,
    required String namaPenerima,
    required String noHp,
    required String alamatDetail,
    required String kodePos,
  }) async {
    if (!formKey.currentState!.validate()) return null;
    if (checkoutCtrl.provinsiDipilih.value == null ||
        checkoutCtrl.kotaDipilih.value == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Pilih Provinsi dan Kota/Kabupaten terlebih dahulu.'),
          backgroundColor: Color(0xFFDC2626),
        ),
      );
      return null;
    }

    sedangMenyimpan.value = true;
    try {
      final model = AlamatModel(
        id: alamatAwal?.id ?? const Uuid().v4(),
        namaPenerima: namaPenerima.trim(),
        noHp: noHp.trim(),
        alamatDetail: alamatDetail.trim(),
        kodePos: kodePos.trim(),
        provinsi: checkoutCtrl.provinsiDipilih.value,
        kota: checkoutCtrl.kotaDipilih.value,
        kecamatan: checkoutCtrl.kecamatanDipilih.value,
        desa: checkoutCtrl.desaDipilih.value,
        latitude: checkoutCtrl.posisiPeta.value.latitude,
        longitude: checkoutCtrl.posisiPeta.value.longitude,
        isUtama: isUtama.value,
      );

      final updated = await AlamatService.simpanAlamat(model);
      daftarAlamat.assignAll(updated);
      if (updated.isEmpty) return model;
      final tersimpan = updated.firstWhere(
        (e) =>
            e.namaPenerima == model.namaPenerima &&
            e.noHp == model.noHp &&
            e.alamatDetail == model.alamatDetail,
        orElse: () => updated.first,
      );
      // Alamat baru langsung terpilih; alamat yang sedang dipilih ikut diperbarui saat diubah.
      if (alamatAwal == null || alamatAwal.id == alamatDipilih.value?.id) {
        alamatDipilih.value = tersimpan;
      }
      return tersimpan;
    } finally {
      sedangMenyimpan.value = false;
    }
  }

  Future<void> hapusAlamat(String id) async {
    final updated = await AlamatService.hapusAlamat(id);
    daftarAlamat.assignAll(updated);
  }

  String namaDefaultUser() {
    final user = AuthController.to.pengguna.value;
    return user?.nama.isNotEmpty == true ? user!.nama : '';
  }
}
