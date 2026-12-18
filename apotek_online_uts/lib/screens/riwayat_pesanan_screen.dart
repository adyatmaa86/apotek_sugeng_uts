import 'package:flutter/material.dart';

import '../controllers/keranjang_controller.dart';
import '../controllers/riwayat_pesanan_controller.dart';
import '../models/pesanan_model.dart';
import '../services/layanan_api.dart';
import '../utils/app_state.dart';
import '../widgets/nav_bar_bawah.dart';
import '../widgets/riwayat_pesanan/riwayat_dialog_resep.dart';
import '../widgets/riwayat_pesanan/riwayat_filter_tabs.dart';
import '../widgets/riwayat_pesanan/riwayat_kartu_pesanan.dart';
import '../widgets/widget_keadaan.dart';
import 'keranjang_screen.dart';
import 'lacak_pesanan_screen.dart';
import 'pesanan_detail_screen.dart';

class RiwayatPesananScreen extends StatefulWidget {
  final int initialTab;

  const RiwayatPesananScreen({super.key, this.initialTab = 0});

  @override
  State<RiwayatPesananScreen> createState() => _RiwayatPesananScreenState();
}

class _RiwayatPesananScreenState extends State<RiwayatPesananScreen> {
  late final RiwayatPesananController _c;

  KeadaanMuat get _keadaan => _c.keadaan.value;
  InfoGalat? get _galat => _c.galat.value;
  int get _tabFilter => _c.tabFilter.value;
  TextEditingController get _pencarianController => _c.pencarianController;
  DateTimeRange? get _rentangTanggal => _c.rentangTanggal.value;
  List<PesananModel> get _daftarPesananTersaring => _c.daftarPesananTersaring;

  @override
  void initState() {
    super.initState();
    _c = RiwayatPesananController.to;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _c.tabFilter.value = widget.initialTab;
      _c.muatRiwayat();
    });
  }

  Future<void> _muatRiwayat() => _c.muatRiwayat();

  Future<void> _bukaDetail(PesananModel pesanan) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => PesananDetailScreen(pesananId: pesanan.id),
      ),
    );
    if (!mounted) return;
    _muatRiwayat();
  }

  Future<void> _beliLagiAtauLacak(PesananModel pesanan) async {
    if (pesanan.status.toLowerCase() == 'dikirim') {
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => LacakPesananScreen(pesanan: pesanan),
        ),
      );
      return;
    }
    final keranjangCtrl = KeranjangController.to;
    final produkIds = pesanan.details.map((d) => d.produkId).toSet();
    await Future.wait(
      pesanan.details.map(
        (d) => LayananApi.tambahKeranjang(d.produkId, d.jumlah),
      ),
    );
    await keranjangCtrl.muatKeranjang(senyap: true);
    keranjangCtrl.selectedIds
      ..clear()
      ..addAll(
        keranjangCtrl.items
            .where((item) => produkIds.contains(item.produkId))
            .map((item) => item.id),
      );
    if (!mounted) return;
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const KeranjangScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([
        _c.keadaan,
        _c.galat,
        _c.semuaPesanan,
        _c.tabFilter,
        _c.rentangTanggal,
      ]),
      builder: (context, _) {
      final list = _daftarPesananTersaring;

      return Scaffold(
      extendBody: true,
        appBar: AppBar(
          automaticallyImplyLeading: false,
          title: const Text(
            'Riwayat Pesanan',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
          ),
          backgroundColor: Colors.white,
          foregroundColor: const Color(0xFF0F172A),
          elevation: 0,
        ),
        backgroundColor: const Color(0xFFF8FAFC),
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              RiwayatFilterTabs(
                tabAktif: _tabFilter,
                onTabDipilih: (index) {
                  _c.tabFilter.value = index;
                },
              ),
              // Search bar dihapus sesuai permintaan
              Expanded(
                child: RefreshIndicator(
                  onRefresh: () async {
                    await _muatRiwayat();
                  },
                  color: const Color(0xFF0284C7),
                  child: WidgetKeadaan(
                    keadaan: _keadaan,
                    galat: _galat,
                    pesanKosong: _pencarianController.text.isNotEmpty ||
                            _tabFilter != 0 ||
                            _rentangTanggal != null
                        ? 'Tidak ada pesanan yang sesuai dengan filter atau kata kunci.'
                        : 'Anda belum memiliki riwayat pesanan obat.',
                    onCobaLagi: () {
                      _muatRiwayat();
                    },
                    child: list.isEmpty
                        ? ListView(
                            children: const [
                              SizedBox(height: 100),
                              Center(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.assignment_outlined,
                                      size: 72,
                                      color: Color(0xFFCBD5E1),
                                    ),
                                    SizedBox(height: 12),
                                    Text(
                                      'Belum ada pesanan',
                                      style: TextStyle(
                                        fontSize: 15,
                                        color: Color(0xFF64748B),
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          )
                        : MediaQuery.of(context).orientation ==
                                Orientation.landscape
                            ? ListView.builder(
                                padding: const EdgeInsets.fromLTRB(
                                  12,
                                  8,
                                  12,
                                  110,
                                ),
                                itemCount: (list.length / 2).ceil(),
                                itemBuilder: (context, rowIndex) {
                                  final firstIndex = rowIndex * 2;
                                  final secondIndex = firstIndex + 1;
                                  final p1 = list[firstIndex];
                                  final p2 = secondIndex < list.length
                                      ? list[secondIndex]
                                      : null;
                                  return Padding(
                                    padding: const EdgeInsets.only(bottom: 8),
                                    child: Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Expanded(
                                          child: RiwayatKartuPesanan(
                                            pesanan: p1,
                                            onLihatResep: () =>
                                                tampilkanDialogResep(
                                                  context,
                                                  p1,
                                                ),
                                            onDetail: () => _bukaDetail(p1),
                                            onBeliLagiAtauLacak: () =>
                                                _beliLagiAtauLacak(p1),
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: p2 != null
                                              ? RiwayatKartuPesanan(
                                                  pesanan: p2,
                                                  onLihatResep: () =>
                                                      tampilkanDialogResep(
                                                        context,
                                                        p2,
                                                      ),
                                                  onDetail: () =>
                                                      _bukaDetail(p2),
                                                  onBeliLagiAtauLacak: () =>
                                                      _beliLagiAtauLacak(p2),
                                                )
                                              : const SizedBox.shrink(),
                                        ),
                                      ],
                                    ),
                                  );
                                },
                              )
                            : ListView.builder(
                            padding: const EdgeInsets.only(top: 8, bottom: 110),
                            itemCount: list.length,
                            itemBuilder: (context, index) {
                              final p = list[index];
                              return RiwayatKartuPesanan(
                                pesanan: p,
                                onLihatResep: () =>
                                    tampilkanDialogResep(context, p),
                                onDetail: () => _bukaDetail(p),
                                onBeliLagiAtauLacak: () =>
                                    _beliLagiAtauLacak(p),
                              );
                            },
                          ),
                  ),
                ),
              ),
            ],
          ),
        ),
        bottomNavigationBar: const NavBarBawah(currentIndex: 2),
      );
    });
  }
}
