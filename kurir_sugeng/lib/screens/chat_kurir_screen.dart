import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

class ChatKurirScreen extends StatefulWidget {
  final String room;
  final String namaPelanggan;

  const ChatKurirScreen({
    super.key,
    required this.room,
    required this.namaPelanggan,
  });

  @override
  State<ChatKurirScreen> createState() => _ChatKurirScreenState();
}

class _ChatKurirScreenState extends State<ChatKurirScreen> {
  static const String _pusherKey = '2229a1fa51940476a213';
  static const String _pusherCluster = 'ap1';
  static const String _channelName = 'chat-apotek';
  static const String _apiBase = 'https://apoteksugeng.dyt.my.id/api/chat';
  static const String _pengirim = 'kurir';

  final Dio _dio = Dio();
  final TextEditingController _pesanCtrl = TextEditingController();
  final ScrollController _scrollCtrl = ScrollController();
  final List<Map<String, String>> _pesanList = [];

  WebSocketChannel? _channel;
  String _status = 'Menghubungkan...';

  @override
  void initState() {
    super.initState();
    _muatRiwayat();
    _hubungkanPusher();
  }

  Future<void> _muatRiwayat() async {
    try {
      final res = await _dio.get(
        '$_apiBase/riwayat',
        queryParameters: {'room': widget.room},
      );
      final data = res.data['data'] as List? ?? [];
      if (!mounted) return;
      setState(() {
        _pesanList.clear();
        for (final item in data) {
          if (item is Map) {
            _pesanList.add({
              'sender': item['sender']?.toString() ?? 'sistem',
              'text': item['message']?.toString() ?? '',
            });
          }
        }
      });
      _scrollKeBawah();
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
      if (!mounted) return;

      channel.sink.add(jsonEncode({
        'event': 'pusher:subscribe',
        'data': {'channel': _channelName},
      }));

      setState(() => _status = 'Terhubung (Real-Time)');

      channel.stream.listen(
        (raw) {
          try {
            final envelope = jsonDecode(raw.toString()) as Map<String, dynamic>;
            if (envelope['event'] == 'pesan-baru') {
              final data = envelope['data'] is String
                  ? jsonDecode(envelope['data'] as String) as Map<String, dynamic>
                  : envelope['data'] as Map<String, dynamic>;
              if (data['room']?.toString() == widget.room) {
                if (!mounted) return;
                setState(() {
                  _pesanList.add({
                    'sender': data['sender']?.toString() ?? 'sistem',
                    'text': data['message']?.toString() ?? '',
                  });
                });
                _scrollKeBawah();
              }
            }
          } catch (_) {}
        },
        onError: (_) {
          if (mounted) setState(() => _status = 'Terputus');
        },
        onDone: () {
          if (mounted) setState(() => _status = 'Terputus');
        },
      );
    } catch (_) {
      if (mounted) setState(() => _status = 'Gagal terhubung');
    }
  }

  void _scrollKeBawah() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _kirimPesan() async {
    final teks = _pesanCtrl.text.trim();
    if (teks.isEmpty) return;
    _pesanCtrl.clear();

    try {
      await _dio.post(
        '$_apiBase/simpan',
        data: {
          'room': widget.room,
          'sender': _pengirim,
          'message': teks,
        },
      );
    } catch (_) {}
  }

  @override
  void dispose() {
    _channel?.sink.close();
    _pesanCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final terhubung = _status.startsWith('Terhubung');
    return Scaffold(
      backgroundColor: const Color(0xFFF4F7FA),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0077C2),
        foregroundColor: Colors.white,
        elevation: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Chat: ${widget.namaPelanggan}',
              style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700),
            ),
            Text(
              _status,
              style: TextStyle(
                fontSize: 11,
                color: terhubung ? Colors.lightGreenAccent : Colors.amberAccent,
              ),
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: _pesanList.isEmpty
                ? const Center(
                    child: Text(
                      'Belum ada pesan dengan pelanggan.',
                      style: TextStyle(color: Colors.black54, fontSize: 13),
                    ),
                  )
                : ListView.builder(
                    controller: _scrollCtrl,
                    padding: const EdgeInsets.all(14),
                    itemCount: _pesanList.length,
                    itemBuilder: (_, i) {
                      final p = _pesanList[i];
                      final saya = p['sender'] == _pengirim;
                      return Align(
                        alignment:
                            saya ? Alignment.centerRight : Alignment.centerLeft,
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 9,
                          ),
                          constraints: BoxConstraints(
                            maxWidth: MediaQuery.of(context).size.width * 0.75,
                          ),
                          decoration: BoxDecoration(
                            color: saya
                                ? const Color(0xFF0077C2)
                                : Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            border: saya
                                ? null
                                : Border.all(color: Colors.grey.shade200),
                          ),
                          child: Text(
                            p['text'] ?? '',
                            style: TextStyle(
                              fontSize: 13.5,
                              color: saya ? Colors.white : Colors.black87,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
          SafeArea(
            top: false,
            child: Container(
              color: Colors.white,
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _pesanCtrl,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _kirimPesan(),
                      decoration: InputDecoration(
                        hintText: 'Tulis pesan ke pelanggan...',
                        isDense: true,
                        filled: true,
                        fillColor: const Color(0xFFF1F5F9),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    style: IconButton.styleFrom(
                      backgroundColor: const Color(0xFF0077C2),
                    ),
                    onPressed: _kirimPesan,
                    icon: const Icon(Icons.send_rounded, color: Colors.white),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
