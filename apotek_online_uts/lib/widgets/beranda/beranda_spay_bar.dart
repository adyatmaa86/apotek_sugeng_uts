import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../controllers/auth_controller.dart';
import '../../screens/chat_screen.dart';
import '../../screens/riwayat_pesanan_screen.dart';
import '../../screens/spay_screen.dart';
import '../../services/dio_client.dart';

class BerandaSpayBar extends StatefulWidget {
  const BerandaSpayBar({super.key});

  @override
  State<BerandaSpayBar> createState() => _BerandaSpayBarState();
}

class _BerandaSpayBarState extends State<BerandaSpayBar> {
  int _saldo = 0;

  @override
  void initState() {
    super.initState();
    _muatSaldo();
  }

  Future<void> _muatSaldo() async {
    final prefs = await SharedPreferences.getInstance();
    final cached = prefs.getInt('spay_saldo_cache');
    if (cached != null && mounted) {
      setState(() => _saldo = cached);
    }
    if (!AuthController.to.sedangLogin) return;
    try {
      final res = await DioClient.instance.get('/spay/saldo');
      final data = DioClient.prosesData(res);
      if (data is Map && mounted) {
        final baru = int.tryParse(data['saldo_spay']?.toString() ?? '0') ?? 0;
        await prefs.setInt('spay_saldo_cache', baru);
        if (mounted) setState(() => _saldo = baru);
      }
    } catch (_) {}
  }

  String _formatRupiah(int angka) {
    final s = angka.toString();
    final buf = StringBuffer();
    for (int i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) buf.write('.');
      buf.write(s[i]);
    }
    return 'Rp$buf';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A000000),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          // Kiri: S Pay (klik -> buka halaman S Pay)
          Expanded(
            flex: 4,
            child: InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: () async {
                await Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const SpayScreen()),
                );
                _muatSaldo();
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE0F2FE),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(
                        Icons.account_balance_wallet_rounded,
                        color: Color(0xFF0284C7),
                        size: 18,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _formatRupiah(_saldo),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 13,
                              color: Color(0xFF0F172A),
                            ),
                          ),
                          const Text(
                            'S Pay',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF0284C7),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Container(width: 1, height: 28, color: const Color(0xFFE2E8F0)),
          // Tengah: Lacak Paket
          Expanded(
            flex: 3,
            child: InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const RiwayatPesananScreen()),
              ),
              child: const Column(
                children: [
                  Icon(Icons.local_shipping_outlined,
                      size: 18, color: Color(0xFF0D9488)),
                  SizedBox(height: 2),
                  Text(
                    'Lacak Paket',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF334155),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Container(width: 1, height: 28, color: const Color(0xFFE2E8F0)),
          // Kanan: Chat Apoteker
          Expanded(
            flex: 3,
            child: InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const ChatScreen()),
              ),
              child: const Column(
                children: [
                  Icon(Icons.support_agent_rounded,
                      size: 18, color: Color(0xFF0284C7)),
                  SizedBox(height: 2),
                  Text(
                    'Chat Apoteker',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF334155),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
