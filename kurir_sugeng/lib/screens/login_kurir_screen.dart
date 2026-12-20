import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:sign_in_button/sign_in_button.dart';

import '../providers/kurir_provider.dart';

class LoginKurirScreen extends StatefulWidget {
  const LoginKurirScreen({super.key});

  @override
  State<LoginKurirScreen> createState() => _LoginKurirScreenState();
}

class _LoginKurirScreenState extends State<LoginKurirScreen> {
  final _formKey = GlobalKey<FormState>();
  bool _modeDaftar = false;
  bool _sembunyikanPassword = true;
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

  Future<void> _submit(KurirProvider kurir) async {
    if (!_formKey.currentState!.validate()) return;
    if (_modeDaftar) {
      await kurir.register(
        nama: _namaCtrl.text,
        email: _emailCtrl.text,
        noHp: _noHpCtrl.text,
        password: _passCtrl.text,
        konfirmasi: _konfCtrl.text,
      );
    } else {
      await kurir.login(_emailCtrl.text, _passCtrl.text);
    }
  }

  @override
  Widget build(BuildContext context) {
    final kurir = context.watch<KurirProvider>();

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    width: 84,
                    height: 84,
                    margin: const EdgeInsets.only(bottom: 12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE0F2FE),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.delivery_dining_rounded,
                      size: 48,
                      color: Color(0xFF0284C7),
                    ),
                  ),
                  Text(
                    _modeDaftar ? 'Daftar Kurir Sugeng' : 'Masuk Kurir Sugeng',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _modeDaftar
                        ? 'Buat akun kurir baru untuk mulai mengantar pesanan'
                        : 'Masuk untuk melihat tugas pengiriman & update lokasi',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 13,
                      color: Color(0xFF64748B),
                    ),
                  ),
                  const SizedBox(height: 24),
                  if (kurir.galat != null)
                    Container(
                      padding: const EdgeInsets.all(12),
                      margin: const EdgeInsets.only(bottom: 14),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFEE2E2),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: const Color(0xFFFECACA)),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.error_outline_rounded,
                            color: Color(0xFFDC2626),
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              kurir.galat!,
                              style: const TextStyle(
                                color: Color(0xFFDC2626),
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  if (_modeDaftar) ...[
                    TextFormField(
                      controller: _namaCtrl,
                      decoration: _inputDeco(
                        'Nama Lengkap',
                        Icons.person_outline_rounded,
                      ),
                      validator: (v) => (v == null || v.trim().isEmpty)
                          ? 'Nama wajib diisi'
                          : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _noHpCtrl,
                      keyboardType: TextInputType.phone,
                      decoration: _inputDeco(
                        'Nomor HP / WhatsApp',
                        Icons.phone_outlined,
                      ),
                      validator: (v) => (v == null || v.trim().isEmpty)
                          ? 'Nomor HP wajib diisi'
                          : null,
                    ),
                    const SizedBox(height: 12),
                  ],
                  TextFormField(
                    controller: _emailCtrl,
                    keyboardType: TextInputType.emailAddress,
                    decoration: _inputDeco(
                      'Email Kurir',
                      Icons.email_outlined,
                    ),
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) {
                        return 'Email wajib diisi';
                      }
                      if (!v.contains('@')) return 'Format email tidak valid';
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _passCtrl,
                    obscureText: _sembunyikanPassword,
                    decoration: _inputDeco(
                      'Password',
                      Icons.lock_outline_rounded,
                    ).copyWith(
                      suffixIcon: IconButton(
                        icon: Icon(
                          _sembunyikanPassword
                              ? Icons.visibility_off_outlined
                              : Icons.visibility_outlined,
                        ),
                        onPressed: () => setState(
                          () => _sembunyikanPassword = !_sembunyikanPassword,
                        ),
                      ),
                    ),
                    validator: (v) {
                      if (v == null || v.isEmpty) return 'Password wajib diisi';
                      if (_modeDaftar && v.length < 8) {
                        return 'Minimal 8 karakter';
                      }
                      return null;
                    },
                  ),
                  if (_modeDaftar) ...[
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _konfCtrl,
                      obscureText: _sembunyikanPassword,
                      decoration: _inputDeco(
                        'Konfirmasi Password',
                        Icons.lock_reset_rounded,
                      ),
                      validator: (v) =>
                          v != _passCtrl.text ? 'Password tidak sama' : null,
                    ),
                  ],
                  const SizedBox(height: 20),
                  SizedBox(
                    height: 48,
                    child: ElevatedButton(
                      onPressed: kurir.sedangMemuat ? null : () => _submit(kurir),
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
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 15,
                              ),
                            ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 48,
                    child: SignInButton(
                      Buttons.google,
                      text: 'Lanjutkan dengan Google',
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      onPressed: kurir.sedangMemuat
                          ? () {}
                          : () => kurir.loginGoogle(),
                    ),
                  ),
                  const SizedBox(height: 8),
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
      ),
    );
  }

  InputDecoration _inputDeco(String label, IconData icon) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon, size: 20),
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
      ),
    );
  }
}
