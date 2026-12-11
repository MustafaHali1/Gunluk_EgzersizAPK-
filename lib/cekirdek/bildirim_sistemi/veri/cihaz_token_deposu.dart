// lib/cekirdek/bildirim_sistemi/veri/cihaz_token_deposu.dart

import 'dart:io';
import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../hatalar/merkezi_kaydedici.dart';
import '../alan/cihaz_kayit_modeli.dart';

/// Her fiziksel cihaz için benzersiz bir kimlik üretir ve FCM token'ını
/// `kullanicilar/{uid}/cihazlar/{cihazId}` altında çoklu cihaz uyumlu şekilde saklar.
class CihazTokenDeposu {
  static const String _cihazIdAnahtari = 'bildirim_v3_cihaz_id';
  final FirebaseFirestore _firestore;

  CihazTokenDeposu({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  Future<String> cihazIdAl() async {
    final prefs = await SharedPreferences.getInstance();
    var id = prefs.getString(_cihazIdAnahtari);
    if (id == null || id.isEmpty) {
      id = 'chz_${DateTime.now().millisecondsSinceEpoch}_${Random().nextInt(99999)}';
      await prefs.setString(_cihazIdAnahtari, id);
    }
    return id;
  }

  Future<void> tokenKaydet({
    required String kullaniciId,
    required String fcmToken,
  }) async {
    if (kullaniciId.isEmpty || fcmToken.isEmpty) return;
    try {
      final cihazId = await cihazIdAl();
      final kayit = CihazKayitModeli(
        cihazId: cihazId,
        fcmToken: fcmToken,
        platform: Platform.isIOS ? 'ios' : 'android',
        sonAktifTarih: DateTime.now(),
      );
      await _firestore
          .collection('kullanicilar')
          .doc(kullaniciId)
          .collection('cihazlar')
          .doc(cihazId)
          .set(kayit.haritayaDonustur(), SetOptions(merge: true));
    } catch (e) {
      MerkeziKaydedici.bilgiYaz('Cihaz FCM token kaydı atlandı: $e');
    }
  }

  Future<void> cihazKaydiniSil(String kullaniciId) async {
    if (kullaniciId.isEmpty) return;
    try {
      final cihazId = await cihazIdAl();
      await _firestore
          .collection('kullanicilar')
          .doc(kullaniciId)
          .collection('cihazlar')
          .doc(cihazId)
          .delete();
    } catch (_) {}
  }
}
