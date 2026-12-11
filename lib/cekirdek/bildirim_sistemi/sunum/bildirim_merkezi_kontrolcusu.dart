// lib/cekirdek/bildirim_sistemi/sunum/bildirim_merkezi_kontrolcusu.dart

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../ozellikler/toplu_rutinler/sunum/kontrolculer/grup_kontrolcusu.dart';
import '../alan/bildirim_olayi_modeli.dart';
import '../alan/bildirim_tercihi_modeli.dart';
import '../veri/bildirim_kutusu_deposu.dart';
import '../veri/bildirim_motoru.dart';
import '../veri/bildirim_tercih_deposu.dart';

final bildirimMotoruSaglayici = Provider<BildirimMotoru>((ref) {
  return BildirimMotoru();
});

final bildirimKutusuDeposuSaglayici = Provider<BildirimKutusuDeposu>((ref) {
  return BildirimKutusuDeposu();
});

final bildirimTercihDeposuSaglayici = Provider<BildirimTercihDeposu>((ref) {
  return BildirimTercihDeposu();
});

/// Kullanıcının uygulama içi bildirim kutusunu canlı dinler.
final bildirimKutusuSaglayici = StreamProvider<List<BildirimOlayi>>((ref) {
  final depo = ref.watch(bildirimKutusuDeposuSaglayici);
  final uidAsync = ref.watch(mevcutKullaniciIdSaglayici);
  return uidAsync.when(
    data: (uid) => depo.kutuyuDinle(uid),
    loading: () => Stream.value(const []),
    error: (_, _) => Stream.value(const []),
  );
});

/// Okunmamış bildirim sayısını rozet (badge) için döner.
final okunmamisBildirimSayisiSaglayici = Provider<int>((ref) {
  final kutu = ref.watch(bildirimKutusuSaglayici).value ?? const [];
  return kutu.where((b) => !b.okunduMu).length;
});

/// Kullanıcının bildirim tercihlerini yönetir ve Firestore ile senkronize eder.
final bildirimTercihiKontrolcusuSaglayici =
    AsyncNotifierProvider<BildirimTercihiKontrolcusu, BildirimTercihiModeli>(
  BildirimTercihiKontrolcusu.new,
);

class BildirimTercihiKontrolcusu extends AsyncNotifier<BildirimTercihiModeli> {
  @override
  Future<BildirimTercihiModeli> build() async {
    final uid = await ref.watch(mevcutKullaniciIdSaglayici.future);
    return ref.read(bildirimTercihDeposuSaglayici).getir(uid);
  }

  Future<void> guncelle(BildirimTercihiModeli yeniTercih) async {
    state = AsyncData(yeniTercih);
    final uid = await ref.read(mevcutKullaniciIdSaglayici.future);
    await ref.read(bildirimTercihDeposuSaglayici).kaydet(
          kullaniciId: uid,
          tercih: yeniTercih,
        );
  }

  Future<void> rutinSessizeAl({
    required String rutinId,
    DateTime? bitisTarihi,
  }) async {
    final uid = await ref.read(mevcutKullaniciIdSaglayici.future);
    await ref.read(bildirimTercihDeposuSaglayici).rutinSessizeAl(
          kullaniciId: uid,
          rutinId: rutinId,
          bitisTarihi: bitisTarihi,
        );
    ref.invalidateSelf();
  }

  Future<void> rutinSessizdenCikar(String rutinId) async {
    final uid = await ref.read(mevcutKullaniciIdSaglayici.future);
    await ref.read(bildirimTercihDeposuSaglayici).rutinSessizdenCikar(
          kullaniciId: uid,
          rutinId: rutinId,
        );
    ref.invalidateSelf();
  }
}
