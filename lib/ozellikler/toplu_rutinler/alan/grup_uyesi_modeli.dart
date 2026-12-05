// lib/ozellikler/toplu_rutinler/alan/grup_uyesi_modeli.dart

/// Grup veya rutin içerisindeki bir katılımcıyı ve başarı istatistiklerini temsil eden model.
class GrupUyesiModeli {
  final String id;
  final String kullaniciId;
  final String gorunenAd;
  final String? profilResmiUrl;
  final String rol; // 'kurucu', 'yonetici' veya 'uye'
  final int toplamPuan;
  final int yarisPuani; // Aktif süreli yarış puanı
  final int kupaSayisi; // Bu rutinde kazandığı yarış kupası sayısı
  final int mevcutSeri;
  final int enUzunSeri;
  final int tamamlananGorevSayisi;
  final int tamamlananGunSayisi;
  final String? sonAktifGun; // YYYY-MM-DD
  final List<String> haftalikTamamlananGunler; // Son günlerde tamamlanan YYYY-MM-DD listesi
  final DateTime katilmaTarihi;

  const GrupUyesiModeli({
    required this.id,
    required this.kullaniciId,
    required this.gorunenAd,
    this.profilResmiUrl,
    this.rol = 'uye',
    this.toplamPuan = 0,
    this.yarisPuani = 0,
    this.kupaSayisi = 0,
    this.mevcutSeri = 0,
    this.enUzunSeri = 0,
    this.tamamlananGorevSayisi = 0,
    this.tamamlananGunSayisi = 0,
    this.sonAktifGun,
    this.haftalikTamamlananGunler = const [],
    required this.katilmaTarihi,
  });

  /// Firestore belgesini veya harita (Map) verisini modele dönüştürür.
  factory GrupUyesiModeli.haritadanUret(Map<String, dynamic> harita, String id) {
    final gorevSayisi = (harita['tamamlananGorevSayisi'] as num?)?.toInt() ?? 0;
    return GrupUyesiModeli(
      id: id,
      kullaniciId: harita['kullaniciId'] as String? ?? '',
      gorunenAd: harita['gorunenAd'] as String? ?? harita['kullaniciAdi'] as String? ?? 'Katılımcı',
      profilResmiUrl: harita['profilResmiUrl'] as String?,
      rol: harita['rol'] as String? ?? 'uye',
      toplamPuan: (harita['toplamPuan'] as num?)?.toInt() ?? 0,
      yarisPuani: (harita['yarisPuani'] as num?)?.toInt() ?? 0,
      kupaSayisi: (harita['kupaSayisi'] as num?)?.toInt() ?? 0,
      mevcutSeri: (harita['mevcutSeri'] as num?)?.toInt() ?? 0,
      enUzunSeri: (harita['enUzunSeri'] as num?)?.toInt() ?? 0,
      tamamlananGorevSayisi: gorevSayisi,
      tamamlananGunSayisi: (harita['tamamlananGunSayisi'] as num?)?.toInt() ?? 0,
      sonAktifGun: harita['sonAktifGun'] as String?,
      haftalikTamamlananGunler: List<String>.from(
        harita['haftalikTamamlananGunler'] as List? ?? [],
      ),
      katilmaTarihi: harita['katilmaTarihi'] != null
          ? DateTime.tryParse(harita['katilmaTarihi'].toString()) ?? DateTime.now()
          : DateTime.now(),
    );
  }

  /// Modeli Firestore'a kaydetmek üzere haritaya (Map) dönüştürür.
  Map<String, dynamic> haritayaDonustur() {
    return {
      'kullaniciId': kullaniciId,
      'gorunenAd': gorunenAd,
      'kullaniciAdi': gorunenAd,
      'profilResmiUrl': profilResmiUrl,
      'rol': rol,
      'toplamPuan': toplamPuan,
      'yarisPuani': yarisPuani,
      'kupaSayisi': kupaSayisi,
      'mevcutSeri': mevcutSeri,
      'enUzunSeri': enUzunSeri,
      'tamamlananGorevSayisi': tamamlananGorevSayisi,
      'tamamlananGunSayisi': tamamlananGunSayisi,
      'sonAktifGun': sonAktifGun,
      'haftalikTamamlananGunler': haftalikTamamlananGunler,
      'katilmaTarihi': katilmaTarihi.toIso8601String(),
    };
  }

  GrupUyesiModeli kopyala({
    String? gorunenAd,
    String? profilResmiUrl,
    String? rol,
    int? toplamPuan,
    int? yarisPuani,
    int? kupaSayisi,
    int? mevcutSeri,
    int? enUzunSeri,
    int? tamamlananGorevSayisi,
    int? tamamlananGunSayisi,
    String? sonAktifGun,
    List<String>? haftalikTamamlananGunler,
  }) {
    return GrupUyesiModeli(
      id: id,
      kullaniciId: kullaniciId,
      gorunenAd: gorunenAd ?? this.gorunenAd,
      profilResmiUrl: profilResmiUrl ?? this.profilResmiUrl,
      rol: rol ?? this.rol,
      toplamPuan: toplamPuan ?? this.toplamPuan,
      yarisPuani: yarisPuani ?? this.yarisPuani,
      kupaSayisi: kupaSayisi ?? this.kupaSayisi,
      mevcutSeri: mevcutSeri ?? this.mevcutSeri,
      enUzunSeri: enUzunSeri ?? this.enUzunSeri,
      tamamlananGorevSayisi: tamamlananGorevSayisi ?? this.tamamlananGorevSayisi,
      tamamlananGunSayisi: tamamlananGunSayisi ?? this.tamamlananGunSayisi,
      sonAktifGun: sonAktifGun ?? this.sonAktifGun,
      haftalikTamamlananGunler: haftalikTamamlananGunler ?? this.haftalikTamamlananGunler,
      katilmaTarihi: katilmaTarihi,
    );
  }
}
