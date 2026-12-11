// lib/cekirdek/bildirim_sistemi/alan/bildirim_tercihi_modeli.dart

import 'bildirim_olayi_modeli.dart';

/// Kullanıcının kanal, gece sessizliği ve rutin bazlı bildirim tercihlerini tutar.
class BildirimTercihiModeli {
  final bool kanalSohbetAcik;
  final bool kanalKanitAcik;
  final bool kanalYarisAcik;
  final bool kanalSeriAcik;
  final bool geceSessizligiAcik;
  final int geceBaslangicSaati; // Varsayılan: 22
  final int geceBitisSaati; // Varsayılan: 8
  final Map<String, String> sessizRutinler; // rutinId -> ISO bitiş tarihi veya 'suresiz'

  const BildirimTercihiModeli({
    this.kanalSohbetAcik = true,
    this.kanalKanitAcik = true,
    this.kanalYarisAcik = true,
    this.kanalSeriAcik = true,
    this.geceSessizligiAcik = true,
    this.geceBaslangicSaati = 22,
    this.geceBitisSaati = 8,
    this.sessizRutinler = const {},
  });

  factory BildirimTercihiModeli.haritadanUret(Map<String, dynamic>? harita) {
    if (harita == null) return const BildirimTercihiModeli();
    final rawSessiz = harita['sessizRutinler'];
    final Map<String, String> sessizHarita = {};
    if (rawSessiz is Map) {
      rawSessiz.forEach((k, v) {
        if (v != null) sessizHarita[k.toString()] = v.toString();
      });
    }
    return BildirimTercihiModeli(
      kanalSohbetAcik: harita['kanalSohbetAcik'] as bool? ?? true,
      kanalKanitAcik: harita['kanalKanitAcik'] as bool? ?? true,
      kanalYarisAcik: harita['kanalYarisAcik'] as bool? ?? true,
      kanalSeriAcik: harita['kanalSeriAcik'] as bool? ?? true,
      geceSessizligiAcik: harita['geceSessizligiAcik'] as bool? ?? true,
      geceBaslangicSaati: (harita['geceBaslangicSaati'] as num?)?.toInt() ?? 22,
      geceBitisSaati: (harita['geceBitisSaati'] as num?)?.toInt() ?? 8,
      sessizRutinler: sessizHarita,
    );
  }

  Map<String, dynamic> haritayaDonustur() {
    return {
      'kanalSohbetAcik': kanalSohbetAcik,
      'kanalKanitAcik': kanalKanitAcik,
      'kanalYarisAcik': kanalYarisAcik,
      'kanalSeriAcik': kanalSeriAcik,
      'geceSessizligiAcik': geceSessizligiAcik,
      'geceBaslangicSaati': geceBaslangicSaati,
      'geceBitisSaati': geceBitisSaati,
      'sessizRutinler': sessizRutinler,
    };
  }

  BildirimTercihiModeli kopyala({
    bool? kanalSohbetAcik,
    bool? kanalKanitAcik,
    bool? kanalYarisAcik,
    bool? kanalSeriAcik,
    bool? geceSessizligiAcik,
    int? geceBaslangicSaati,
    int? geceBitisSaati,
    Map<String, String>? sessizRutinler,
  }) {
    return BildirimTercihiModeli(
      kanalSohbetAcik: kanalSohbetAcik ?? this.kanalSohbetAcik,
      kanalKanitAcik: kanalKanitAcik ?? this.kanalKanitAcik,
      kanalYarisAcik: kanalYarisAcik ?? this.kanalYarisAcik,
      kanalSeriAcik: kanalSeriAcik ?? this.kanalSeriAcik,
      geceSessizligiAcik: geceSessizligiAcik ?? this.geceSessizligiAcik,
      geceBaslangicSaati: geceBaslangicSaati ?? this.geceBaslangicSaati,
      geceBitisSaati: geceBitisSaati ?? this.geceBitisSaati,
      sessizRutinler: sessizRutinler ?? this.sessizRutinler,
    );
  }

  bool kanalAcikMi(BildirimTuru tur) {
    return switch (tur) {
      BildirimTuru.sohbetMesaji => kanalSohbetAcik,
      BildirimTuru.kanitPaylasimi || BildirimTuru.tepki => kanalKanitAcik,
      BildirimTuru.yarisDuyurusu => kanalYarisAcik,
      BildirimTuru.seriUyarisi => kanalSeriAcik,
    };
  }

  bool geceSessizligindeMi([DateTime? zaman]) {
    if (!geceSessizligiAcik) return false;
    final saat = (zaman ?? DateTime.now()).hour;
    if (geceBaslangicSaati > geceBitisSaati) {
      return saat >= geceBaslangicSaati || saat < geceBitisSaati;
    }
    return saat >= geceBaslangicSaati && saat < geceBitisSaati;
  }

  (bool sessizdeMi, String aciklama) rutinSessizDurumu(String rutinId, [DateTime? simdi]) {
    final kayit = sessizRutinler[rutinId];
    if (kayit == null) return (false, 'Açık (Tüm bildirimler iletiliyor)');
    if (kayit == 'suresiz') return (true, 'Sessizde (Her zaman)');

    final bitis = DateTime.tryParse(kayit);
    final referans = simdi ?? DateTime.now();
    if (bitis == null || referans.isAfter(bitis)) {
      return (false, 'Açık (Tüm bildirimler iletiliyor)');
    }

    final fark = bitis.difference(referans);
    if (fark.inHours < 24) {
      final s = bitis.hour.toString().padLeft(2, '0');
      final d = bitis.minute.toString().padLeft(2, '0');
      return (true, 'Sessizde (Bugün $s:$d)');
    }
    final g = bitis.day.toString().padLeft(2, '0');
    final a = bitis.month.toString().padLeft(2, '0');
    return (true, 'Sessizde ($g.$a tarihine kadar)');
  }
}
