class AppConstants {
  AppConstants._();

  static const String appName = 'Tracking Money';
  static const String applicationId = 'com.trackingmoney.app';
  static const String defaultLocale = 'id_ID';
  static const String defaultCurrency = 'IDR';
  static const String defaultCurrencySymbol = 'Rp';
  static const String defaultDateFormat = 'dd MMMM yyyy';
  static const String databaseName = 'tracking_money.db';
  static const int databaseVersion = 2;
  static const int defaultPageSize = 30;
  static const String fontFamily = 'PlusJakartaSans';

  static const List<String> paymentMethods = [
    'Tunai',
    'Transfer Bank',
    'QRIS',
    'E-Wallet',
    'Kartu Debit',
    'Kartu Kredit',
    'Lainnya',
  ];
}
