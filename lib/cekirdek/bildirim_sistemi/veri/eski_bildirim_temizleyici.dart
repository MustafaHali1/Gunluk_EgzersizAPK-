// lib/cekirdek/bildirim_sistemi/veri/eski_bildirim_temizleyici.dart

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../hatalar/merkezi_kaydedici.dart';

/// Eski bildirim mimarisine ait tüm yerel anahtarları ve Firestore alanlarını temizler.
class EskiBildirimTemizleyici {
  static const String _tamamlandiAnahtari = 'bildirim_v3_temizlik_tamam_mi';

  /// Yerel SharedPreferences ve Firestore'daki eski bildirim kalıntılarını kalıcı olarak siler.
  static Future<void> calistir({
    required String kullaniciId,
    SharedPreferences? tercihler,
    FirebaseFirestore? firestore,
  }) async {
    final prefs = tercihler ?? await SharedPreferences.getInstance();

    // 1. Eski yerel anahtarları her zaman kontrol edip temizle
    final silinecekAnahtarlar = prefs.getKeys().where(
          (k) =>
              k.startsWith('rutin_sessiz_bitis_') ||
              k.startsWith('rutin_suresiz_sessiz_'),
        );
    for (final anahtar in silinecekAnahtarlar.toList()) {
      await prefs.remove(anahtar);
    }

    // 2. Eski Firestore alanlarını kullanıcı başına bir kez temizle
    final temizlendi = prefs.getBool(_tamamlandiAnahtari) ?? false;
    if (temizlendi || kullaniciId.isEmpty) return;

    try {
      final db = firestore ?? FirebaseFirestore.instance;
      await db.collection('kullanicilar').doc(kullaniciId).set({
        'fcmToken': FieldValue.delete(),
        'fcmGuncellemeTarihi': FieldValue.delete(),
      }, SetOptions(merge: true));
      await prefs.setBool(_tamamlandiAnahtari, true);
    } catch (e) {
      MerkeziKaydedici.bilgiYaz('Eski Firestore bildirim alanı temizliği ertelendi: $e');
    }
  }
}
