import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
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
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF0284C7)),
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFFF8FAFC),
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

class KurirProvider extends ChangeNotifier {
  static const String baseUrl = 'https://apoteksugeng.dyt.my.id/api';

  final Dio _dio = Dio(
    BaseOptions(
      baseUrl: baseUrl,
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 15),
      headers: {'Accept': 'application/json'},
    ),
  );

  String _token = '';
  String _namaKurir = '';
  String _noHpKurir = '';
  bool _sudahInisialisasi = false;
  bool _sedangMemuat = false;
  String? _galat;
  List<Map<String, dynamic>> _daftarPesanan = [];
  Position? _posisiSekarang;

  bool get sudahInisialisasi => _sudahInisialisasi;
  bool get sedangLogin => _token.isNotEmpty;
  String get namaKurir => _namaKurir;
  String get noHpKurir => _noHpKurir;
  bool get sedangMemuat => _sedangMemuat;
  String? get galat => _galat;
  List<Map<String, dynamic>> get daftarPesanan => _daftarPesanan;
  Position? get posisiSekarang => _posisiSekarang;

  Future<void> inisialisasi() async {
    final prefs = await SharedPreferences.getInstance();
    _token = prefs.getString('kurir_token') ?? '';
    _namaKurir = prefs.getString('kurir_nama') ?? '';
    _noHpKurir = prefs.getString('kurir_no_hp') ?? '';
    if (_token.isNotEmpty) {
      _dio.options.headers['Authorization'] = 'Bearer $_token';
      await muatPesanan();
    }
    _sudahInisialisasi = true;
    notifyListeners();
  }

  Future<void> _simpanSesi(Map<String, dynamic> data) async {
    _token = data['token']?.toString() ?? '';
    final user = data['user'] as Map<String, dynamic>? ?? {};
    _namaKurir = user['name']?.toString() ?? 'Kurir';
    _noHpKurir = user['no_hp']?.toString() ?? '';
    _dio.options.headers['Authorization'] = 'Bearer $_token';

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('kurir_token', _token);
    await prefs.setString('kurir_nama', _namaKurir);
    await prefs.setString('kurir_no_hp', _noHpKurir);
  }

  Future<bool> login(String email, String password) async {
    _sedangMemuat = true;
    _galat = null;
    notifyListeners();
    try {
      final res = await _dio.post(
        '/auth/login',
        data: {'email': email.trim(), 'password': password},
      );
      await _simpanSesi(res.data['data'] as Map<String, dynamic>);
      await muatPesanan();
      return true;
    } on DioException catch (e) {
      _galat = e.response?.data?['message']?.toString() ??
          'Login gagal. Periksa email & password.';
      return false;
    } finally {
      _sedangMemuat = false;
      notifyListeners();
    }
  }

  Future<bool> register({
    required String nama,
    required String email,
    required String noHp,
    required String password,
    required String konfirmasi,
  }) async {
    _sedangMemuat = true;
    _galat = null;
    notifyListeners();
    try {
      final res = await _dio.post(
        '/auth/register',
        data: {
          'name': nama.trim(),
          'email': email.trim(),
          'no_hp': noHp.trim(),
          'role': 'kurir',
          'password': password,
          'password_confirmation': konfirmasi,
        },
      );
      await _simpanSesi(res.data['data'] as Map<String, dynamic>);
      await muatPesanan();
      return true;
    } on DioException catch (e) {
      _galat = e.response?.data?['message']?.toString() ?? 'Pendaftaran gagal.';
      return false;
    } finally {
      _sedangMemuat = false;
      notifyListeners();
    }
  }

  Future<bool> loginGoogle() async {
    _sedangMemuat = true;
    _galat = null;
    notifyListeners();
    try {
      await GoogleSignIn.instance.initialize();
      final account = await GoogleSignIn.instance.authenticate();
      final idToken = account.authentication.idToken;
      if (idToken == null || idToken.isEmpty) {
        _galat = 'Gagal mendapatkan ID Token Google.';
        return false;
      }
      final res = await _dio.post(
        '/auth/google',
        data: {'id_token': idToken},
      );
      await _simpanSesi(res.data['data'] as Map<String, dynamic>);
      await muatPesanan();
      return true;
    } catch (e) {
      _galat = 'Login Google gagal: $e';
      return false;
    } finally {
      _sedangMemuat = false;
      notifyListeners();
    }
  }

  Future<void> simpanNoHpLokal(String noHp) async {
    _noHpKurir = noHp.trim();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('kurir_no_hp', _noHpKurir);
    notifyListeners();
  }

  Future<void> logout() async {
    _token = '';
    _namaKurir = '';
    _noHpKurir = '';
    _daftarPesanan = [];
    _dio.options.headers.remove('Authorization');
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('kurir_token');
    await prefs.remove('kurir_nama');
    await prefs.remove('kurir_no_hp');
    notifyListeners();
  }

  Future<void> muatPesanan() async {
    _sedangMemuat = true;
    _galat = null;
    notifyListeners();
    try {
      final res = await _dio.get('/kurir-app/pesanan');
      final list = (res.data['data'] as List? ?? [])
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
      _daftarPesanan = list;
    } on DioException catch (e) {
      _galat = e.response?.data?['message']?.toString() ??
          'Gagal memuat daftar pesanan.';
    } finally {
      _sedangMemuat = false;
      notifyListeners();
    }
  }

  Future<bool> terimaPesanan(int pesananId) async {
    await perbaruiLokasiGps();
    try {
      await _dio.post(
        '/kurir-app/pesanan/$pesananId/terima',
        data: {
          'no_hp': _noHpKurir,
          'latitude': _posisiSekarang?.latitude,
          'longitude': _posisiSekarang?.longitude,
        },
      );
      await muatPesanan();
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> laporKeadaan(
    int pesananId, {
    required String judul,
    required String deskripsi,
  }) async {
    await perbaruiLokasiGps();
    try {
      await _dio.post(
        '/kurir-app/pesanan/$pesananId/tracking',
        data: {
          'judul': judul,
          'deskripsi': deskripsi,
          'latitude': _posisiSekarang?.latitude,
          'longitude': _posisiSekarang?.longitude,
        },
      );
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> selesaikanDenganFoto(int pesananId, File foto) async {
    await perbaruiLokasiGps();
    try {
      final formData = FormData.fromMap({
        'foto_bukti_sampai': await MultipartFile.fromFile(
          foto.path,
          filename: 'bukti_sampai.jpg',
        ),
        if (_posisiSekarang != null) 'latitude': _posisiSekarang!.latitude,
        if (_posisiSekarang != null) 'longitude': _posisiSekarang!.longitude,
      });
      await _dio.post('/kurir-app/pesanan/$pesananId/selesai', data: formData);
      await muatPesanan();
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> perbaruiLokasiGps() async {
    try {
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.denied ||
          perm == LocationPermission.deniedForever) {
        return;
      }
      _posisiSekarang = await Geolocator.getCurrentPosition();
      notifyListeners();
    } catch (_) {}
  }
}

class LengkapiNoHpScreen extends StatefulWidget {
  const LengkapiNoHpScreen({super.key});

  @override
  State<LengkapiNoHpScreen> createState() => _LengkapiNoHpScreenState();
}

class _LengkapiNoHpScreenState extends State<LengkapiNoHpScreen> {
  final _hpCtrl = TextEditingController();

  @override
  void dispose() {
    _hpCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Lengkapi Nomor HP Kurir')),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Masukkan nomor HP aktif Anda agar pelanggan dapat menghubungi Anda saat pengantaran.',
              style: TextStyle(color: Color(0xFF475569)),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _hpCtrl,
              keyboardType: TextInputType.phone,
              decoration: InputDecoration(
                labelText: 'Nomor HP / WhatsApp',
                hintText: '0812xxxxxxxx',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () {
                if (_hpCtrl.text.trim().isEmpty) return;
                context.read<KurirProvider>().simpanNoHpLokal(_hpCtrl.text);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF0284C7),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              child: const Text('Simpan & Lanjutkan'),
            ),
          ],
        ),
      ),
    );
  }
}

