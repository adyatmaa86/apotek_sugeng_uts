import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controllers/keranjang_controller.dart';
import '../screens/beranda_screen.dart';
import '../screens/katalog_screen.dart';
import '../screens/keranjang_screen.dart';
import '../screens/profil_screen.dart';
import '../screens/riwayat_pesanan_screen.dart';

/// Navigation Bar bawah terpusat (GetX Reactive) dengan gaya floating curved-notch.
/// Menggunakan [KeranjangController] untuk badge kuantitas keranjang secara otomatis.
class NavBarBawah extends StatelessWidget {
  final int currentIndex;

  const NavBarBawah({
    super.key,
    required this.currentIndex,
  });

  void _onDestinationSelected(BuildContext context, int index) {
    if (index == currentIndex) return;

    Widget target;
    switch (index) {
      case 0:
        target = const BerandaScreen();
        break;
      case 1:
        target = const KatalogScreen();
        break;
      case 2:
        target = const KeranjangScreen();
        break;
      case 3:
        target = const RiwayatPesananScreen();
        break;
      case 4:
        target = const ProfilScreen();
        break;
      default:
        return;
    }

    if (index == 0) {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => target),
        (route) => false,
      );
    } else {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => target),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final keranjangCtrl = Get.isRegistered<KeranjangController>()
        ? KeranjangController.to
        : Get.put(KeranjangController());

    const int itemCount = 5;
    const double barHeight = 68;
    const double circleSize = 52;
    const Color activeColor = Color(0xFF0284C7);
    const Color inactiveColor = Color(0xFF64748B);

    final labels = ['Beranda', 'Katalog', 'Keranjang', 'Riwayat', 'Profil'];

    Widget buildIcon(int index, bool isSelected) {
      final color = isSelected ? activeColor : inactiveColor;
      switch (index) {
        case 0:
          return Icon(isSelected ? Icons.home : Icons.home_outlined, color: color);
        case 1:
          return Icon(
            isSelected ? Icons.grid_view : Icons.grid_view_outlined,
            color: color,
          );
        case 2:
          return Obx(() {
            final count = keranjangCtrl.totalItem;
            return Stack(
              clipBehavior: Clip.none,
              children: [
                Icon(
                  isSelected ? Icons.shopping_bag : Icons.shopping_bag_outlined,
                  color: color,
                ),
                if (count > 0)
                  Positioned(
                    top: -4,
                    right: -6,
                    child: Container(
                      padding: const EdgeInsets.all(3),
                      decoration: const BoxDecoration(
                        color: activeColor,
                        shape: BoxShape.circle,
                      ),
                      constraints: const BoxConstraints(
                        minWidth: 16,
                        minHeight: 16,
                      ),
                      child: Text(
                        '$count',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 8.5,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
              ],
            );
          });
        case 3:
          return Icon(
            isSelected ? Icons.receipt_long : Icons.receipt_long_outlined,
            color: color,
          );
        case 4:
          return Icon(
            isSelected ? Icons.person : Icons.person_outline,
            color: color,
          );
        default:
          return const SizedBox.shrink();
      }
    }

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 4, 12, 10),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final totalWidth = constraints.maxWidth;
            final itemWidth = totalWidth / itemCount;
            final activeCenterX = (currentIndex * itemWidth) + (itemWidth / 2);

            return SizedBox(
              height: barHeight + 22,
              child: Stack(
                clipBehavior: Clip.none,
                alignment: Alignment.bottomCenter,
                children: [
                  // Background bar dengan lengkungan notch di posisi tab aktif
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    height: barHeight,
                    child: CustomPaint(
                      painter: _NotchedNavBarPainter(
                        centerX: activeCenterX,
                        notchRadius: (circleSize / 2) + 7,
                      ),
                    ),
                  ),

                  // Lingkaran floating untuk tab aktif
                  AnimatedPositioned(
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeOutCubic,
                    left: activeCenterX - (circleSize / 2),
                    top: 0,
                    child: GestureDetector(
                      onTap: () => _onDestinationSelected(context, currentIndex),
                      child: Container(
                        width: circleSize,
                        height: circleSize,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                          border: Border.all(color: activeColor, width: 3),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x1F0284C7),
                              blurRadius: 10,
                              offset: Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Center(child: buildIcon(currentIndex, true)),
                      ),
                    ),
                  ),

                  // Baris item navigasi
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    height: barHeight,
                    child: Row(
                      children: List.generate(itemCount, (index) {
                        final isSelected = index == currentIndex;
                        return Expanded(
                          child: InkWell(
                            borderRadius: BorderRadius.circular(20),
                            onTap: () => _onDestinationSelected(context, index),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                if (!isSelected) ...[
                                  buildIcon(index, false),
                                  const SizedBox(height: 4),
                                ] else
                                  const SizedBox(height: 26),
                                Text(
                                  labels[index],
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: isSelected
                                        ? FontWeight.bold
                                        : FontWeight.w500,
                                    color: isSelected
                                        ? const Color(0xFF0F172A)
                                        : inactiveColor,
                                  ),
                                ),
                                const SizedBox(height: 10),
                              ],
                            ),
                          ),
                        );
                      }),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _NotchedNavBarPainter extends CustomPainter {
  final double centerX;
  final double notchRadius;

  _NotchedNavBarPainter({
    required this.centerX,
    required this.notchRadius,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path();
    const double cornerRadius = 22;
    final double notchWidth = notchRadius * 1.35;
    final double notchDepth = notchRadius * 0.65;

    final double leftEdge = (centerX - notchWidth).clamp(cornerRadius, size.width - cornerRadius);
    final double rightEdge = (centerX + notchWidth).clamp(cornerRadius, size.width - cornerRadius);

    path.moveTo(cornerRadius, 0);
    path.lineTo(leftEdge, 0);

    // Lengkungan halus ke bawah untuk lingkaran floating
    path.cubicTo(
      leftEdge + notchWidth * 0.35,
      0,
      centerX - notchRadius * 0.85,
      notchDepth,
      centerX,
      notchDepth,
    );
    path.cubicTo(
      centerX + notchRadius * 0.85,
      notchDepth,
      rightEdge - notchWidth * 0.35,
      0,
      rightEdge,
      0,
    );

    path.lineTo(size.width - cornerRadius, 0);
    path.quadraticBezierTo(size.width, 0, size.width, cornerRadius);
    path.lineTo(size.width, size.height - cornerRadius);
    path.quadraticBezierTo(
      size.width,
      size.height,
      size.width - cornerRadius,
      size.height,
    );
    path.lineTo(cornerRadius, size.height);
    path.quadraticBezierTo(0, size.height, 0, size.height - cornerRadius);
    path.lineTo(0, cornerRadius);
    path.quadraticBezierTo(0, 0, cornerRadius, 0);
    path.close();

    canvas.drawShadow(path, const Color(0x26000000), 10, true);

    final paint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;
    canvas.drawPath(path, paint);

    final borderPaint = Paint()
      ..color = const Color(0xFFE2E8F0)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    canvas.drawPath(path, borderPaint);
  }

  @override
  bool shouldRepaint(covariant _NotchedNavBarPainter oldDelegate) {
    return oldDelegate.centerX != centerX ||
        oldDelegate.notchRadius != notchRadius;
  }
}
