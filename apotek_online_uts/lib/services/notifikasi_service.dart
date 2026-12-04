import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// Layanan notifikasi lokal & push untuk informasi status pesanan apotek.
class NotifikasiService {
  NotifikasiService._();

  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  static bool _initialized = false;

  static Future<void> inisialisasi() async {
    if (_initialized) return;

    const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosSettings = DarwinInitializationSettings();
    const settings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _plugin.initialize(settings: settings);
    _initialized = true;
  }

  static Future<void> tampilkanNotifikasi({
    required int id,
    required String judul,
    required String isi,
  }) async {
    if (!_initialized) {
      await inisialisasi();
    }

    const androidDetails = AndroidNotificationDetails(
      'apotek_pesanan_channel',
      'Status Pesanan Apotek',
      channelDescription: 'Notifikasi pembaruan status pesanan dan resep',
      importance: Importance.high,
      priority: Priority.high,
    );
    const details = NotificationDetails(
      android: androidDetails,
      iOS: DarwinNotificationDetails(),
    );

    await _plugin.show(
      id: id,
      title: judul,
      body: isi,
      notificationDetails: details,
    );
  }
}
