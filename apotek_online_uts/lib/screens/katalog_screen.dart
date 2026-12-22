import 'package:flutter/material.dart';
import 'package:skeletonizer/skeletonizer.dart';

import '../controllers/katalog_controller.dart';
import '../controllers/keranjang_controller.dart';
import '../models/produk_model.dart';
import '../services/layanan_api.dart';
import '../utils/app_state.dart';
import '../widgets/katalog/katalog_filter_header.dart';
import '../widgets/katalog/katalog_grid_sliver.dart';
import '../widgets/nav_bar_bawah.dart';
import '../widgets/widget_keadaan.dart';
import 'produk_detail_screen.dart';

class KatalogScreen extends StatefulWidget {
  const KatalogScreen({super.key});

  @override
  State<KatalogScreen> createState() => _KatalogScreenState();
}

class _KatalogScreenState extends State<KatalogScreen> {
  late final KatalogController _c;
  final ScrollController _scrollController = ScrollController();

  KeadaanMuat get _keadaan => _c.keadaan.value;
  InfoGalat? get _galat => _c.galat.value;
  List<ProdukModel> get _daftarProduk => _c.daftarProduk.value;
  String get _kategoriDipilih => _c.kategoriDipilih.value;
  List<String> get _kategoriList => _c.kategoriList;
  TextEditingController get _searchController => _c.searchController;
  bool get _sedangMuatLebih => _c.sedangMuatLebih.value;

  @override
  void initState() {
    super.initState();
    _c = KatalogController.to;
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      _c.muatLebih();
    }
  }

  Future<void> _muatData() => _c.muatData();
  Future<void> _muatJumlahKeranjang() =>
      KeranjangController.to.muatKeranjang(senyap: true);

  Future<void> _tambahItemKeranjang(ProdukModel produk) async {
    try {
      await LayananApi.tambahKeranjang(produk.id, 1);
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${produk.nama} ditambahkan ke keranjang'),
          backgroundColor: const Color(0xFF0284C7),
          duration: const Duration(seconds: 1),
          behavior: SnackBarBehavior.floating,
        ),
      );
      _muatJumlahKeranjang();
    } catch (e) {
      if (!mounted) return;
      final pesan = e is InfoGalat ? e.pesan : e.toString();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(pesan),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _bukaDetailProduk(ProdukModel produk) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ProdukDetailScreen(produkId: produk.id),
      ),
    );
    if (!mounted) return;
    _muatData();
    _muatJumlahKeranjang();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([
        _c.keadaan,
        _c.galat,
        _c.daftarProduk,
        _c.kategoriDipilih,
        _c.hasMore,
        _c.sedangMuatLebih,
        _c.modeUtsAktif,
      ]),
      builder: (context, _) {
      final isLandscape =
          MediaQuery.of(context).orientation == Orientation.landscape;

      return Scaffold(
      extendBody: true,
        appBar: AppBar(
          automaticallyImplyLeading: false,
          title: isLandscape
              ? Row(
                  children: [
                    const Text(
                      'Katalog Produk',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Container(
                        height: 38,
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFFE2E8F0)),
                        ),
                        child: Center(
                          child: TextField(
                            controller: _searchController,
                            textAlignVertical: TextAlignVertical.center,
                            style: const TextStyle(fontSize: 13),
                            decoration: InputDecoration(
                              isDense: true,
                              hintText: 'Cari obat, vitamin, atau alkes...',
                              hintStyle: const TextStyle(
                                fontSize: 12.5,
                                color: Color(0xFF94A3B8),
                              ),
                              prefixIcon: const Icon(
                                Icons.search_rounded,
                                color: Color(0xFF64748B),
                                size: 18,
                              ),
                              prefixIconConstraints: const BoxConstraints(
                                minWidth: 36,
                                minHeight: 36,
                              ),
                              suffixIcon: _searchController.text.isNotEmpty
                                  ? IconButton(
                                      icon: const Icon(
                                        Icons.close_rounded,
                                        size: 16,
                                        color: Color(0xFF64748B),
                                      ),
                                      onPressed: () {
                                        _searchController.clear();
                                        _muatData();
                                      },
                                    )
                                  : null,
                              border: InputBorder.none,
                              contentPadding: EdgeInsets.zero,
                            ),
                            onChanged: (_) => _c.cariDenganDebounce(),
                            onSubmitted: (_) => _muatData(),
                          ),
                        ),
                      ),
                    ),
                  ],
                )
              : const Text(
                  'Katalog Produk',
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
              KatalogFilterHeader(
                searchController: _searchController,
                kategoriList: _kategoriList,
                kategoriDipilih: _kategoriDipilih,
                showSearchBar: !isLandscape,
                centerChips: isLandscape,
                onSearchSubmitted: (_) => _muatData(),
                onSearchClear: () {
                  _searchController.clear();
                  _muatData();
                },
                onKategoriSelected: (kat) => _c.gantiKategori(kat),
              ),
              Expanded(
                child: RefreshIndicator(
                  onRefresh: _muatData,
                  color: const Color(0xFF0284C7),
                  child: _keadaan == KeadaanMuat.memuat
                      ? Skeletonizer(
                          enabled: true,
                          effect: const ShimmerEffect(
                            baseColor: Color(0xFFE2E8F0),
                            highlightColor: Color(0xFFF8FAFC),
                          ),
                          child: CustomScrollView(
                            slivers: [
                              KatalogGridSliver(
                                daftarProduk: List.generate(
                                  6,
                                  (i) => ProdukModel(
                                    id: i,
                                    nama: 'Nama Produk Obat Apotek',
                                    deskripsi: 'Deskripsi singkat produk',
                                    harga: 25000,
                                    stok: 10,
                                    kategori: 'Obat',
                                    fotoUrl: '',
                                    tersedia: true,
                                    perluResep: false,
                                    satuan: 'Strip',
                                    batasPerPembelian: 5,
                                  ),
                                ),
                                sedangMuatLebih: false,
                                onTapProduk: (_) {},
                                onTambahKeranjang: (_) {},
                              ),
                            ],
                          ),
                        )
                      : WidgetKeadaan(
                    keadaan: _keadaan,
                    useGridSkeleton: true,
                    galat: _galat,
                    pesanKosong: 'Tidak ada produk yang cocok dengan pencarian.',
                    onCobaLagi: _muatData,
                    child: CustomScrollView(
                      controller: _scrollController,
                      slivers: [
                        KatalogGridSliver(
                          daftarProduk: _daftarProduk,
                          sedangMuatLebih: _sedangMuatLebih,
                          onTapProduk: _bukaDetailProduk,
                          onTambahKeranjang: _tambahItemKeranjang,
                        ),
                        if (_sedangMuatLebih)
                          const SliverToBoxAdapter(
                            child: Padding(
                              padding: EdgeInsets.symmetric(vertical: 20),
                              child: Center(
                                child: SizedBox(
                                  width: 24,
                                  height: 24,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.2,
                                    color: Color(0xFF0284C7),
                                  ),
                                ),
                              ),
                            ),
                          )
                        else
                          const SliverToBoxAdapter(
                            child: SizedBox(height: 110),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        bottomNavigationBar: const NavBarBawah(currentIndex: 1),
      );
    });
  }
}
