import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:uuid/uuid.dart';

import '../controllers/alamat_controller.dart';
import '../controllers/auth_controller.dart';
import '../controllers/checkout_controller.dart';
import '../controllers/keranjang_controller.dart';
import '../models/alamat_model.dart';
import '../models/keranjang_model.dart';
import '../services/alamat_service.dart';
import '../utils/app_state.dart';
import '../utils/url_berkas.dart';
<<<<<<< HEAD
=======
import '../widgets/checkout/checkout_alamat_section.dart';
>>>>>>> e058eca7274ed40fdb34af63ae44467596ecfbf1
import '../widgets/checkout/checkout_bottom_bar.dart';
import '../widgets/checkout/checkout_kurir_section.dart';
import '../widgets/checkout/checkout_pembayaran_section.dart';
import '../widgets/checkout/checkout_penerima_section.dart';
import '../widgets/checkout/checkout_ringkasan_section.dart';
<<<<<<< HEAD
import 'pilih_alamat_screen.dart';
=======
>>>>>>> e058eca7274ed40fdb34af63ae44467596ecfbf1
import 'profil_screen.dart';

class CheckoutScreen extends StatefulWidget {
  final KeranjangDataModel keranjangData;

  const CheckoutScreen({super.key, required this.keranjangData});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final _formKey = GlobalKey<FormState>();

  final TextEditingController _namaController = TextEditingController(
    text: AuthController.to.pengguna.value?.nama.isNotEmpty == true
        ? AuthController.to.pengguna.value!.nama
        : 'Ceo Adyatma86',
  );
  final TextEditingController _teleponController = TextEditingController(
    text: '0812-3456-7890',
  );
  final TextEditingController _alamatDetailController = TextEditingController();
  final TextEditingController _kodePostalController = TextEditingController();
  final TextEditingController _resepController = TextEditingController();

  late final CheckoutController _c;
  late final AlamatController _ac;
  late final Worker _workerAlamat;
  late final String _idempotencyKey;
  AlamatModel? _alamatDipilih;

  Map<String, dynamic>? get _provinsiDipilih => _c.provinsiDipilih.value;
  Map<String, dynamic>? get _kotaDipilih => _c.kotaDipilih.value;
  Map<String, dynamic>? get _kecamatanDipilih => _c.kecamatanDipilih.value;
  Map<String, dynamic>? get _desaDipilih => _c.desaDipilih.value;

  List<Map<String, dynamic>> get _layananRajaOngkir => _c.layananRajaOngkir;
  Map<String, dynamic>? get _layananDipilih => _c.layananDipilih.value;
  int get _ongkirRajaOngkir => _c.ongkirRajaOngkir.value;
  bool get _isMemuatTarif => _c.isMemuatTarif.value;

  String get _metodePembayaran => _c.metodePembayaran.value;
  bool get _isSedangCheckout => _c.isSedangCheckout.value;
  InfoGalat? get _galatCheckout => _c.galatCheckout.value;

  @override
  void initState() {
    super.initState();
    _c = Get.put(CheckoutController());
    _ac = Get.isRegistered<AlamatController>()
        ? Get.find<AlamatController>()
        : Get.put(AlamatController());
    _c.fotoResep.value = null;
    _c.layananRajaOngkir.clear();
    _c.layananDipilih.value = null;
    _c.ongkirRajaOngkir.value = 0;
    _ac.alamatDipilih.value = null;
    _workerAlamat = ever<AlamatModel?>(_ac.alamatDipilih, (a) {
      if (a != null && mounted) _terapkanAlamat(a);
    });
    _idempotencyKey = const Uuid().v4();
    _muatAlamatUtama();
  }

  Future<void> _muatAlamatUtama() async {
    final list = _ac.daftarAlamat.isNotEmpty
        ? _ac.daftarAlamat.toList()
        : await AlamatService.muatDaftarAlamat();
    if (!mounted || list.isEmpty) return;
    final utama = list.firstWhere(
      (e) => e.isUtama,
      orElse: () => list.first,
    );
    _ac.alamatDipilih.value = utama;
  }

