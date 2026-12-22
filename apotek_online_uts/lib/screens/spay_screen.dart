import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/spay_provider.dart';
import '../utils/format_rupiah.dart';
import 'spay_topup_screen.dart';

class SpayScreen extends StatefulWidget {
  const SpayScreen({super.key});

  @override
  State<SpayScreen> createState() => _SpayScreenState();
}

class _SpayScreenState extends State<SpayScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<SpayProvider>().muatSaldo();
    });
  }

  Future<void> _muatData() => context.read<SpayProvider>().muatSaldo();

  @override
  Widget build(BuildContext context) {
    final spay = context.watch<SpayProvider>();
    final saldo = spay.saldo;
    final memuat = spay.memuat;
    final riwayat = spay.riwayat;
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0284C7),
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'Sugeng Pay (S Pay)',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: _muatData,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF0284C7), Color(0xFF0369A1)],
                ),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Saldo S Pay Anda',
                    style: TextStyle(color: Colors.white70, fontSize: 13),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    memuat && riwayat.isEmpty ? 'Memuat...' : formatRupiah(saldo),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    height: 46,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: const Color(0xFF0284C7),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: () async {
                        await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const SpayTopupScreen(),
                          ),
                        );
                        _muatData();
                      },
                      icon: const Icon(Icons.add_circle_outline_rounded),
                      label: const Text(
                        'Isi Saldo',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'Riwayat Isi Saldo',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 15,
                color: Color(0xFF0F172A),
              ),
            ),
            const SizedBox(height: 10),
            if (riwayat.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 30),
                child: Center(
                  child: Text(
                    'Belum ada riwayat isi saldo S Pay.',
                    style: TextStyle(color: Color(0xFF64748B), fontSize: 13),
                  ),
                ),
              )
            else
              ...riwayat.map((item) {
                final nominal =
                    int.tryParse(item['nominal']?.toString() ?? '0') ?? 0;
                final status = item['status']?.toString() ?? 'PENDING';
                final metode = item['metode']?.toString() ?? '-';
                final lunas = status == 'PAID';
                return Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: const BorderSide(color: Color(0xFFE2E8F0)),
                  ),
                  child: ListTile(
                    onTap: !lunas
                        ? () async {
                            await Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) =>
                                    SpayTopupScreen(instruksiAwal: item),
                              ),
                            );
                            _muatData();
                          }
                        : null,
                    leading: CircleAvatar(
                      backgroundColor: lunas
                          ? const Color(0xFFDCFCE7)
                          : const Color(0xFFFEF3C7),
                      child: Icon(
                        lunas ? Icons.check_rounded : Icons.schedule_rounded,
                        color: lunas
                            ? const Color(0xFF16A34A)
                            : const Color(0xFFD97706),
                      ),
                    ),
                    title: Text(
                      'Isi Saldo via $metode',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13.5,
                      ),
                    ),
                    subtitle: Text(
                      item['external_id']?.toString() ?? '-',
                      style: const TextStyle(fontSize: 11.5),
                    ),
                    trailing: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          '+${formatRupiah(nominal)}',
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 13.5,
                            color: Color(0xFF0F172A),
                          ),
                        ),
                        Text(
                          status,
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            color: lunas
                                ? const Color(0xFF16A34A)
                                : const Color(0xFFD97706),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }
}
