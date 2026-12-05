// lib/ozellikler/toplu_rutinler/sunum/kontrolculer/bildirim_koordinatoru.dart

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../alan/grup_mesaj_modeli.dart';
import '../../alan/toplu_rutin_modeli.dart';
import '../../veri/rutin_bildirim_ayarlari_servisi.dart';
import '../../veri/yerel_bildirim_servisi.dart';

final bildirimKoordinatoruSaglayici = Provider<BildirimKoordinatoru>((ref) {
  return BildirimKoordinatoru(ref);
});

/// Yerel hatırlatıcılar (08:30 / 20:30) ile sosyal grup bildirimlerini
/// sessize alma ve gece sessizliği (22:00-08:00) kurallarına göre koordine eder.
class BildirimKoordinatoru {
  final Ref _ref;
  final Map<String, DateTime> _sonGorulenMesajTarihi = {};
  bool _hatirlaticilarKuruldu = false;

  BildirimKoordinatoru(this._ref);

  YerelBildirimServisi get _yerelServis => _ref.read(yerelBildirimServisiSaglayici);
  RutinBildirimAyarlariServisi get _ayarServisi => _ref.read(rutinBildirimAyarlariServisiSaglayici);

  /// Kullanıcının aktif rutinlerine göre 08:30 sabah ve 20:30 akşam seri bildirimlerini senkronize eder.
  Future<void> gunlukHatirlaticilariSenkronizeEt({
    required List<TopluRutinModeli> rutinler,
    required String kullaniciId,
  }) async {
    if (rutinler.isEmpty) return;

    if (!_hatirlaticilarKuruldu) {
      _hatirlaticilarKuruldu = true;
      await _yerelServis.gunlukHatirlaticilariKur(rutinAdi: rutinler.first.baslik);
    }

    // Tüm rutinlerde bugünkü görevlerin %75+ tamamlanıp tamamlanmadığını kontrol et
    bool bekleyenRutinVarMi = false;
    for (final r in rutinler) {
      if (r.hareketler.isEmpty) continue;
      int yapilan = 0;
      for (final h in r.hareketler) {
        if (h.bugunTamamlandiMi(kullaniciId)) yapilan++;
      }
      if (yapilan / r.hareketler.length < 0.75) {
        bekleyenRutinVarMi = true;
        break;
      }
    }

    if (!bekleyenRutinVarMi) {
      await _yerelServis.aksamSeriUyarisiIptalEt();
    }
  }

  /// Yeni gelen mesaj, kanıt veya yarış duyurusunda sessiz/gece filtresini kontrol edip bildirim basar.
  Future<void> yeniOlayBildirimiKontrolEt({
    required TopluRutinModeli rutin,
    required List<GrupMesajModeli> mesajlar,
    required String mevcutKullaniciId,
  }) async {
    if (mesajlar.isEmpty) return;
    final sonMesaj = mesajlar.last;

    // İlk yüklemede geçmiş mesajlar için bildirim basma, sadece zaman damgasını kaydet
    final oncekiZaman = _sonGorulenMesajTarihi[rutin.id];
    if (oncekiZaman == null) {
      _sonGorulenMesajTarihi[rutin.id] = sonMesaj.tarih;
      return;
    }

    if (!sonMesaj.tarih.isAfter(oncekiZaman)) return;
    _sonGorulenMesajTarihi[rutin.id] = sonMesaj.tarih;

    // Kendi mesajımız için bildirim gösterme
    if (sonMesaj.gonderenId == mevcutKullaniciId) return;

    // 1. Gece sessizliği kontrolü (22:00 - 08:00)
    if (YerelBildirimServisi.geceSessizligindeMi()) return;

    // 2. Rutin bazlı sessize alma kontrolü
    final (sessizdeMi, _) = await _ayarServisi.sessizDurumunuGetir(rutin.id);
    if (sessizdeMi) return;

    // Aynı rutinin bildirimleri tek ID'de toplanır (spam yapmaz)
    final bildirimId = rutin.id.hashCode.abs() % 100000;
    String baslik = rutin.baslik;
    String icerik = '@${sonMesaj.gonderenAdi}: ${sonMesaj.metin}';

    if (sonMesaj.tur == 'kanit_karti') {
      baslik = '📸 ${rutin.baslik}';
      icerik = '@${sonMesaj.gonderenAdi} kanıt yükledi! İlk alevi sen yak 🔥';
    } else if (sonMesaj.tur == 'kupa_duyurusu' || sonMesaj.tur == 'yaris_duyurusu') {
      baslik = '🏆 ${rutin.baslik}';
      icerik = sonMesaj.metin;
    }

    await _yerelServis.anlikBildirimGoster(
      id: bildirimId,
      baslik: baslik,
      icerik: icerik,
      payload: rutin.id,
    );
  }
}
