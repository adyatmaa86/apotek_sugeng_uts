import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart' show Color;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../controllers/auth_controller.dart';
import 'dio_client.dart';

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
}

/// Layanan notifikasi lokal & Firebase Cloud Messaging (FCM) untuk status pesanan.
class NotifikasiService {
  NotifikasiService._();

  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  static bool _initialized = false;
  static String? _fcmToken;

  static Future<void> inisialisasi() async {
    if (_initialized) return;

    const androidSettings = AndroidInitializationSettings('ic_notification');
    const iosSettings = DarwinInitializationSettings();
    const settings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _plugin.initialize(settings);

    // Setup Firebase Cloud Messaging
    try {
      FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
      final messaging = FirebaseMessaging.instance;
      await messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );

      messaging.onRegistered.listen((t) {
        _fcmToken = t;
        kirimTokenKeServer(t);
      });
      await messaging.register();
      try {
        // ignore: deprecated_member_use
        final currentToken = await messaging.getToken();
        if (currentToken != null && currentToken.isNotEmpty) {
          _fcmToken = currentToken;
          kirimTokenKeServer(currentToken);
        }
      } catch (_) {}

      // Kirim ulang token setiap kali user login (token sesi berubah).
      AuthController.to.token.addListener(() {
        final t = _fcmToken;
        if (t != null && t.isNotEmpty) kirimTokenKeServer(t);
      });

      FirebaseMessaging.onMessage.listen((RemoteMessage message) {
        final notif = message.notification;
        if (notif != null) {
          tampilkanNotifikasi(
            id: DateTime.now().millisecondsSinceEpoch ~/ 1000,
            judul: notif.title ?? 'Apotek Sugeng',
            isi: notif.body ?? '',
          );
        }
      });
    } catch (e) {
      debugPrint('FCM inisialisasi dilewati: $e');
    }

    _initialized = true;
  }

  static Future<void> kirimTokenKeServer(String fcmToken) async {
    if (!AuthController.to.sedangLogin) return;
    try {
      await DioClient.instance.post(
        '/auth/fcm-token',
        data: {'fcm_token': fcmToken},
      );
    } catch (_) {}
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
      icon: 'ic_notification',
      color: Color(0xFF0284C7),
      largeIcon: DrawableResourceAndroidBitmap('@mipmap/ic_launcher'),
    );
    const details = NotificationDetails(
      android: androidDetails,
      iOS: DarwinNotificationDetails(),
    );

    await _plugin.show(id, judul, isi, details);
  }
}
