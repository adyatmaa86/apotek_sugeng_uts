import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

import '../controllers/pesanan_detail_controller.dart';
import '../models/pesanan_model.dart';
import '../services/dio_client.dart';
import 'pembayaran_native_screen.dart';
import '../utils/app_state.dart';
import '../widgets/pesanan_detail/pesanan_aksi_button.dart';
import '../widgets/pesanan_detail/pesanan_alamat_card.dart';
import '../widgets/pesanan_detail/pesanan_items_card.dart';
import '../widgets/pesanan_detail/pesanan_status_card.dart';
import '../widgets/pesanan_detail/pesanan_tagihan_card.dart';
import '../widgets/pesanan_detail/pesanan_xendit_card.dart';
import '../widgets/widget_keadaan.dart';
import 'beranda_screen.dart';

class PesananDetailScreen extends StatefulWidget {
  final int pesananId;

  const PesananDetailScreen({super.key, required this.pesananId});

  @override
  State<PesananDetailScreen> createState() => _PesananDetailScreenState();
}

class _PesananDetailScreenState extends State<PesananDetailScreen> {
  bool _sudahAjukanRefund = false;
  late final PesananDetailController _c;

  KeadaanMuat get _keadaan => _c.keadaan.value;
  InfoGalat? get _galat => _c.galat.value;
  PesananModel? get _pesanan => _c.pesanan.value;
  bool get _sedangUbahStatus => _c.sedangUbahStatus.value;

