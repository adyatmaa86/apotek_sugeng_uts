class KonfigurasiKurir {
  KonfigurasiKurir._();

  static const String baseUrl = 'https://apoteksugeng.dyt.my.id/api';

  /// OAuth 2.0 Client ID tipe Android khusus aplikasi kurir_sugeng.
  static const String googleAndroidClientId =
      '496845928699-ej6koiduf9dn2hqedcbo5hk3aacm98o3.apps.googleusercontent.com';

  /// OAuth 2.0 Client ID tipe Web (harus sama dengan GOOGLE_CLIENT_ID di .env Laravel).
  static const String googleWebClientId =
      '496845928699-4m6m2k6pp2a6dp13k5mpe9fqn4t8a6oe.apps.googleusercontent.com';
}
