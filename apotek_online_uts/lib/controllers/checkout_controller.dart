import 'dart:io';

import 'package:flutter/material.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../providers/spay_provider.dart';
import '../screens/pembayaran_native_screen.dart';
import '../screens/pesanan_detail_screen.dart';
import '../services/layanan_api.dart';
import '../utils/app_state.dart';

/// Controller untuk Checkout Reguler dengan RajaOngkir & Google Maps.
class CheckoutController extends ChangeNotifier {
  CheckoutController._() {
    muatProvinsi();
  }
  static final CheckoutController to = CheckoutController._();

  final ValueNotifier<List<Map<String, dynamic>>> daftarProvinsi =
      ValueNotifier<List<Map<String, dynamic>>>([]);
  final ValueNotifier<List<Map<String, dynamic>>> daftarKota =
      ValueNotifier<List<Map<String, dynamic>>>([]);
  final ValueNotifier<List<Map<String, dynamic>>> daftarKecamatan =
      ValueNotifier<List<Map<String, dynamic>>>([]);
  final ValueNotifier<List<Map<String, dynamic>>> daftarDesa =
      ValueNotifier<List<Map<String, dynamic>>>([]);

  final ValueNotifier<Map<String, dynamic>?> provinsiDipilih =
      ValueNotifier<Map<String, dynamic>?>(null);
  final ValueNotifier<Map<String, dynamic>?> kotaDipilih =
      ValueNotifier<Map<String, dynamic>?>(null);
  final ValueNotifier<Map<String, dynamic>?> kecamatanDipilih =
      ValueNotifier<Map<String, dynamic>?>(null);
  final ValueNotifier<Map<String, dynamic>?> desaDipilih =
      ValueNotifier<Map<String, dynamic>?>(null);

  final ValueNotifier<bool> isMemuatProvinsi = ValueNotifier<bool>(false);
  final ValueNotifier<bool> isMemuatKota = ValueNotifier<bool>(false);
  final ValueNotifier<bool> isMemuatKecamatan = ValueNotifier<bool>(false);
  final ValueNotifier<bool> isMemuatDesa = ValueNotifier<bool>(false);

  final ValueNotifier<String?> galatKota = ValueNotifier<String?>(null);
  final ValueNotifier<String?> galatKecamatan = ValueNotifier<String?>(null);
  final ValueNotifier<String?> galatDesa = ValueNotifier<String?>(null);

  final ValueNotifier<List<Map<String, dynamic>>> layananRajaOngkir =
      ValueNotifier<List<Map<String, dynamic>>>([]);
  final ValueNotifier<Map<String, dynamic>?> layananDipilih =
      ValueNotifier<Map<String, dynamic>?>(null);
  final ValueNotifier<int> ongkirRajaOngkir = ValueNotifier<int>(0);
  final ValueNotifier<bool> isMemuatTarif = ValueNotifier<bool>(false);

  final ValueNotifier<LatLng> posisiPeta =
      ValueNotifier<LatLng>(const LatLng(-7.956889247547052, 112.62271382594217));
  final ValueNotifier<Set<Marker>> markers = ValueNotifier<Set<Marker>>({});
  final ValueNotifier<bool> isMemuatLokasi = ValueNotifier<bool>(false);

  final ValueNotifier<File?> fotoResep = ValueNotifier<File?>(null);
  final ValueNotifier<String> metodePembayaran = ValueNotifier<String>('cod');

  final ValueNotifier<bool> isSedangCheckout = ValueNotifier<bool>(false);
  final ValueNotifier<InfoGalat?> galatCheckout =
      ValueNotifier<InfoGalat?>(null);

  final Geocoding _geocoding = Geocoding();
  GoogleMapController? mapController;

  void setGalatCheckout(String pesan) {
    galatCheckout.value = InfoGalat(jenis: JenisGalat.lainnya, pesan: pesan);
  }

  Future<void> muatProvinsi() async {
    isMemuatProvinsi.value = true;
    try {
      final data = await LayananApi.getRajaongkirProvinces();
      daftarProvinsi.value = data;
    } catch (e) {
      debugPrint('Gagal memuat provinsi RajaOngkir: $e');
    } finally {
      isMemuatProvinsi.value = false;
    }
  }

