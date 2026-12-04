/// Konfigurasi Flavor aplikasi (dev, staging, prod) via --dart-define=FLAVOR=...
enum AppFlavorType { dev, staging, prod }

class AppFlavor {
  AppFlavor._();

  static const String _rawFlavor = String.fromEnvironment(
    'FLAVOR',
    defaultValue: 'dev',
  );

  static AppFlavorType get current {
    switch (_rawFlavor.toLowerCase()) {
      case 'prod':
      case 'production':
        return AppFlavorType.prod;
      case 'staging':
        return AppFlavorType.staging;
      default:
        return AppFlavorType.dev;
    }
  }

  static String get label => current.name.toUpperCase();
  static bool get isProduction => current == AppFlavorType.prod;
}
