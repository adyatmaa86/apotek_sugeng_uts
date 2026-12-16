import 'package:flutter/material.dart';

/// Tab filter horizontal yang bisa digeser untuk Riwayat Pesanan (Semua, Belum Bayar, Dikemas, Dikirim, Selesai, Dibatalkan).
class RiwayatFilterTabs extends StatelessWidget {
  final int tabAktif;
  final ValueChanged<int> onTabDipilih;

  const RiwayatFilterTabs({
    super.key,
    required this.tabAktif,
    required this.onTabDipilih,
  });

  static const List<String> _labels = [
    'Semua',
    'Belum Bayar',
    'Dikemas',
    'Dikirim',
    'Selesai',
    'Dibatalkan',
  ];

  @override
  Widget build(BuildContext context) {
    final isLandscape =
        MediaQuery.of(context).orientation == Orientation.landscape;

    Widget buildTabItem(int index, {bool expand = false}) {
      final isSelected = tabAktif == index;
      final item = InkWell(
        onTap: () => onTabDipilih(index),
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: expand ? 8 : 14,
            vertical: 12,
          ),
          alignment: expand ? Alignment.center : null,
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: isSelected
                    ? const Color(0xFF0284C7)
                    : Colors.transparent,
                width: 2.5,
              ),
            ),
          ),
          child: Text(
            _labels[index],
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
              color: isSelected
                  ? const Color(0xFF0284C7)
                  : const Color(0xFF475569),
            ),
          ),
        ),
      );
      return expand ? Expanded(child: item) : item;
    }

    return Container(
      color: Colors.white,
      width: double.infinity,
      child: isLandscape
          ? Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(
                children: List.generate(
                  _labels.length,
                  (index) => buildTabItem(index, expand: true),
                ),
              ),
            )
          : SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(
                children: List.generate(
                  _labels.length,
                  (index) => buildTabItem(index),
                ),
              ),
            ),
    );
  }
}
