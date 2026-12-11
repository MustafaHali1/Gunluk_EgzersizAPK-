// lib/cekirdek/bildirim_sistemi/veri/bildirim_kutusu_deposu.dart

import 'package:cloud_firestore/cloud_firestore.dart';
import '../alan/bildirim_olayi_modeli.dart';

/// Uygulama içi bildirim kutusunu (`kullanicilar/{uid}/bildirim_kutusu`) yönetir.
class BildirimKutusuDeposu {
  final FirebaseFirestore _firestore;

  BildirimKutusuDeposu({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  Stream<List<BildirimOlayi>> kutuyuDinle(String kullaniciId) {
    if (kullaniciId.isEmpty) return Stream.value(const []);
    return _firestore
        .collection('kullanicilar')
        .doc(kullaniciId)
        .collection('bildirim_kutusu')
        .orderBy('tarih', descending: true)
        .limit(50)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((doc) => BildirimOlayi.haritadanUret(doc.data(), doc.id))
              .toList(),
        )
        .handleError((_) => const <BildirimOlayi>[]);
  }

  Future<void> okunduIsaretle({
    required String kullaniciId,
    required String bildirimId,
  }) async {
    if (kullaniciId.isEmpty || bildirimId.isEmpty) return;
    try {
      await _firestore
          .collection('kullanicilar')
          .doc(kullaniciId)
          .collection('bildirim_kutusu')
          .doc(bildirimId)
          .update({'okunduMu': true});
    } catch (_) {}
  }

  Future<void> rutinBildirimleriniOkunduYap({
    required String kullaniciId,
    required String rutinId,
  }) async {
    if (kullaniciId.isEmpty || rutinId.isEmpty) return;
    try {
      final snap = await _firestore
          .collection('kullanicilar')
          .doc(kullaniciId)
          .collection('bildirim_kutusu')
          .where('rutinId', isEqualTo: rutinId)
          .where('okunduMu', isEqualTo: false)
          .get();
      if (snap.docs.isEmpty) return;
      final batch = _firestore.batch();
      for (final doc in snap.docs) {
        batch.update(doc.reference, {'okunduMu': true});
      }
      await batch.commit();
    } catch (_) {}
  }

  Future<void> tumunuOkunduYap(String kullaniciId) async {
    if (kullaniciId.isEmpty) return;
    try {
      final snap = await _firestore
          .collection('kullanicilar')
          .doc(kullaniciId)
          .collection('bildirim_kutusu')
          .where('okunduMu', isEqualTo: false)
          .get();
      if (snap.docs.isEmpty) return;
      final batch = _firestore.batch();
      for (final doc in snap.docs) {
        batch.update(doc.reference, {'okunduMu': true});
      }
      await batch.commit();
    } catch (_) {}
  }
}