  Future<void> muatKota(String provId) async {
    isMemuatKota.value = true;
    galatKota.value = null;
    daftarKota.value = [];
    kotaDipilih.value = null;
    daftarKecamatan.value = [];
    kecamatanDipilih.value = null;
    daftarDesa.value = [];
    desaDipilih.value = null;
    layananRajaOngkir.value = [];
    layananDipilih.value = null;
    ongkirRajaOngkir.value = 0;

    try {
      final data = await LayananApi.getRajaongkirCitiesByProvince(provId);
      daftarKota.value = data;
    } catch (e) {
      galatKota.value = 'Gagal memuat kota. Ketuk untuk coba lagi.';
    } finally {
      isMemuatKota.value = false;
    }
  }

  Future<void> muatKecamatan(String kotaId) async {
    isMemuatKecamatan.value = true;
    galatKecamatan.value = null;
    daftarKecamatan.value = [];
    kecamatanDipilih.value = null;
    daftarDesa.value = [];
    desaDipilih.value = null;

    hitungOngkir(kotaId);

    try {
      final data = await LayananApi.getRajaongkirDistrictsByCity(kotaId);
      daftarKecamatan.value = data;
    } catch (e) {
      galatKecamatan.value = 'Gagal memuat kecamatan.';
    } finally {
      isMemuatKecamatan.value = false;
    }
  }

  Future<void> muatDesa(String kecId) async {
    isMemuatDesa.value = true;
    galatDesa.value = null;
    daftarDesa.value = [];
    desaDipilih.value = null;

    try {
      final data = await LayananApi.getRajaongkirVillagesByDistrict(kecId);
      daftarDesa.value = data;
    } catch (e) {
      galatDesa.value = 'Gagal memuat kelurahan.';
    } finally {
      isMemuatDesa.value = false;
    }
  }

  Future<void> hitungOngkir(String kotaId, {LatLng? fallbackKoordinat}) async {
    isMemuatTarif.value = true;
    try {
      final hasil = await LayananApi.checkRajaongkirCost(
        destinationCityId: kotaId,
      );

      List<Map<String, dynamic>> layanan = [];
      for (final kurir in hasil) {
        final costs = kurir['costs'];
        if (costs is List && costs.isNotEmpty) {
          layanan = costs.map((e) => Map<String, dynamic>.from(e)).toList();
          break;
        }
      }

      if (layanan.isNotEmpty) {
        layananRajaOngkir.value = layanan;
        pilihLayanan(layanan.first);
      } else if (fallbackKoordinat != null) {
        hitungOngkirDariKoordinat(fallbackKoordinat);
      } else {
        layananRajaOngkir.value = [];
        layananDipilih.value = null;
        ongkirRajaOngkir.value = 0;
      }
    } catch (e) {
      debugPrint('Gagal menghitung tarif RajaOngkir: $e');
      if (fallbackKoordinat != null) {
        hitungOngkirDariKoordinat(fallbackKoordinat);
      } else {
        layananRajaOngkir.value = [];
        layananDipilih.value = null;
        ongkirRajaOngkir.value = 0;
      }
    } finally {
      isMemuatTarif.value = false;
    }
  }

  void hitungOngkirDariKoordinat(LatLng tujuan) {
    final jarakMeter = Geolocator.distanceBetween(
      -7.956889247547052,
      112.62271382594217,
      tujuan.latitude,
      tujuan.longitude,
    );
    final jarakKm = jarakMeter / 1000.0;
    final int tarifReg =
        (((1000 + (jarakKm * 1500)) / 1000).round() * 1000).clamp(8000, 150000);
    final int tarifYes =
        (((tarifReg * 1.5) / 1000).round() * 1000).clamp(12000, 225000);
    final String etdReg = jarakKm <= 10
        ? '1'
        : (jarakKm <= 30 ? '2' : '3-4');

    final layanan = <Map<String, dynamic>>[
      {
        'service': 'REG',
        'description': 'Layanan Reguler (${jarakKm.toStringAsFixed(1)} km)',
        'cost': [
          {'value': tarifReg, 'etd': etdReg}
        ],
      },
      {
        'service': 'YES',
        'description': 'Yakin Esok Sampai (${jarakKm.toStringAsFixed(1)} km)',
        'cost': [
          {'value': tarifYes, 'etd': '1'}
        ],
      },
    ];

    layananRajaOngkir.value = layanan;
    pilihLayanan(layanan.first);
  }