  void _terapkanAlamat(AlamatModel alamat) {
    setState(() {
      _alamatDipilih = alamat;
    });
    _namaController.text = alamat.namaPenerima;
    _teleponController.text = alamat.noHp;
    _alamatDetailController.text = alamat.alamatDetail;
    _kodePostalController.text = alamat.kodePos;

    if (alamat.provinsi != null) {
      _c.provinsiDipilih.value = alamat.provinsi;
    }
    if (alamat.kota != null) {
      _c.kotaDipilih.value = alamat.kota;
    }
    if (alamat.kecamatan != null) {
      _c.kecamatanDipilih.value = alamat.kecamatan;
    }
    if (alamat.desa != null) {
      _c.desaDipilih.value = alamat.desa;
    }
    if (alamat.latitude != null && alamat.longitude != null) {
      final pos = LatLng(alamat.latitude!, alamat.longitude!);
      _c.posisiPeta.value = pos;
      _c.hitungOngkirDariKoordinat(pos);
    }
  }

  Future<void> _bukaPilihAlamat() async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => PilihAlamatScreen(alamatDipilihId: _alamatDipilih?.id),
      ),
    );
    if (!mounted) return;
    if (result is AlamatModel) {
      _ac.alamatDipilih.value = result;
    } else if (!_ac.daftarAlamat.any((e) => e.id == _alamatDipilih?.id)) {
      // Alamat terpilih sudah dihapus -> kembali ke alamat utama.
      _muatAlamatUtama();
    }
  }

  @override
  void dispose() {
    _workerAlamat.dispose();
    _namaController.dispose();
    _teleponController.dispose();
    _alamatDetailController.dispose();
    _kodePostalController.dispose();
    _resepController.dispose();
    super.dispose();
  }

  bool get _apakahAdaResep =>
      widget.keranjangData.items.any((item) => item.produk?.perluResep == true);

  int get _hitungPerkiraanTotal =>
      widget.keranjangData.subtotal + _ongkirRajaOngkir;

  String get _alamatLengkap {
    final bagian = [
      _alamatDetailController.text.trim(),
      _desaDipilih?['name'],
      _kecamatanDipilih?['name'],
      _kotaDipilih?['name'],
      _provinsiDipilih?['name'],
      _kodePostalController.text.trim().isNotEmpty
          ? 'Kode Pos: ${_kodePostalController.text.trim()}'
          : null,
      'Kontak/WA: ${_teleponController.text.trim()}',
    ].where((e) => e != null && e.toString().trim().isNotEmpty).join(', ');
    return bagian;
  }

<<<<<<< HEAD
  Future<void> _prosesCheckout() {
    // Pastikan data alamat terpilih tersinkron ke controller sebelum validasi checkout.
    final alamat = _alamatDipilih;
    if (alamat != null) {
      _namaController.text = alamat.namaPenerima;
      _teleponController.text = alamat.noHp;
      _alamatDetailController.text = alamat.alamatDetail;
      _kodePostalController.text = alamat.kodePos;
      _c.provinsiDipilih.value = alamat.provinsi;
      _c.kotaDipilih.value = alamat.kota;
      _c.kecamatanDipilih.value = alamat.kecamatan;
      _c.desaDipilih.value = alamat.desa;
    }
    final items = widget.keranjangData.items;
    final isBeliLangsung = items.isNotEmpty && items.first.id == 0;
    final isSebagianKeranjang =
        items.length < KeranjangController.to.items.length;
    return _c.prosesCheckout(
      context: context,
      formKey: _formKey,
      idempotencyKey: _idempotencyKey,
      nama: _namaController.text,
      alamatLengkap: _alamatLengkap,
      nomorResep: _resepController.text,
      directItems: (isBeliLangsung || isSebagianKeranjang)
          ? items
              .map((e) => {'produk_id': e.produkId, 'jumlah': e.jumlah})
              .toList()
          : null,
    );
  }
=======
  Future<void> _prosesCheckout() => _c.prosesCheckout(
        context: context,
        formKey: _formKey,
        idempotencyKey: _idempotencyKey,
        nama: _namaController.text,
        alamatLengkap: _alamatLengkap,
        nomorResep: _resepController.text,
      );
