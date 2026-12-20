import 'package:flutter/material.dart';

import '../controllers/alamat_controller.dart';
import '../controllers/auth_controller.dart';
import '../controllers/checkout_controller.dart';
import '../models/alamat_model.dart';
import '../widgets/checkout/checkout_alamat_section.dart';

/// Halaman untuk menambah atau mengubah alamat pengiriman menggunakan GetX (StatelessWidget + Obx).
class TambahAlamatScreen extends StatelessWidget {
  final AlamatModel? alamatAwal;

  const TambahAlamatScreen({super.key, this.alamatAwal});

  @override
  Widget build(BuildContext context) {
    final alamatCtrl = AlamatController.to;
    final checkoutCtrl = CheckoutController.to;

    final formKey = GlobalKey<FormState>();
    final namaController = TextEditingController(
      text: alamatAwal?.namaPenerima ?? alamatCtrl.namaDefaultUser(),
    );
    final teleponController = TextEditingController(
      text: alamatAwal?.noHp ?? (AuthController.to.pengguna.value?.noHp ?? ''),
    );
    final alamatDetailController = TextEditingController(
      text: alamatAwal?.alamatDetail ?? '',
    );
    final kodePosController = TextEditingController(
      text: alamatAwal?.kodePos ?? '',
    );

    final isEdit = alamatAwal != null;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: Text(
          isEdit ? 'Ubah Alamat' : 'Tambah Alamat Baru',
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
        ),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF0F172A),
        elevation: 0,
        actions: [
          if (isEdit)
            IconButton(
              icon: const Icon(
                Icons.delete_outline_rounded,
                color: Color(0xFFDC2626),
              ),
              tooltip: 'Hapus Alamat',
              onPressed: () async {
                await alamatCtrl.hapusAlamat(alamatAwal!.id);
                if (!context.mounted) return;
                Navigator.pop(context, 'deleted');
              },
            ),
        ],
      ),
      body: ListenableBuilder(
        listenable: Listenable.merge([
          alamatCtrl.sedangMenyimpan,
          alamatCtrl.isUtama,
          checkoutCtrl.isMemuatLokasi,
          checkoutCtrl.posisiPeta,
          checkoutCtrl.markers,
          checkoutCtrl.isMemuatProvinsi,
          checkoutCtrl.daftarProvinsi,
          checkoutCtrl.provinsiDipilih,
          checkoutCtrl.isMemuatKota,
          checkoutCtrl.daftarKota,
          checkoutCtrl.kotaDipilih,
          checkoutCtrl.galatKota,
          checkoutCtrl.isMemuatKecamatan,
          checkoutCtrl.daftarKecamatan,
          checkoutCtrl.kecamatanDipilih,
          checkoutCtrl.galatKecamatan,
          checkoutCtrl.isMemuatDesa,
          checkoutCtrl.daftarDesa,
          checkoutCtrl.desaDipilih,
          checkoutCtrl.galatDesa,
        ]),
        builder: (context, _) {
        return Form(
          key: formKey,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // Data Penerima
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Kontak Penerima',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: namaController,
                      decoration: InputDecoration(
                        label: const Text.rich(
                          TextSpan(
                            text: 'Nama Penerima ',
                            children: [
                              TextSpan(
                                text: '*',
                                style: TextStyle(color: Color(0xFFDC2626)),
                              ),
                            ],
                          ),
                        ),
                        filled: true,
                        fillColor: const Color(0xFFF8FAFC),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                        ),
                      ),
                      validator: (v) =>
                          v == null || v.trim().isEmpty ? 'Wajib diisi' : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: teleponController,
                      keyboardType: TextInputType.phone,
                      decoration: InputDecoration(
                        label: const Text.rich(
                          TextSpan(
                            text: 'Nomor HP / WhatsApp ',
                            children: [
                              TextSpan(
                                text: '*',
                                style: TextStyle(color: Color(0xFFDC2626)),
                              ),
                            ],
                          ),
                        ),
                        hintText: '0812xxxxxxxx',
                        filled: true,
                        fillColor: const Color(0xFFF8FAFC),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                        ),
                      ),
                      validator: (v) =>
                          v == null || v.trim().isEmpty ? 'Wajib diisi' : null,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // Peta & Wilayah & Detail Alamat
              CheckoutAlamatSection(
                isMemuatLokasi: checkoutCtrl.isMemuatLokasi.value,
                onDapatkanLokasi: () => checkoutCtrl.dapatkanLokasiSaya(
                  context: context,
                  kodePosController: kodePosController,
                  alamatDetailController: alamatDetailController,
                ),
                posisiPeta: checkoutCtrl.posisiPeta.value,
                markers: checkoutCtrl.markers.value,
                onMapCreated: (ctrl) => checkoutCtrl.mapController = ctrl,
                onPetaTap: (pos) => checkoutCtrl.onPetaTap(
                  pos,
                  kodePosController: kodePosController,
                  alamatDetailController: alamatDetailController,
                ),
                isMemuatProvinsi: checkoutCtrl.isMemuatProvinsi.value,
                daftarProvinsi: checkoutCtrl.daftarProvinsi.value,
                provinsiDipilih: checkoutCtrl.provinsiDipilih.value,
                onProvinsiChanged: (val) {
                  checkoutCtrl.provinsiDipilih.value = val;
                  if (val != null) checkoutCtrl.muatKota(val['id'].toString());
                },
                isMemuatKota: checkoutCtrl.isMemuatKota.value,
                daftarKota: checkoutCtrl.daftarKota.value,
                kotaDipilih: checkoutCtrl.kotaDipilih.value,
                galatKota: checkoutCtrl.galatKota.value,
                onRetryKota: checkoutCtrl.provinsiDipilih.value != null
                    ? () => checkoutCtrl.muatKota(
                          checkoutCtrl.provinsiDipilih.value!['id'].toString(),
                        )
                    : null,
                onKotaChanged: (val) {
                  checkoutCtrl.kotaDipilih.value = val;
                  if (val != null) {
                    checkoutCtrl.muatKecamatan(val['id'].toString());
                  }
                },
                isMemuatKecamatan: checkoutCtrl.isMemuatKecamatan.value,
                daftarKecamatan: checkoutCtrl.daftarKecamatan.value,
                kecamatanDipilih: checkoutCtrl.kecamatanDipilih.value,
                galatKecamatan: checkoutCtrl.galatKecamatan.value,
                onRetryKecamatan: checkoutCtrl.kotaDipilih.value != null
                    ? () => checkoutCtrl.muatKecamatan(
                          checkoutCtrl.kotaDipilih.value!['id'].toString(),
                        )
                    : null,
                onKecamatanChanged: (val) {
                  checkoutCtrl.kecamatanDipilih.value = val;
                  if (val != null) {
                    checkoutCtrl.muatDesa(val['id'].toString());
                  }
                },
                isMemuatDesa: checkoutCtrl.isMemuatDesa.value,
                daftarDesa: checkoutCtrl.daftarDesa.value,
                desaDipilih: checkoutCtrl.desaDipilih.value,
                galatDesa: checkoutCtrl.galatDesa.value,
                onRetryDesa: checkoutCtrl.kecamatanDipilih.value != null
                    ? () => checkoutCtrl.muatDesa(
                          checkoutCtrl.kecamatanDipilih.value!['id'].toString(),
                        )
                    : null,
                onDesaChanged: (val) {
                  checkoutCtrl.desaDipilih.value = val;
                },
                alamatDetailController: alamatDetailController,
                kodePosController: kodePosController,
              ),
              const SizedBox(height: 14),

              // Jadikan Alamat Utama
              Material(
                color: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: const BorderSide(color: Color(0xFFE2E8F0)),
                ),
                clipBehavior: Clip.antiAlias,
                child: SwitchListTile(
                  title: const Text(
                    'Jadikan Alamat Utama',
                    style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
                  ),
                  activeThumbColor: const Color(0xFF0284C7),
                  value: alamatCtrl.isUtama.value,
                  onChanged: (val) => alamatCtrl.isUtama.value = val,
                ),
              ),
              const SizedBox(height: 20),

              SizedBox(
                height: 48,
                child: ElevatedButton(
                  onPressed: alamatCtrl.sedangMenyimpan.value
                      ? null
                      : () async {
                          final model = await alamatCtrl.simpanAlamat(
                            context: context,
                            formKey: formKey,
                            checkoutCtrl: checkoutCtrl,
                            alamatAwal: alamatAwal,
                            namaPenerima: namaController.text,
                            noHp: teleponController.text,
                            alamatDetail: alamatDetailController.text,
                            kodePos: kodePosController.text,
                          );
                          if (model != null && context.mounted) {
                            Navigator.pop(context, model);
                          }
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF0284C7),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: alamatCtrl.sedangMenyimpan.value
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text(
                          'Simpan Alamat',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                          ),
                        ),
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        );
      }),
    );
  }
}