  void pilihLayanan(Map<String, dynamic> layanan) {
    layananDipilih.value = layanan;
    final costList = layanan['cost'] as List<dynamic>?;
    if (costList != null && costList.isNotEmpty) {
      ongkirRajaOngkir.value = (costList[0]['value'] as num).toInt();
    } else {
      ongkirRajaOngkir.value = 0;
    }
  }

  Future<void> dapatkanLokasiSaya({
    required BuildContext context,
    required TextEditingController kodePosController,
    required TextEditingController alamatDetailController,
  }) async {
    isMemuatLokasi.value = true;

    try {
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          if (!context.mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Izin lokasi ditolak. Aktifkan di pengaturan.'),
              backgroundColor: Colors.orange,
            ),
          );
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Izin lokasi diblokir permanen. Buka Settings untuk mengaktifkan.',
            ),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }

      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 10),
        ),
      );

      final latLng = LatLng(pos.latitude, pos.longitude);

      await reverseGeocode(
        latLng: latLng,
        kodePosController: kodePosController,
        alamatDetailController: alamatDetailController,
      );

      mapController?.animateCamera(CameraUpdate.newLatLngZoom(latLng, 15));

      posisiPeta.value = latLng;
      hitungOngkirDariKoordinat(latLng);
      markers.value = {
        Marker(
          markerId: const MarkerId('lokasi_saya'),
          position: latLng,
          infoWindow: const InfoWindow(title: 'Lokasi Saya'),
          icon: BitmapDescriptor.defaultMarkerWithHue(
            BitmapDescriptor.hueRed,
          ),
        ),
      };
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Gagal mendapatkan lokasi: ${e.toString().split(':').first}',
          ),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      isMemuatLokasi.value = false;
    }
  }

  Future<void> reverseGeocode({
    required LatLng latLng,
    required TextEditingController kodePosController,
    required TextEditingController alamatDetailController,
  }) async {
    try {
      final placemarks = await _geocoding.placemarkFromCoordinates(
        latLng.latitude,
        latLng.longitude,
      );
      if (placemarks.isEmpty) return;

      final pm = placemarks.first;

      if (pm.postalCode != null && pm.postalCode!.isNotEmpty) {
        kodePosController.text = pm.postalCode!;
      }

      final jalan = [
        pm.street,
        pm.subLocality,
      ].where((e) => e != null && e.isNotEmpty).join(', ');
      if (jalan.isNotEmpty) {
        alamatDetailController.text = jalan;
      }

      if (pm.administrativeArea != null && daftarProvinsi.value.isNotEmpty) {
        final namaProv = pm.administrativeArea!.toLowerCase();
        final provMatch = daftarProvinsi.value.where((p) {
          return (p['name'] as String).toLowerCase().contains(namaProv) ||
              namaProv.contains(
                (p['name'] as String)
                    .toLowerCase()
                    .replaceAll('d.i. ', '')
                    .replaceAll('d.k.i. ', ''),
              );
        }).toList();

        if (provMatch.isNotEmpty) {
          provinsiDipilih.value = provMatch.first;
          await muatKota(provMatch.first['id'].toString());

          if (pm.subAdministrativeArea != null && daftarKota.value.isNotEmpty) {
            final namaKota = pm.subAdministrativeArea!.toLowerCase();
            final kotaMatch = daftarKota.value.where((k) {
              final kn = (k['name'] as String).toLowerCase();
              return kn.contains(namaKota) ||
                  namaKota.contains(
                    kn.replaceAll('kab. ', '').replaceAll('kota ', ''),
                  );
            }).toList();

            if (kotaMatch.isNotEmpty) {
              kotaDipilih.value = kotaMatch.first;
              await muatKecamatan(kotaMatch.first['id'].toString());

              final namaKec =
                  (pm.locality ?? pm.subLocality ?? '').toLowerCase();
              if (namaKec.isNotEmpty && daftarKecamatan.value.isNotEmpty) {
                final kecMatch = daftarKecamatan.value.where((k) {
                  final kn = (k['name'] as String).toLowerCase();
                  return kn.contains(namaKec) || namaKec.contains(kn);
                }).toList();

                if (kecMatch.isNotEmpty) {
                  kecamatanDipilih.value = kecMatch.first;
                  await muatDesa(kecMatch.first['id'].toString());

                  final namaDesa =
                      (pm.subLocality ?? pm.thoroughfare ?? '').toLowerCase();
                  if (namaDesa.isNotEmpty && daftarDesa.value.isNotEmpty) {
                    final desaMatch = daftarDesa.value.where((d) {
                      final dn = (d['name'] as String).toLowerCase();
                      return dn.contains(namaDesa) || namaDesa.contains(dn);
                    }).toList();

                    if (desaMatch.isNotEmpty) {
                      desaDipilih.value = desaMatch.first;
                    }
                  }
                }
              }
            }
          }
        }
      }
    } catch (e) {
      debugPrint('Gagal reverse geocoding lokasi peta: $e');
    }
  }

  void onPetaTap(
    LatLng pos, {
    required TextEditingController kodePosController,
    required TextEditingController alamatDetailController,
  }) {
    posisiPeta.value = pos;
    markers.value = {
      Marker(
        markerId: const MarkerId('lokasi_dipilih'),
        position: pos,
        infoWindow: const InfoWindow(title: 'Lokasi Pengiriman'),
        icon: BitmapDescriptor.defaultMarkerWithHue(
          BitmapDescriptor.hueRed,
        ),
      ),
    };
    reverseGeocode(
      latLng: pos,
      kodePosController: kodePosController,
      alamatDetailController: alamatDetailController,
    );
  }

  Future<void> pilihFotoResep(ImageSource source) async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: source,
      maxWidth: 1024,
      maxHeight: 1024,
      imageQuality: 70,
    );
    if (picked != null) {
      fotoResep.value = File(picked.path);
    }
  }

  void hapusFotoResep() {
    fotoResep.value = null;
  }

  Future<void> prosesCheckout({
    required BuildContext context,
    required GlobalKey<FormState> formKey,
    required String idempotencyKey,
    required String nama,
    required String alamatLengkap,
    required String nomorResep,
    List<Map<String, int>>? directItems,
  }) async {
    if (!formKey.currentState!.validate()) return;

    if (provinsiDipilih.value == null || kotaDipilih.value == null) {
      setGalatCheckout('Harap lengkapi alamat anda.');
      return;
    }

    if (layananDipilih.value == null) {
      setGalatCheckout('Pilih paket pengiriman JNE yang tersedia.');
      return;
    }

    isSedangCheckout.value = true;
    galatCheckout.value = null;

    try {
      final paket = layananDipilih.value?['service'] as String? ?? 'REG';

      final pesanan = await LayananApi.checkout(
        idempotencyKey: idempotencyKey,
        namaPenerima: nama.trim(),
        alamat: alamatLengkap,
        metodePembayaran: metodePembayaran.value,
        nomorResep: nomorResep.trim().isEmpty ? null : nomorResep.trim(),
        fotoResep: fotoResep.value,
        rajaongkirDestination: kotaDipilih.value?['id']?.toString(),
        rajaongkirService: paket,
        rajaongkirCourier: 'jne',
        ongkir: ongkirRajaOngkir.value,
        directItems: directItems,
      );

      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Pesanan #${pesanan.nomorPesanan} berhasil dibuat!'),
          backgroundColor: const Color(0xFF0284C7),
          behavior: SnackBarBehavior.floating,
        ),
      );

      final m = pesanan.metodePembayaran.toUpperCase();
      if (m == 'SPAY') {
        context.read<SpayProvider>().muatSaldo();
      }
      if (['QRIS', 'BRI', 'BCA', 'MANDIRI'].contains(m) &&
          (pesanan.xenditPaymentUrl ?? '').isNotEmpty) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => PembayaranNativeScreen(
              pesananId: pesanan.id,
              nomorPesanan: pesanan.nomorPesanan,
              metode: m,
              nominal: pesanan.total,
              paymentCode: pesanan.xenditPaymentUrl!,
            ),
          ),
        );
      } else {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => PesananDetailScreen(pesananId: pesanan.id),
          ),
        );
      }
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
