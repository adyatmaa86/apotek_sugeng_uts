import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/chat_provider.dart';

class RuangChatScreen extends StatefulWidget {
  final String room;
  final String judul;
  final String pengirim;

  const RuangChatScreen({
    super.key,
    required this.room,
    required this.judul,
    this.pengirim = 'pelanggan',
  });

  @override
  State<RuangChatScreen> createState() => _RuangChatScreenState();
}

class _RuangChatScreenState extends State<RuangChatScreen> {
  final TextEditingController _pesanCtrl = TextEditingController();
  final ScrollController _scrollCtrl = ScrollController();
  int _jumlahSebelumnya = 0;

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

  @override
  void dispose() {
    _pesanCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<ChatProvider>(
      create: (_) => ChatProvider(
        room: widget.room,
        pengirim: widget.pengirim,
        onChatSelesai: () {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Percakapan telah diselesaikan oleh admin.'),
              behavior: SnackBarBehavior.floating,
            ),
          );
        },
      ),
      child: Builder(
        builder: (context) {
          final chat = context.watch<ChatProvider>();
          final pesanList = chat.pesanList;
          if (pesanList.length != _jumlahSebelumnya) {
            _jumlahSebelumnya = pesanList.length;
            _scrollKeBawah();
          }

          return Scaffold(
            backgroundColor: const Color(0xFFF8FAFC),
            appBar: AppBar(
              backgroundColor: Colors.white,
              foregroundColor: const Color(0xFF0F172A),
              elevation: 0,
              title: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.judul,
                    style: const TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    chat.status,
                    style: TextStyle(
                      fontSize: 11,
                      color:
                          chat.terhubung ? const Color(0xFF00A859) : Colors.orange,
                    ),
                  ),
                ],
              ),
            ),
            body: Column(
              children: [
                Expanded(
                  child: pesanList.isEmpty
                      ? const Center(
                          child: Text(
                            'Belum ada pesan. Mulai percakapan sekarang.',
                            style: TextStyle(
                              color: Color(0xFF64748B),
                              fontSize: 13,
                            ),
                          ),
                        )
                      : ListView.builder(
                          controller: _scrollCtrl,
                          padding: const EdgeInsets.all(14),
                          itemCount: pesanList.length,
                          itemBuilder: (_, i) {
                            final p = pesanList[i];
                            final saya = p['sender'] == widget.pengirim;
                            return Align(
                              alignment: saya
                                  ? Alignment.centerRight
                                  : Alignment.centerLeft,
                              child: Container(
                                margin: const EdgeInsets.only(bottom: 8),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 9,
                                ),
                                constraints: BoxConstraints(
                                  maxWidth:
                                      MediaQuery.of(context).size.width * 0.75,
                                ),
                                decoration: BoxDecoration(
                                  color: saya
                                      ? const Color(0xFF0284C7)
                                      : Colors.white,
                                  borderRadius: BorderRadius.circular(12),
                                  border: saya
                                      ? null
                                      : Border.all(
                                          color: const Color(0xFFE2E8F0),
                                        ),
                                ),
                                child: Text(
                                  p['text'] ?? '',
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    color: saya
                                        ? Colors.white
                                        : const Color(0xFF0F172A),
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
                            onSubmitted: (teks) {
                              _pesanCtrl.clear();
                              context.read<ChatProvider>().kirimPesan(teks);
                            },
                            decoration: InputDecoration(
                              hintText: 'Tulis pesan...',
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
                            backgroundColor: const Color(0xFF0284C7),
                          ),
                          onPressed: () {
                            final teks = _pesanCtrl.text;
                            _pesanCtrl.clear();
                            context.read<ChatProvider>().kirimPesan(teks);
                          },
                          icon: const Icon(
                            Icons.send_rounded,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
