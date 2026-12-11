// lib/cekirdek/bildirim_sistemi/veri/bildirim_tercih_deposu.dart

import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../hatalar/merkezi_kaydedici.dart';
import '../alan/bildirim_tercihi_modeli.dart';

/// Kullanıcının bildirim tercihlerini hem yerel önbellekte hem de
/// sunucunun okuyabilmesi için `kullanicilar/{uid}/bildirim_tercihleri/genel` altında saklar.
class BildirimTercihDeposu {
  static const String _yerelAnahtar = 'bildirim_v3_tercihler';
  final FirebaseFirestore _firestore;

  BildirimTercihDeposu({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  Future<BildirimTercihiModeli> yerelGetir() async {
    final prefs = await SharedPreferences.getInstance();
    final ham = prefs.getString(_yerelAnahtar);
    if (ham == null || ham.isEmpty) return const BildirimTercihiModeli();
    try {
      return BildirimTercihiModeli.haritadanUret(
        jsonDecode(ham) as Map<String, dynamic>,
      );
    } catch (_) {
      return const BildirimTercihiModeli();
    }
  }

  Future<BildirimTercihiModeli> getir(String kullaniciId) async {
    final yerel = await yerelGetir();
    if (kullaniciId.isEmpty) return yerel;

    try {
      final doc = await _firestore
          .collection('kullanicilar')
          .doc(kullaniciId)
          .collection('bildirim_tercihleri')
          .doc('genel')
          .get();
      if (doc.exists && doc.data() != null) {
        final uzak = BildirimTercihiModeli.haritadanUret(doc.data());
        await _yerelKaydet(uzak);
        return uzak;
      }
      // İlk kez oluşturuluyorsa sunucu da okuyabilsin diye varsayılanı yaz
      await kaydet(kullaniciId: kullaniciId, tercih: yerel);
    } catch (e) {
      MerkeziKaydedici.bilgiYaz('Bildirim tercihleri uzaktan okunamadı: $e');
    }
    return yerel;
  }

  Future<void> kaydet({
    required String kullaniciId,
    required BildirimTercihiModeli tercih,
  }) async {
    await _yerelKaydet(tercih);
    if (kullaniciId.isEmpty) return;

    try {
      await _firestore
          .collection('kullanicilar')
          .doc(kullaniciId)
          .collection('bildirim_tercihleri')
          .doc('genel')
          .set(tercih.haritayaDonustur(), SetOptions(merge: true));
    } catch (e) {
      MerkeziKaydedici.bilgiYaz('Bildirim tercihleri Firestore kaydı atlandı: $e');
    }
  }

  Future<void> rutinSessizeAl({
    required String kullaniciId,
    required String rutinId,
    DateTime? bitisTarihi,
  }) async {
    final mevcut = await getir(kullaniciId);
    final guncelHarita = Map<String, String>.from(mevcut.sessizRutinler);
    guncelHarita[rutinId] =
        bitisTarihi == null ? 'suresiz' : bitisTarihi.toIso8601String();
    await kaydet(
      kullaniciId: kullaniciId,
      tercih: mevcut.kopyala(sessizRutinler: guncelHarita),
    );
  }

  Future<void> rutinSessizdenCikar({
    required String kullaniciId,
    required String rutinId,
  }) async {
    final mevcut = await getir(kullaniciId);
    final guncelHarita = Map<String, String>.from(mevcut.sessizRutinler);
    guncelHarita.remove(rutinId);
    await kaydet(
      kullaniciId: kullaniciId,
      tercih: mevcut.kopyala(sessizRutinler: guncelHarita),
    );
  }

  Future<void> _yerelKaydet(BildirimTercihiModeli tercih) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_yerelAnahtar, jsonEncode(tercih.haritayaDonustur()));
  }
}