  @override
  void initState() {
    super.initState();
    _c = PesananDetailController();
    _c.muatDetailPesanan(widget.pesananId);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Future<void> _muatDetailPesanan() => _c.muatDetailPesanan(widget.pesananId);
  Future<void> _bukaInvoiceXendit() => _c.bukaInvoiceXendit(context);
  Future<void> _ubahStatus(String statusTarget, String pesanSukses) =>
      _c.ubahStatus(context, statusTarget, pesanSukses);

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([
        _c.keadaan,
        _c.galat,
        _c.pesanan,
        _c.sedangUbahStatus,
      ]),
      builder: (context, _) {
      final p = _pesanan;

      return Scaffold(
        backgroundColor: const Color(0xFFF8FAFC),
        appBar: AppBar(
          title: const Text(
            'Rincian Pesanan',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 17,
              color: Color(0xFF0F172A),
            ),
          ),
          backgroundColor: Colors.white,
          foregroundColor: const Color(0xFF0F172A),
          elevation: 0,
          bottom: const PreferredSize(
            preferredSize: Size.fromHeight(1),
            child: Divider(height: 1, color: Color(0xFFE2E8F0)),
          ),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () {
              if (Navigator.canPop(context)) {
                Navigator.pop(context);
              } else {
                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(builder: (context) => const BerandaScreen()),
                  (route) => false,
                );
              }
            },
          ),
          actions: [
            IconButton(
              icon: const Icon(Icons.refresh_rounded, color: Color(0xFF334155)),
              tooltip: 'Muat Ulang Status',
              onPressed: _muatDetailPesanan,
            ),
            IconButton(
              icon: const Icon(Icons.home_outlined, color: Color(0xFF334155)),
              tooltip: 'Kembali ke Beranda',
              onPressed: () {
                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(builder: (context) => const BerandaScreen()),
                  (route) => false,
                );
              },
            ),
          ],
        ),
        body: WidgetKeadaan(
          keadaan: _keadaan,
          galat: _galat,
          onCobaLagi: _muatDetailPesanan,
          child: p == null
              ? const SizedBox()
              : SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      PesananStatusCard(pesanan: p),
                      const SizedBox(height: 14),
                      PesananAlamatCard(pesanan: p),
                      const SizedBox(height: 14),
                      PesananItemsCard(details: p.details),
                      const SizedBox(height: 14),
                      PesananTagihanCard(pesanan: p),
                      PesananXenditCard(
                        pesanan: p,
                        onBukaInvoice: _bukaInvoiceXendit,
                      ),
                      PesananAksiButton(
                        pesanan: p,
                        sedangUbahStatus: _sedangUbahStatus,
                        onUbahStatus: _ubahStatus,
                      ),
                      if (p.status.toLowerCase() == 'menunggu_pembayaran' &&
                          ['QRIS', 'BRI', 'BCA', 'MANDIRI'].contains(
                              p.metodePembayaran.toUpperCase()) &&
                          (p.xenditPaymentUrl ?? '').isNotEmpty) ...[
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF0284C7),
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => PembayaranNativeScreen(
                                    pesananId: p.id,
                                    nomorPesanan: p.nomorPesanan,
                                    metode: p.metodePembayaran.toUpperCase(),
                                    nominal: p.total,
                                    paymentCode: p.xenditPaymentUrl!,
                                  ),
                                ),
                              ).then((_) => _muatDetailPesanan());
                            },
                            icon: const Icon(Icons.qr_code_2_rounded),
                            label: const Text(
                              'Lanjutkan Pembayaran',
                              style: TextStyle(fontWeight: FontWeight.w700),
                            ),
                          ),
                        ),
                      ],
                      if (!(_sudahAjukanRefund) &&
                          ((p.metodePembayaran.toLowerCase() == 'cod' &&
                                  p.status.toLowerCase() == 'selesai') ||
                              (p.metodePembayaran.toLowerCase() != 'cod' &&
                                  ['diproses', 'dikirim', 'selesai']
                                      .contains(p.status.toLowerCase())))) ...[
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.red.shade700,
                              side: BorderSide(color: Colors.red.shade300),
                              padding: const EdgeInsets.symmetric(vertical: 13),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            onPressed: () async {
                              final messenger = ScaffoldMessenger.of(context);
                              final alasanCtrl = TextEditingController();
                              final alasan = await showDialog<String>(
                                context: context,
                                builder: (ctx) => AlertDialog(
                                  title: const Text('Ajukan Refund'),
                                  content: TextField(
                                    controller: alasanCtrl,
                                    maxLines: 3,
                                    decoration: const InputDecoration(
                                      hintText: 'Tuliskan alasan pengembalian...',
                                      border: OutlineInputBorder(),
                                    ),
                                  ),
                                  actions: [
                                    TextButton(
                                      onPressed: () => Navigator.pop(ctx),
                                      child: const Text('Batal'),
                                    ),
                                    ElevatedButton(
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: Colors.red.shade700,
                                        foregroundColor: Colors.white,
                                      ),
                                      onPressed: () => Navigator.pop(
                                        ctx,
                                        alasanCtrl.text.trim(),
                                      ),
                                      child: const Text('Kirim Refund'),
                                    ),
                                  ],
                                ),
                              );
                              if (alasan == null || alasan.isEmpty || !mounted) {
                                return;
                              }
                              try {
                                final res = await DioClient.instance.post(
                                  '/pesanan/${p.id}/refund',
                                  data: {'alasan': alasan},
                                );
                                if (!mounted) return;
                                setState(() => _sudahAjukanRefund = true);
                                final msg = res.data['message']?.toString() ??
                                    'Pengajuan refund berhasil dikirim!';
                                messenger.showSnackBar(
                                  SnackBar(
                                    content: Text(msg),
                                    backgroundColor: const Color(0xFF00A859),
                                  ),
                                );
                                _muatDetailPesanan();
                              } catch (e) {
                                if (!mounted) return;
                                String errMsg = 'Gagal mengajukan refund.';
                                if (e is DioException &&
                                    e.response?.statusCode == 409) {
                                  setState(() => _sudahAjukanRefund = true);
                                }
                                if (e is DioException &&
                                    e.response?.data is Map &&
                                    e.response?.data['message'] != null) {
                                  errMsg =
                                      e.response!.data['message'].toString();
                                }
                                messenger.showSnackBar(
                                  SnackBar(
                                    content: Text(errMsg),
                                    backgroundColor: Colors.red.shade700,
                                  ),
                                );
                              }
                            },
                            icon: const Icon(Icons.assignment_return_outlined),
                            label: const Text(
                              'Ajukan Refund / Pengembalian',
                              style: TextStyle(fontWeight: FontWeight.w700),
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 40),
                    ],
                  ),
                ),
        ),
      );
    });
  }
}
