// lib/cekirdek/bildirim_sistemi/alan/cihaz_kayit_modeli.dart

/// Çoklu cihaz FCM token yönetiminde her fiziksel cihazın kaydını temsil eder.
class CihazKayitModeli {
  final String cihazId;
  final String fcmToken;
  final String platform;
  final DateTime sonAktifTarih;

  const CihazKayitModeli({
    required this.cihazId,
    required this.fcmToken,
    required this.platform,
    required this.sonAktifTarih,
  });

  Map<String, dynamic> haritayaDonustur() {
    return {
      'cihazId': cihazId,
      'fcmToken': fcmToken,
      'platform': platform,
      'sonAktifTarih': sonAktifTarih.toIso8601String(),
    };
  }
}
