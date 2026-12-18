import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../models/keranjang_model.dart';
import '../models/kurir_model.dart';
import '../screens/pesanan_detail_screen.dart';
import '../services/layanan_api.dart';
import '../utils/app_state.dart';

/// Controller untuk Checkout Mode UTS (Apotek Sugeng).
class CheckoutUtsController extends ChangeNotifier {
  CheckoutUtsController() {
    muatKurir();
  }

  final ValueNotifier<File?> fotoResep = ValueNotifier<File?>(null);
  final ValueNotifier<List<KurirModel>> daftarKurir =
      ValueNotifier<List<KurirModel>>([]);
  final ValueNotifier<KurirModel?> kurirDipilih =
      ValueNotifier<KurirModel?>(null);
  final ValueNotifier<bool> isMemuatKurir = ValueNotifier<bool>(false);
  final ValueNotifier<String?> galatKurir = ValueNotifier<String?>(null);

  final ValueNotifier<String> metodePembayaran = ValueNotifier<String>('cod');
  final ValueNotifier<bool> isSedangCheckout = ValueNotifier<bool>(false);
  final ValueNotifier<InfoGalat?> galatCheckout =
      ValueNotifier<InfoGalat?>(null);

  Future<void> pilihFotoResep(ImageSource source) async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: source, imageQuality: 80);
    if (picked != null) {
      fotoResep.value = File(picked.path);
    }
  }

  void hapusFotoResep() {
    fotoResep.value = null;
  }

  int get ongkir => kurirDipilih.value?.tarif ?? 0;

  int hitungTotal(KeranjangDataModel keranjang) => keranjang.subtotal + ongkir;

  Future<void> muatKurir() async {
    isMemuatKurir.value = true;
    galatKurir.value = null;

    try {
      final kurir = await LayananApi.getKurir();
      daftarKurir.value = kurir;
      if (kurir.isNotEmpty && kurirDipilih.value == null) {
        kurirDipilih.value = kurir.first;
      }
    } catch (e) {
      galatKurir.value = e is InfoGalat ? e.pesan : e.toString();
    } finally {
      isMemuatKurir.value = false;
    }
  }

  Future<void> prosesCheckout({
    required BuildContext context,
    required GlobalKey<FormState> formKey,
    required String idempotencyKey,
    required String nama,
    required String telepon,
    required String alamat,
    required String nomorResep,
  }) async {
    if (!formKey.currentState!.validate()) return;

    if (kurirDipilih.value == null) {
      galatCheckout.value = InfoGalat(
        jenis: JenisGalat.lainnya,
        pesan: 'Pilih wilayah pengantaran kurir terlebih dahulu.',
      );
      return;
    }

    isSedangCheckout.value = true;
    galatCheckout.value = null;

    try {
      final alamatLengkap = '$alamat (Kontak/WA: $telepon)';

      final pesanan = await LayananApi.checkout(
        idempotencyKey: idempotencyKey,
        namaPenerima: nama.trim(),
        alamat: alamatLengkap,
        kurirId: kurirDipilih.value!.id,
        metodePembayaran: metodePembayaran.value,
        nomorResep: nomorResep.trim().isEmpty ? null : nomorResep.trim(),
        fotoResep: fotoResep.value,
      );

      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Pesanan #${pesanan.nomorPesanan} berhasil dibuat!'),
          backgroundColor: const Color(0xFF0284C7),
          behavior: SnackBarBehavior.floating,
        ),
      );

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => PesananDetailScreen(pesananId: pesanan.id),
        ),
      );
    } catch (e) {
      galatCheckout.value = e is InfoGalat
          ? e
          : InfoGalat(jenis: JenisGalat.lainnya, pesan: e.toString());

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(galatCheckout.value!.pesan),
            backgroundColor: Colors.red.shade700,
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 4),
          ),
        );
      }
    } finally {
      isSedangCheckout.value = false;
    }
  }
}
