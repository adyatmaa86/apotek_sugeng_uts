import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

/// Provider untuk ruang chat real-time via Pusher WebSocket & API Laravel.
class ChatProvider extends ChangeNotifier {
  ChatProvider({
    required this.room,
    required this.pengirim,
    this.onChatSelesai,
  }) {
    muatRiwayat();
    _hubungkanPusher();
  }

  static const String _pusherKey = '2229a1fa51940476a213';
  static const String _pusherCluster = 'ap1';
  static const String _channelName = 'chat-apotek';
  static const String _apiBase = 'https://apoteksugeng.dyt.my.id/api/chat';

  final String room;
  final String pengirim;
  final VoidCallback? onChatSelesai;

  final Dio _dio = Dio();
  final List<Map<String, String>> _pesanList = [];
  WebSocketChannel? _channel;
  String _status = 'Menghubungkan...';
  bool _disposed = false;

  List<Map<String, String>> get pesanList => List.unmodifiable(_pesanList);
  String get status => _status;
  bool get terhubung => _status.startsWith('Terhubung');

  Future<void> muatRiwayat() async {
    try {
      final res = await _dio.get(
        '$_apiBase/riwayat',
        queryParameters: {'room': room},
      );
      final data = res.data['data'] as List? ?? [];
      if (_disposed) return;
      _pesanList
        ..clear()
        ..addAll(
          data.whereType<Map>().map(
                (item) => {
                  'sender': item['sender']?.toString() ?? 'sistem',
                  'text': item['message']?.toString() ?? '',
                },
              ),
        );
      notifyListeners();
    } catch (_) {}
  }

  Future<void> _hubungkanPusher() async {
    try {
      final uri = Uri.parse(
        'wss://ws-$_pusherCluster.pusher.com:443/app/$_pusherKey?protocol=7&client=dart&version=1.0',
      );
      final channel = WebSocketChannel.connect(uri);
      _channel = channel;

      await channel.ready;
      if (_disposed) return;

      channel.sink.add(jsonEncode({
        'event': 'pusher:subscribe',
        'data': {'channel': _channelName},
      }));

      _status = 'Terhubung (Real-Time)';
      notifyListeners();

      channel.stream.listen(
        (raw) {
          try {
            final envelope = jsonDecode(raw.toString()) as Map<String, dynamic>;
            if (envelope['event'] == 'pesan-baru') {
              final data = envelope['data'] is String
                  ? jsonDecode(envelope['data'] as String) as Map<String, dynamic>
                  : envelope['data'] as Map<String, dynamic>;
              if (data['room']?.toString() == room && !_disposed) {
                _pesanList.add({
                  'sender': data['sender']?.toString() ?? 'sistem',
                  'text': data['message']?.toString() ?? '',
                });
                notifyListeners();
              }
            } else if (envelope['event'] == 'chat-selesai') {
              final data = envelope['data'] is String
                  ? jsonDecode(envelope['data'] as String) as Map<String, dynamic>
                  : envelope['data'] as Map<String, dynamic>;
              if (data['room']?.toString() == room && !_disposed) {
                _pesanList.clear();
                notifyListeners();
                onChatSelesai?.call();
              }
            }
          } catch (_) {}
        },
        onError: (_) {
          if (!_disposed) {
            _status = 'Terputus';
            notifyListeners();
          }
        },
        onDone: () {
          if (!_disposed) {
            _status = 'Terputus';
            notifyListeners();
          }
        },
      );
    } catch (_) {
      if (!_disposed) {
        _status = 'Gagal terhubung';
        notifyListeners();
      }
    }
  }

  Future<void> kirimPesan(String teks) async {
    final bersih = teks.trim();
    if (bersih.isEmpty) return;

    try {
      await _dio.post(
        '$_apiBase/simpan',
        data: {
          'room': room,
          'sender': pengirim,
          'message': bersih,
        },
      );
    } catch (_) {}
  }

  @override
  void dispose() {
    _disposed = true;
    _channel?.sink.close();
    super.dispose();
  }
}
