// lib/ozellikler/toplu_rutinler/sunum/kontrolculer/rutin_yaris_kontrolcusu.dart

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../alan/grup_uyesi_modeli.dart';
import '../../alan/toplu_rutin_modeli.dart';
import '../../veri/firestore_grup_servisi.dart';
import 'kullanici_profil_kontrolcusu.dart';

final rutinYarisKontrolcusuSaglayici = Provider<RutinYarisKontrolcusu>((ref) {
  return RutinYarisKontrolcusu(ref);
});

/// Rutin içi ayarlanabilir süreli yarışları, canlı lideri ve bitişte kupa ödülünü yöneten kontrolcü.
class RutinYarisKontrolcusu {
  final Ref _ref;
  final Set<String> _islenenBitenYarislar = {};

  RutinYarisKontrolcusu(this._ref);

  FirestoreGrupServisi get _servis => _ref.read(firestoreGrupServisiSaglayici);

  /// Rutin içinde yeni bir yarış başlatır.
  Future<void> yarisBaslat({
    required String rutinId,
    required String baslik,
    required int gunSayisi,
    required int hedefPuan,
  }) async {
    final profil = _ref.read(aktifKullaniciProfiliSaglayici).value;
    final baslatanAdi = profil?.kullaniciAdi ?? 'Kullanıcı';

    await _servis.yarisBaslat(
      rutinId: rutinId,
      baslik: baslik,
      gunSayisi: gunSayisi,
      hedefPuan: hedefPuan,
      baslatanKullaniciAdi: baslatanAdi,
    );
  }

  /// Yarış süresi dolmuşsa şampiyonu ilan eder, +1 kupa verir ve yarışı sonlandırır.
  Future<void> yarisiKontrolEtVeBitir({
    required TopluRutinModeli rutin,
    required List<GrupUyesiModeli> uyeler,
  }) async {
    final yaris = rutin.aktifYaris;
    if (yaris == null || uyeler.isEmpty) return;

    final yarisId = yaris['id'] as String? ?? rutin.id;
    if (_islenenBitenYarislar.contains(yarisId)) return;
    if (!aktifYarisSuresiDolduMu(yaris)) return;

    _islenenBitenYarislar.add(yarisId);
    try {
      await _servis.yarisiTamamlaVeSampiyonIlanEt(
        rutinId: rutin.id,
        yarisVerisi: yaris,
        uyeler: uyeler,
      );
    } catch (_) {
      _islenenBitenYarislar.remove(yarisId);
    }
  }

  /// Aktif yarışın bitiş tarihinin geçip geçmediğini döner.
  static bool aktifYarisSuresiDolduMu(Map<String, dynamic>? yarisVerisi, [DateTime? referans]) {
    if (yarisVerisi == null) return false;
    if (yarisVerisi['tamamlandiMi'] == true) return false;
    final bitisStr = yarisVerisi['bitisTarihi'] as String?;
    if (bitisStr == null) return false;

    final bitis = DateTime.tryParse(bitisStr);
    if (bitis == null) return false;

    final simdi = referans ?? DateTime.now();
    return simdi.isAfter(bitis) || simdi.isAtSameMomentAs(bitis);
  }

  /// Aktif yarışta şu an önde giden lider üyeyi döner.
  static GrupUyesiModeli? canliLideriBul(List<GrupUyesiModeli> uyeler) {
    if (uyeler.isEmpty) return null;
    final sirali = List<GrupUyesiModeli>.from(uyeler)
      ..sort((a, b) {
        final yarisFark = b.yarisPuani.compareTo(a.yarisPuani);
        if (yarisFark != 0) return yarisFark;
        return b.toplamPuan.compareTo(a.toplamPuan);
      });
    return sirali.first;
  }

  /// Kalan süreyi insan dostu metin olarak hesaplar (Örn: "3 Gün 4 Saat Kaldı").
  static String kalanSureMetni(Map<String, dynamic>? yarisVerisi, [DateTime? referans]) {
    if (yarisVerisi == null) return '';
    final bitisStr = yarisVerisi['bitisTarihi'] as String?;
    if (bitisStr == null) return '';

    final bitis = DateTime.tryParse(bitisStr);
    if (bitis == null) return '';

    final simdi = referans ?? DateTime.now();
    final fark = bitis.difference(simdi);

    if (fark.isNegative) return 'Yarış Tamamlandı 🏁';

    final gun = fark.inDays;
    final saat = fark.inHours % 24;

    if (gun > 0) {
      return '$gun Gün $saat Saat Kaldı';
    } else {
      final dakika = fark.inMinutes % 60;
      return '$saat Saat $dakika Dk Kaldı';
    }
  }
}
