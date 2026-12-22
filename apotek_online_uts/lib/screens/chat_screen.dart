import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../controllers/auth_controller.dart';
import '../widgets/nav_bar_bawah.dart';
import 'ruang_chat_screen.dart';

class ChatScreen extends StatelessWidget {
  const ChatScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        automaticallyImplyLeading: false,
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF0F172A),
        elevation: 0,
        title: const Text(
          'Pesan & Chat',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
        ),
      ),
      body: Builder(
        builder: (context) {
          final userId = context.watch<AuthController>().pengguna.value?.id;
          final adminRoom =
              userId != null ? 'admin_user_$userId' : 'admin_1';

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _kartuKontak(
                context,
                ikon: Icons.support_agent_rounded,
                warna: const Color(0xFF0284C7),
                judul: 'Admin Apotek Sugeng',
                subjudul: 'Tanyakan stok obat, resep, atau bantuan pesanan',
                status: 'Online',
                room: adminRoom,
              ),
            ],
          );
        },
      ),
      bottomNavigationBar: const NavBarBawah(currentIndex: 3),
    );
  }

  Widget _kartuKontak(
    BuildContext context, {
    required IconData ikon,
    required Color warna,
    required String judul,
    required String subjudul,
    required String status,
    required String room,
  }) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => RuangChatScreen(
                room: room,
                judul: judul,
                pengirim: 'pelanggan',
              ),
            ),
          );
        },
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Row(
            children: [
              CircleAvatar(
                radius: 24,
                backgroundColor: warna.withValues(alpha: 0.12),
                child: Icon(ikon, color: warna, size: 26),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      judul,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 14.5,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subjudul,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF64748B),
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: warna.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  status,
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: warna,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