class LoginKurirScreen extends StatefulWidget {
  const LoginKurirScreen({super.key});

  @override
  State<LoginKurirScreen> createState() => _LoginKurirScreenState();
}

class _LoginKurirScreenState extends State<LoginKurirScreen> {
  bool _modeDaftar = false;
  final _namaCtrl = TextEditingController();
  final _noHpCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _konfCtrl = TextEditingController();

  @override
  void dispose() {
    _namaCtrl.dispose();
    _noHpCtrl.dispose();
    _emailCtrl.dispose();
    _passCtrl.dispose();
    _konfCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final kurir = context.watch<KurirProvider>();

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Icon(
                  Icons.delivery_dining_rounded,
                  size: 72,
                  color: Color(0xFF0284C7),
                ),
                const SizedBox(height: 12),
                Text(
                  _modeDaftar ? 'Daftar Kurir Sugeng' : 'Masuk Kurir Sugeng',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF0F172A),
                  ),
                ),
                const SizedBox(height: 20),
                if (kurir.galat != null)
                  Container(
                    padding: const EdgeInsets.all(12),
                    margin: const EdgeInsets.only(bottom: 14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEE2E2),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      kurir.galat!,
                      style: const TextStyle(color: Color(0xFFDC2626)),
                    ),
                  ),
                if (_modeDaftar) ...[
                  TextField(
                    controller: _namaCtrl,
                    decoration: InputDecoration(
                      labelText: 'Nama Lengkap',
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _noHpCtrl,
                    keyboardType: TextInputType.phone,
                    decoration: InputDecoration(
                      labelText: 'Nomor HP / WhatsApp',
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                TextField(
                  controller: _emailCtrl,
                  keyboardType: TextInputType.emailAddress,
                  decoration: InputDecoration(
                    labelText: 'Email Kurir',
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _passCtrl,
                  obscureText: true,
                  decoration: InputDecoration(
                    labelText: 'Password',
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
                if (_modeDaftar) ...[
                  const SizedBox(height: 12),
                  TextField(
                    controller: _konfCtrl,
                    obscureText: true,
                    decoration: InputDecoration(
                      labelText: 'Konfirmasi Password',
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 20),
                SizedBox(
                  height: 48,
                  child: ElevatedButton(
                    onPressed: kurir.sedangMemuat
                        ? null
                        : () {
                            if (_modeDaftar) {
                              kurir.register(
                                nama: _namaCtrl.text,
                                email: _emailCtrl.text,
                                noHp: _noHpCtrl.text,
                                password: _passCtrl.text,
                                konfirmasi: _konfCtrl.text,
                              );
                            } else {
                              kurir.login(_emailCtrl.text, _passCtrl.text);
                            }
                          },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF0284C7),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: kurir.sedangMemuat
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : Text(
                            _modeDaftar ? 'Daftar Sekarang' : 'Masuk',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                  ),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: kurir.sedangMemuat ? null : () => kurir.loginGoogle(),
                  icon: const Icon(Icons.g_mobiledata_rounded, size: 28),
                  label: const Text('Lanjutkan dengan Google'),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () => setState(() => _modeDaftar = !_modeDaftar),
                  child: Text(
                    _modeDaftar
                        ? 'Sudah punya akun kurir? Masuk'
                        : 'Belum punya akun kurir? Daftar',
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class DaftarPengirimanScreen extends StatelessWidget {
  const DaftarPengirimanScreen({super.key});

  Future<void> _bukaMaps(String alamat) async {
    final uri = Uri.parse(
      'https://www.google.com/maps/search/?api=1&query=${Uri.encodeComponent(alamat)}',
    );
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  Future<void> _laporKeadaanDialog(
    BuildContext context,
    KurirProvider kurir,
    int pesananId,
  ) async {
    final judulCtrl = TextEditingController(text: 'Sedang dalam perjalanan');
    final deskCtrl = TextEditingController();
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Laporkan Keadaan Terkini'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: judulCtrl,
              decoration: const InputDecoration(labelText: 'Status Singkat'),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: deskCtrl,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Keterangan (mis. Macet / Berhenti sebentar)',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () async {
              final ok = await kurir.laporKeadaan(
                pesananId,
                judul: judulCtrl.text.trim(),
                deskripsi: deskCtrl.text.trim(),
              );
              if (ctx.mounted) Navigator.pop(ctx);
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      ok
                          ? 'Lokasi & keadaan terkini berhasil dikirim!'
                          : 'Gagal mengirim laporan.',
                    ),
                  ),
                );
              }
            },
            child: const Text('Kirim'),
          ),
        ],
      ),
    );
  }

  Future<void> _uploadBuktiSampai(
    BuildContext context,
    KurirProvider kurir,
    int pesananId,
  ) async {
    final picked = await ImagePicker().pickImage(
      source: ImageSource.camera,
      maxWidth: 1024,
      maxHeight: 1024,
      imageQuality: 70,
    );
    if (picked == null) return;
    final ok = await kurir.selesaikanDenganFoto(pesananId, File(picked.path));
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            ok
                ? 'Pesanan selesai! Bukti foto berhasil diunggah.'
                : 'Gagal mengunggah bukti foto.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final kurir = context.watch<KurirProvider>();
    final aktifList = kurir.daftarPesanan.where((p) {
      final s = (p['status'] ?? '').toString().toLowerCase();
      return s == 'diproses' || s == 'dikirim';
    }).toList();

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF0F172A),
        elevation: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Tugas Pengiriman',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
            ),
            Text(
              kurir.posisiSekarang != null
                  ? 'GPS: ${kurir.posisiSekarang!.latitude.toStringAsFixed(4)}, ${kurir.posisiSekarang!.longitude.toStringAsFixed(4)}'
                  : 'Kurir: ${kurir.namaKurir} (${kurir.noHpKurir})',
              style: const TextStyle(fontSize: 11.5, color: Color(0xFF64748B)),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.my_location_rounded),
            tooltip: 'Perbarui GPS',
            onPressed: () => kurir.perbaruiLokasiGps(),
          ),
          IconButton(
            icon: const Icon(Icons.logout_rounded, color: Color(0xFFDC2626)),
            tooltip: 'Keluar',
            onPressed: () => kurir.logout(),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => kurir.muatPesanan(),
        child: kurir.sedangMemuat && aktifList.isEmpty
            ? const Center(child: CircularProgressIndicator())
            : aktifList.isEmpty
                ? ListView(
                    children: const [
                      SizedBox(height: 120),
                      Center(
                        child: Text(
                          'Belum ada pesanan yang perlu diantar.',
                          style: TextStyle(color: Color(0xFF64748B)),
                        ),
                      ),
                    ],
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(14),
                    itemCount: aktifList.length,
                    itemBuilder: (context, index) {
                      final p = aktifList[index];
                      final id = p['id'] as int;
                      final status = (p['status'] ?? '').toString();
                      final alamat = (p['alamat'] ?? '').toString();

                      return Card(
                        margin: const EdgeInsets.only(bottom: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    '#${p['nomor_pesanan']}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14,
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: status == 'dikirim'
                                          ? const Color(0xFFE0F2FE)
                                          : const Color(0xFFFEF3C7),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      status.toUpperCase(),
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                        color: status == 'dikirim'
                                            ? const Color(0xFF0284C7)
                                            : const Color(0xFFD97706),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(
                                p['nama_penerima']?.toString() ?? '-',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                alamat,
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  color: Color(0xFF475569),
                                ),
                              ),
                              const SizedBox(height: 12),
                              if (status == 'diproses')
                                Row(
                                  children: [
                                    OutlinedButton.icon(
                                      onPressed: () => _bukaMaps(alamat),
                                      icon: const Icon(Icons.map_outlined, size: 18),
                                      label: const Text('Peta'),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: ElevatedButton(
                                        onPressed: () => kurir.terimaPesanan(id),
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: const Color(0xFF0284C7),
                                          foregroundColor: Colors.white,
                                        ),
                                        child: const Text('Terima & Antar'),
                                      ),
                                    ),
                                  ],
                                )
                              else
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: [
                                    OutlinedButton.icon(
                                      onPressed: () => _bukaMaps(alamat),
                                      icon: const Icon(Icons.map_outlined, size: 16),
                                      label: const Text('Navigasi'),
                                    ),
                                    OutlinedButton.icon(
                                      onPressed: () => _laporKeadaanDialog(
                                        context,
                                        kurir,
                                        id,
                                      ),
                                      icon: const Icon(Icons.update_rounded, size: 16),
                                      label: const Text('Lapor Keadaan'),
                                    ),
                                    ElevatedButton.icon(
                                      onPressed: () => _uploadBuktiSampai(
                                        context,
                                        kurir,
                                        id,
                                      ),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: const Color(0xFF16A34A),
                                        foregroundColor: Colors.white,
                                      ),
                                      icon: const Icon(Icons.camera_alt_outlined, size: 16),
                                      label: const Text('Bukti Sampai'),
                                    ),
                                  ],
                                ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
      ),
    );
  }
}
