import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'controllers/auth_controller.dart';
import 'controllers/keranjang_controller.dart';
import 'providers/spay_provider.dart';
import 'screens/splash_screen.dart';
import 'services/notifikasi_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Firebase.initializeApp();
  } catch (_) {}

  final authController = AuthController.to;
  await authController.muat();
  final keranjangController = KeranjangController.to;
  await NotifikasiService.inisialisasi();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthController>.value(value: authController),
        ChangeNotifierProvider<KeranjangController>.value(
          value: keranjangController,
        ),
        ChangeNotifierProvider<SpayProvider>(
          create: (_) => SpayProvider(),
        ),
      ],
      child: const ApotekOnlineApp(),
    ),
  );
}

class ApotekOnlineApp extends StatelessWidget {
  const ApotekOnlineApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Apotek Sugeng',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF0284C7)),
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFFF8F9FA),
        appBarTheme: const AppBarTheme(elevation: 0, centerTitle: false),
      ),
      home: const SplashScreen(),
    );
  }
}
