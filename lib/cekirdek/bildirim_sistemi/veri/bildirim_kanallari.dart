// lib/cekirdek/bildirim_sistemi/veri/bildirim_kanallari.dart

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import '../alan/bildirim_olayi_modeli.dart';

/// Android 8+ için ayrıştırılmış 4 resmi bildirim kanalını tanımlar ve kaydeder.
class BildirimKanallari {
  static const String sohbetId = 'kanal_sohbet';
  static const String kanitId = 'kanal_kanit';
  static const String yarisId = 'kanal_yaris';
  static const String seriId = 'kanal_seri_alarm';

  static const List<AndroidNotificationChannel> tumKanallar = [
    AndroidNotificationChannel(
      sohbetId,
      'Sohbet Mesajları',
      description: 'Grup sohbetlerinden gelen anlık mesajlar',
      importance: Importance.high,
    ),
    AndroidNotificationChannel(
      kanitId,
      'Kanıt & Tepkiler',
      description: 'Fotoğraf kanıtları ve arkadaş tepkileri',
      importance: Importance.high,
    ),
    AndroidNotificationChannel(
      yarisId,
      'Yarış & Liderlik',
      description: 'Süreli yarış başlangıç, sıralama ve kupa duyuruları',
      importance: Importance.high,
    ),
    AndroidNotificationChannel(
      seriId,
      'Seri Kurtarma & Hatırlatıcılar',
      description: 'Sabah motivasyonu ve akşam seri kurtarma uyarıları',
      importance: Importance.high,
    ),
  ];

  static AndroidNotificationChannel kanalSec(BildirimTuru tur) {
    return switch (tur) {
      BildirimTuru.sohbetMesaji => tumKanallar[0],
      BildirimTuru.kanitPaylasimi || BildirimTuru.tepki => tumKanallar[1],
      BildirimTuru.yarisDuyurusu => tumKanallar[2],
      BildirimTuru.seriUyarisi => tumKanallar[3],
    };
  }

  static Future<void> kanallariOlustur(
    FlutterLocalNotificationsPlugin eklenti,
  ) async {
    final android = eklenti
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    if (android == null) return;
    for (final kanal in tumKanallar) {
      await android.createNotificationChannel(kanal);
    }
  }
}
