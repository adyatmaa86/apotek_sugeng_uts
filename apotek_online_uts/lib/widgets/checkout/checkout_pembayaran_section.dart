import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:idn_finlogos/idn_finlogos.dart';
import 'package:provider/provider.dart';

import '../../providers/spay_provider.dart';
import '../../screens/spay_topup_screen.dart';
import '../../utils/format_rupiah.dart';
import 'checkout_card_section.dart';

/// Section 4: Pilihan Metode Pembayaran dengan badge bank berwarna & saldo S Pay.
class CheckoutPembayaranSection extends StatelessWidget {
  final String metodePembayaran;
  final ValueChanged<String> onMetodeChanged;

  const CheckoutPembayaranSection({
    super.key,
    required this.metodePembayaran,
    required this.onMetodeChanged,
  });

  Widget _badgeBank(String kode) {
    final slug = switch (kode) {
      'BRI' => 'bri',
      'BCA' => 'bca',
      'MANDIRI' => 'mandiri',
      'QRIS' => 'qris',
      _ => null,
    };
    if (slug != null) {
      final meta = IdnFinLogos.get(slug);
      if (meta != null) {
        return SizedBox(
          width: 44,
          height: 28,
          child: SvgPicture.asset(
            meta.assetPath,
            fit: BoxFit.contain,
          ),
        );
      }
    }
    switch (kode) {
      case 'spay':
        return Container(
          width: 44,
          height: 28,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: const Color(0xFF0284C7),
            borderRadius: BorderRadius.circular(6),
          ),
          child: const Icon(
            Icons.account_balance_wallet_rounded,
            color: Colors.white,
            size: 17,
          ),
        );
      default:
        return Container(
          width: 44,
          height: 28,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: const Color(0xFF16A34A),
            borderRadius: BorderRadius.circular(6),
          ),
          child: const Text(
            'COD',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w900,
              fontSize: 10.5,
            ),
          ),
        );
    }
  }

  Widget _buildOption(
    BuildContext context, {
    required String value,
    required String title,
    required String subtitle,
    Widget? extra,
  }) {
    final dipilih = metodePembayaran == value;
    return InkWell(
      onTap: () => onMetodeChanged(value),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: dipilih ? const Color(0xFFF0F9FF) : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: dipilih ? const Color(0xFF0284C7) : const Color(0xFFE2E8F0),
            width: dipilih ? 1.8 : 1,
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            _badgeBank(value),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 11,
                      color: Color(0xFF64748B),
                    ),
                  ),
                  ?extra,
                ],
              ),
            ),
            if (dipilih)
              const Icon(
                Icons.check_circle_rounded,
                color: Color(0xFF0284C7),
                size: 20,
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final spay = context.watch<SpayProvider>();
    final saldoText = spay.memuat && spay.saldo == 0
        ? 'Memuat saldo...'
        : 'Saldo Anda: ${formatRupiah(spay.saldo)}';

    return CheckoutCardSection(
      icon: Icons.payment_outlined,
      title: 'Metode Pembayaran',
      subtitle: 'Pilih kanal pembayaran yang paling nyaman',
      content: Column(
        children: [
          _buildOption(
            context,
            value: 'cod',
            title: 'Bayar Tunai di Tempat (COD)',
            subtitle:
                'Pembayaran tunai langsung ke kurir saat paket obat sampai.',
          ),
          const SizedBox(height: 8),
          _buildOption(
            context,
            value: 'spay',
            title: 'Sugeng Pay (S Pay)',
            subtitle: saldoText,
            extra: Padding(
              padding: const EdgeInsets.only(top: 6),
              child: InkWell(
                onTap: () async {
                  final spayProv = context.read<SpayProvider>();
                  await Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const SpayTopupScreen()),
                  );
                  spayProv.muatSaldo();
                },
                child: const Text(
                  '+ Isi Saldo S Pay',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF0284C7),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          _buildOption(
            context,
            value: 'QRIS',
            title: 'QRIS (Scan Langsung)',
            subtitle:
                'Bayar instan via GoPay, OVO, DANA, ShopeePay, & M-Banking.',
          ),
          const SizedBox(height: 8),
          _buildOption(
            context,
            value: 'BRI',
            title: 'BRI Virtual Account',
            subtitle: 'Pembayaran otomatis via Virtual Account Bank BRI.',
          ),
          const SizedBox(height: 8),
          _buildOption(
            context,
            value: 'BCA',
            title: 'BCA Virtual Account',
            subtitle: 'Pembayaran otomatis via Virtual Account Bank BCA.',
          ),
          const SizedBox(height: 8),
          _buildOption(
            context,
            value: 'MANDIRI',
            title: 'Mandiri Virtual Account',
            subtitle: 'Pembayaran otomatis via Virtual Account Bank Mandiri.',
          ),
        ],
      ),
    );
  }
}