>>>>>>> e058eca7274ed40fdb34af63ae44467596ecfbf1

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final fotoUrl = UrlBerkas.dari(AuthController.to.pengguna.value?.fotoUrl);
      final namaPengguna =
          AuthController.to.pengguna.value?.nama ?? 'Tamu (Guest)';

      return Scaffold(
        backgroundColor: const Color(0xFFF8FAFC),
        appBar: AppBar(
          backgroundColor: Colors.white,
          foregroundColor: const Color(0xFF0F172A),
          elevation: 0,
          scrolledUnderElevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () => Navigator.pop(context),
          ),
          title: const Text(
            'Checkout',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 16,
              color: Color(0xFF0F172A),
            ),
          ),
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: 14),
              child: GestureDetector(
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const ProfilScreen(),
                    ),
                  );
                },
                child: CircleAvatar(
                  radius: 18,
                  backgroundColor: const Color(0xFF0284C7),
                  backgroundImage: fotoUrl != null && fotoUrl.isNotEmpty
                      ? NetworkImage(fotoUrl)
                      : null,
                  child: fotoUrl == null || fotoUrl.isEmpty
                      ? Text(
                          namaPengguna.isNotEmpty
                              ? namaPengguna.substring(0, 1).toUpperCase()
                              : 'T',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        )
                      : null,
                ),
              ),
            ),
          ],
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 30),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (_galatCheckout != null) ...[
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEE2E2),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFFECACA)),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.error_outline,
                          color: Color(0xFFDC2626),
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _galatCheckout!.pesan,
                            style: const TextStyle(
                              color: Color(0xFFDC2626),
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                ],

                // 1. INFORMASI PENERIMA
                CheckoutPenerimaSection(
                  namaController: _namaController,
                  teleponController: _teleponController,
                  resepController: _resepController,
                  fotoResep: _c.fotoResep.value,
                  apakahAdaResep: _apakahAdaResep,
                  onPilihFoto: (source) => _c.pilihFotoResep(source),
                  onHapusFoto: _c.hapusFotoResep,
                ),
                const SizedBox(height: 14),

