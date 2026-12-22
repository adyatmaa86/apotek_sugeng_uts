import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../controllers/keranjang_controller.dart';
import '../../models/keranjang_model.dart';
import 'kartu_item_keranjang.dart';

/// Daftar item keranjang yang ter-update secara reaktif dengan Provider.
class DaftarItemKeranjang extends StatelessWidget {
  final void Function(ItemKeranjangModel item, int delta) onUbahJumlah;
  final void Function(ItemKeranjangModel item) onHapus;

  const DaftarItemKeranjang({
    super.key,
    required this.onUbahJumlah,
    required this.onHapus,
  });

  @override
  Widget build(BuildContext context) {
    final items = context.watch<KeranjangController>().items;
    return Column(
      children: items.map((item) {
        return KartuItemKeranjang(
          key: ValueKey(item.id),
          item: item,
          onUbahJumlah: onUbahJumlah,
          onHapus: onHapus,
        );
      }).toList(),
    );
  }
}
