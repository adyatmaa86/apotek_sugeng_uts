import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

import '../config/konfigurasi_kurir.dart';

class KurirProvider extends ChangeNotifier {
  final Dio _dio = Dio(
    BaseOptions(
      baseUrl: KonfigurasiKurir.baseUrl,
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
  int? _sedangProsesPesananId;
  String? _galat;
  List<Map<String, dynamic>> _daftarPesanan = [];
  Position? _posisiSekarang;
  String? _alamatSekarang;
  double? _lastGeoLat;
  double? _lastGeoLng;
  final Map<String, int> _unreadChat = {};

  String? get alamatSekarang => _alamatSekarang;
  WebSocketChannel? _pusherChannel;

  int unreadCount(String room) => _unreadChat[room] ?? 0;

  void resetUnread(String room) {
    if (_unreadChat.containsKey(room)) {
      _unreadChat.remove(room);
      notifyListeners();
    }
  }

  void _mulaiListenerChat() {
    if (_pusherChannel != null) return;
    try {
      final uri = Uri.parse(
        'wss://ws-ap1.pusher.com:443/app/2229a1fa51940476a213?protocol=7&client=dart&version=1.0',
      );
      _pusherChannel = WebSocketChannel.connect(uri);
      _pusherChannel!.sink.add(jsonEncode({
        'event': 'pusher:subscribe',
        'data': {'channel': 'chat-apotek'},
      }));
      _pusherChannel!.stream.listen((raw) {
        try {
          final env = jsonDecode(raw.toString()) as Map<String, dynamic>;
          if (env['event'] == 'pesan-baru') {
            final data = env['data'] is String
                ? jsonDecode(env['data'] as String) as Map<String, dynamic>
                : env['data'] as Map<String, dynamic>;
            final room = data['room']?.toString() ?? '';
            final sender = data['sender']?.toString() ?? '';
            if (room.startsWith('kurir_pesanan_') && sender != 'kurir') {
              _unreadChat[room] = (_unreadChat[room] ?? 0) + 1;
              notifyListeners();
            }
          }
        } catch (_) {}
      });
    } catch (_) {}
  }

  bool get sudahInisialisasi => _sudahInisialisasi;
  bool get sedangLogin => _token.isNotEmpty;
  String get namaKurir => _namaKurir;
  String get noHpKurir => _noHpKurir;
  bool get sedangMemuat => _sedangMemuat;
  int? get sedangProsesPesananId => _sedangProsesPesananId;
  String? get galat => _galat;
  List<Map<String, dynamic>> get daftarPesanan => _daftarPesanan;
  Position? get posisiSekarang => _posisiSekarang;

  String _ambilPesanError(Object e, String fallback) {
    if (e is DioException) {
      final data = e.response?.data;
      if (data is Map && data['message'] != null) {
        return data['message'].toString();
      }
      if (e.type == DioExceptionType.connectionTimeout ||
          e.type == DioExceptionType.receiveTimeout) {
        return 'Koneksi ke server timeout. Coba lagi.';
      }
      if (e.type == DioExceptionType.connectionError) {
        return 'Tidak ada koneksi internet atau server tidak terjangkau.';
      }
    }
    return fallback;
  }

  Future<void> inisialisasi() async {
    final prefs = await SharedPreferences.getInstance();
    _token = prefs.getString('kurir_token') ?? '';
    _namaKurir = prefs.getString('kurir_nama') ?? '';
    _noHpKurir = prefs.getString('kurir_no_hp') ?? '';
    if (_token.isNotEmpty) {
      _dio.options.headers['Authorization'] = 'Bearer $_token';
      await muatPesanan();
      _mulaiListenerChat();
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
      await _simpanSesi(Map<String, dynamic>.from(res.data['data'] as Map));
      await muatPesanan();
      return true;
    } catch (e) {
      _galat = _ambilPesanError(e, 'Login gagal. Periksa email & password.');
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
      await _simpanSesi(Map<String, dynamic>.from(res.data['data'] as Map));
      await muatPesanan();
      return true;
    } catch (e) {
      _galat = _ambilPesanError(e, 'Pendaftaran gagal. Periksa data Anda.');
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
      await GoogleSignIn.instance.initialize(
        clientId: KonfigurasiKurir.googleAndroidClientId,
        serverClientId: KonfigurasiKurir.googleWebClientId,
      );
      final account = await GoogleSignIn.instance.authenticate();
      final idToken = account.authentication.idToken;
      if (idToken == null || idToken.isEmpty) {
        _galat = 'Gagal mendapatkan ID Token Google.';
        return false;
      }
      final res = await _dio.post(
        '/auth/google',
        data: {'id_token': idToken, 'role': 'kurir'},
      );
      await _simpanSesi(Map<String, dynamic>.from(res.data['data'] as Map));
      await muatPesanan();
      return true;
    } catch (e) {
      _galat = _ambilPesanError(e, 'Login Google gagal: $e');
      return false;
    } finally {
      _sedangMemuat = false;
      notifyListeners();
    }
  }

  Future<bool> simpanNoHp(String noHp) async {
    final bersih = noHp.trim();
    if (bersih.isEmpty) return false;
    _sedangMemuat = true;
    _galat = null;
    notifyListeners();
    try {
      await _dio.post('/auth/profil', data: {'no_hp': bersih});
      _noHpKurir = bersih;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('kurir_no_hp', _noHpKurir);
      return true;
    } catch (e) {
      _galat = _ambilPesanError(e, 'Gagal menyimpan nomor HP ke server.');
      return false;
    } finally {
      _sedangMemuat = false;
      notifyListeners();
    }
  }

  Future<void> logout() async {
    _token = '';
    _namaKurir = '';
    _noHpKurir = '';
    _daftarPesanan = [];
    _posisiSekarang = null;
    _galat = null;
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
    } catch (e) {
      _galat = _ambilPesanError(e, 'Gagal memuat daftar pesanan.');
    } finally {
      _sedangMemuat = false;
      notifyListeners();
    }
  }

  Future<String?> terimaPesanan(int pesananId) async {
    _sedangProsesPesananId = pesananId;
    notifyListeners();
    try {
      await perbaruiLokasiGps();
      await _dio.post(
        '/kurir-app/pesanan/$pesananId/terima',
        data: {
          'no_hp': _noHpKurir,
          if (_posisiSekarang != null) 'latitude': _posisiSekarang!.latitude,
          if (_posisiSekarang != null) 'longitude': _posisiSekarang!.longitude,
        },
      );
      await muatPesanan();
      return null;
    } catch (e) {
      return _ambilPesanError(e, 'Gagal menerima pesanan.');
    } finally {
      _sedangProsesPesananId = null;
      notifyListeners();
    }
  }

  Future<String?> laporKeadaan(
    int pesananId, {
    required String judul,
    required String deskripsi,
  }) async {
    _sedangProsesPesananId = pesananId;
    notifyListeners();
    try {
      await perbaruiLokasiGps();
      await _dio.post(
        '/kurir-app/pesanan/$pesananId/tracking',
        data: {
          'judul': judul,
          'deskripsi': deskripsi,
          if (_posisiSekarang != null) 'latitude': _posisiSekarang!.latitude,
          if (_posisiSekarang != null) 'longitude': _posisiSekarang!.longitude,
        },
      );
      return null;
    } catch (e) {
      return _ambilPesanError(e, 'Gagal mengirim laporan keadaan.');
    } finally {
      _sedangProsesPesananId = null;
      notifyListeners();
    }
  }

  Future<String?> selesaikanDenganFoto(int pesananId, File foto) async {
    _sedangProsesPesananId = pesananId;
    notifyListeners();
    try {
      await perbaruiLokasiGps();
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
      return null;
    } catch (e) {
      return _ambilPesanError(e, 'Gagal mengunggah bukti foto.');
    } finally {
      _sedangProsesPesananId = null;
      notifyListeners();
    }
  }

  Future<String?> perbaruiLokasiGps() async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        return 'GPS HP belum aktif. Silakan nyalakan lokasi.';
      }
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.denied ||
          perm == LocationPermission.deniedForever) {
        return 'Izin lokasi ditolak. Aktifkan di pengaturan HP.';
      }
      _posisiSekarang = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 10),
        ),
      );
      _alamatSekarang = null;
      notifyListeners();
      await _ambilAlamatDariKoordinat(
        _posisiSekarang!.latitude,
        _posisiSekarang!.longitude,
      );
      return null;
    } catch (_) {
      return 'Gagal mendapatkan koordinat GPS terbaru.';
    }
  }

  Future<void> _ambilAlamatDariKoordinat(double lat, double lng) async {
    if (_alamatSekarang != null &&
        _lastGeoLat != null &&
        _lastGeoLng != null &&
        (lat - _lastGeoLat!).abs() < 0.0005 &&
        (lng - _lastGeoLng!).abs() < 0.0005) {
      return;
    }
    try {
      final res = await Dio().get(
        'https://nominatim.openstreetmap.org/reverse',
        queryParameters: {'format': 'json', 'lat': lat, 'lon': lng},
        options: Options(headers: {'User-Agent': 'KurirSugengApp/1.0'}),
      );
      final nama = res.data is Map ? res.data['display_name']?.toString() : null;
      if (nama != null && nama.isNotEmpty) {
        _alamatSekarang = nama;
        _lastGeoLat = lat;
        _lastGeoLng = lng;
        notifyListeners();
      }
    } catch (_) {}
  }
}