<<<<<<< HEAD
                // 2. ALAMAT PENGIRIMAN (RINGKAS)
                InkWell(
                  onTap: _bukaPilihAlamat,
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Padding(
                          padding: EdgeInsets.only(top: 2),
                          child: Icon(
                            Icons.location_on_rounded,
                            color: Color(0xFF0284C7),
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _alamatDipilih == null
                              ? const Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Pilih Alamat Pengiriman',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 14,
                                        color: Color(0xFF0F172A),
                                      ),
                                    ),
                                    SizedBox(height: 4),
                                    Text(
                                      'Ketuk untuk memilih atau menambah alamat baru',
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        color: Color(0xFF64748B),
                                      ),
                                    ),
                                  ],
                                )
                              : Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    RichText(
                                      text: TextSpan(
                                        style: const TextStyle(
                                          fontSize: 14,
                                          color: Color(0xFF0F172A),
                                        ),
                                        children: [
                                          TextSpan(
                                            text: _alamatDipilih!.namaPenerima,
                                            style: const TextStyle(
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                          TextSpan(
                                            text:
                                                ' (${_alamatDipilih!.noHp})',
                                            style: const TextStyle(
                                              color: Color(0xFF64748B),
                                              fontSize: 13,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      _alamatDipilih!.alamatBarisLengkap,
                                      style: const TextStyle(
                                        fontSize: 12.5,
                                        color: Color(0xFF334155),
                                        height: 1.35,
                                      ),
                                    ),
                                    if (_alamatDipilih!
                                        .wilayahRingkas
                                        .isNotEmpty) ...[
                                      const SizedBox(height: 2),
                                      Text(
                                        _alamatDipilih!.wilayahRingkas
                                            .toUpperCase(),
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: Color(0xFF475569),
                                          height: 1.35,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                        ),
                        const SizedBox(width: 8),
                        const Padding(
                          padding: EdgeInsets.only(top: 10),
                          child: Icon(
                            Icons.chevron_right_rounded,
                            color: Color(0xFF94A3B8),
                            size: 20,
                          ),
                        ),
                      ],
                    ),
=======
                // 2. ALAMAT PENGIRIMAN & PETA
                CheckoutAlamatSection(
                  isMemuatLokasi: _isMemuatLokasi,
                  onDapatkanLokasi: () => _c.dapatkanLokasiSaya(
                    context: context,
                    kodePosController: _kodePostalController,
                    alamatDetailController: _alamatDetailController,
>>>>>>> e058eca7274ed40fdb34af63ae44467596ecfbf1
                  ),
                  posisiPeta: _posisiPeta,
                  markers: _markers,
                  onMapCreated: (ctrl) => _c.mapController = ctrl,
                  onPetaTap: (pos) => _c.onPetaTap(
                    pos,
                    kodePosController: _kodePostalController,
                    alamatDetailController: _alamatDetailController,
                  ),
                  isMemuatProvinsi: _isMemuatProvinsi,
                  daftarProvinsi: _daftarProvinsi,
                  provinsiDipilih: _provinsiDipilih,
                  onProvinsiChanged: (val) {
                    _c.provinsiDipilih.value = val;
                    if (val != null) _c.muatKota(val['id'].toString());
                  },
                  isMemuatKota: _isMemuatKota,
                  daftarKota: _daftarKota,
                  kotaDipilih: _kotaDipilih,
                  galatKota: _galatKota,
                  onRetryKota: _provinsiDipilih != null
                      ? () => _c.muatKota(_provinsiDipilih!['id'].toString())
                      : null,
                  onKotaChanged: (val) {
                    _c.kotaDipilih.value = val;
                    if (val != null) {
                      _c.muatKecamatan(val['id'].toString());
                    }
                  },
                  isMemuatKecamatan: _isMemuatKecamatan,
                  daftarKecamatan: _daftarKecamatan,
                  kecamatanDipilih: _kecamatanDipilih,
                  galatKecamatan: _galatKecamatan,
                  onRetryKecamatan: _kotaDipilih != null
                      ? () => _c.muatKecamatan(_kotaDipilih!['id'].toString())
                      : null,
                  onKecamatanChanged: (val) {
                    _c.kecamatanDipilih.value = val;
                    if (val != null) {
                      _c.muatDesa(val['id'].toString());
                    }
                  },
                  isMemuatDesa: _isMemuatDesa,
                  daftarDesa: _daftarDesa,
                  desaDipilih: _desaDipilih,
                  galatDesa: _galatDesa,
                  onRetryDesa: _kecamatanDipilih != null
                      ? () => _c.muatDesa(_kecamatanDipilih!['id'].toString())
                      : null,
                  onDesaChanged: (val) => _c.desaDipilih.value = val,
                  alamatDetailController: _alamatDetailController,
                  kodePosController: _kodePostalController,
                ),
                const SizedBox(height: 14),

                // 3. KURIR RAJAONGKIR
                CheckoutKurirSection(
                  kotaDipilih: _kotaDipilih,
                  isMemuatTarif: _isMemuatTarif,
                  layananRajaOngkir: _layananRajaOngkir,
                  layananDipilih: _layananDipilih,
                  onLayananDipilih: (val) => _c.pilihLayanan(val),
                ),
                const SizedBox(height: 14),

                // 4. METODE PEMBAYARAN
                CheckoutPembayaranSection(
                  metodePembayaran: _metodePembayaran,
                  onMetodeChanged: (val) => _c.metodePembayaran.value = val,
                ),
                const SizedBox(height: 14),

                // 5. RINGKASAN PESANAN
                CheckoutRingkasanSection(
                  keranjangData: widget.keranjangData,
                  ongkirRajaOngkir: _ongkirRajaOngkir,
                  hitungPerkiraanTotal: _hitungPerkiraanTotal,
                ),
              ],
            ),
          ),
        ),

        // Bottom Bar Checkout
        bottomNavigationBar: CheckoutBottomBar(
          totalTagihan: _hitungPerkiraanTotal,
          isSedangCheckout: _isSedangCheckout,
          onProsesCheckout: _prosesCheckout,
        ),
      );
    });
  }
}
