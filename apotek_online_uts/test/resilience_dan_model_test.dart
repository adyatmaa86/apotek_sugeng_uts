import 'package:flutter_test/flutter_test.dart';
import 'package:apotek_online_uts/config/app_flavor.dart';
import 'package:apotek_online_uts/models/produk_model.dart';
import 'package:apotek_online_uts/utils/format_rupiah.dart';

void main() {
  group('Pertemuan 12 - Unit Tests', () {
    test('formatRupiah memformat angka dengan benar', () {
      expect(formatRupiah(15000), 'Rp 15.000');
      expect(formatRupiah(0), 'Rp 0');
    });

    test('ProdukModel.fromJson memetakan JSON dengan benar', () {
      final produk = ProdukModel.fromJson({
        'id': 1,
        'nama': 'Paracetamol 500mg',
        'kategori': 'Obat',
        'harga': 12000,
        'stok': 10,
        'satuan': 'Strip',
        'tersedia': true,
        'perlu_resep': false,
        'batas_per_pembelian': 5,
      });

      expect(produk.id, 1);
      expect(produk.nama, 'Paracetamol 500mg');
      expect(produk.harga, 12000);
      expect(produk.tersedia, isTrue);
    });

    test('AppFlavor default mengembalikan dev', () {
      expect(AppFlavor.current, AppFlavorType.dev);
      expect(AppFlavor.isProduction, isFalse);
    });
  });
}
