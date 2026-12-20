import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'providers/kurir_provider.dart';
import 'screens/daftar_pengiriman_screen.dart';
import 'screens/lengkapi_no_hp_screen.dart';
import 'screens/login_kurir_screen.dart';

void main() {
  runApp(
    ChangeNotifierProvider(
      create: (_) => KurirProvider()..inisialisasi(),
      child: const KurirSugengApp(),
    ),
  );
}

class KurirSugengApp extends StatelessWidget {
  const KurirSugengApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Kurir Apotek Sugeng',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: const Color(0xFF0077C2),
      ),
      home: Consumer<KurirProvider>(
        builder: (context, kurir, _) {
          if (!kurir.sudahInisialisasi) {
            return const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            );
          }
          if (!kurir.sedangLogin) {
            return const LoginKurirScreen();
          }
          if (kurir.noHpKurir.trim().isEmpty) {
            return const LengkapiNoHpScreen();
          }
          return const DaftarPengirimanScreen();
        },
      ),
    );
  }
}
