// lib/cekirdek/bildirim_sistemi/alan/bildirim_olayi_modeli.dart

/// Sistemdeki tüm sosyal ve seri bildirimlerinin türlerini tanımlar.
enum BildirimTuru {
  sohbetMesaji,
  kanitPaylasimi,
  tepki,
  yarisDuyurusu,
  seriUyarisi;

  static BildirimTuru metindenCoz(String? deger) {
    return BildirimTuru.values.firstWhere(
      (t) => t.name == deger,
      orElse: () => BildirimTuru.sohbetMesaji,
    );
  }
}

/// Uygulama içi bildirim kutusu ve push veri yükü için ortak olay modeli.
class BildirimOlayi {
  final String id;
  final BildirimTuru tur;
  final String rutinId;
  final String rutinAdi;
  final String gonderenId;
  final String gonderenAdi;
  final String baslik;
  final String icerik;
  final String hedefSekme; // 'gorevler', 'kanitlar', 'sohbet', 'liderlik'
  final DateTime tarih;
  final bool okunduMu;

  const BildirimOlayi({
    required this.id,
    required this.tur,
    required this.rutinId,
    required this.rutinAdi,
    required this.gonderenId,
    required this.gonderenAdi,
    required this.baslik,
    required this.icerik,
    this.hedefSekme = 'sohbet',
    required this.tarih,
    this.okunduMu = false,
  });

  factory BildirimOlayi.haritadanUret(Map<String, dynamic> harita, String id) {
    return BildirimOlayi(
      id: id,
      tur: BildirimTuru.metindenCoz(harita['tur']?.toString()),
      rutinId: harita['rutinId']?.toString() ?? '',
      rutinAdi: harita['rutinAdi']?.toString() ?? 'Toplu Rutin',
      gonderenId: harita['gonderenId']?.toString() ?? '',
      gonderenAdi: harita['gonderenAdi']?.toString() ?? 'Üye',
      baslik: harita['baslik']?.toString() ?? '',
      icerik: harita['icerik']?.toString() ?? '',
      hedefSekme: harita['hedefSekme']?.toString() ?? 'sohbet',
      tarih: DateTime.tryParse(harita['tarih']?.toString() ?? '') ?? DateTime.now(),
      okunduMu: harita['okunduMu'] as bool? ?? false,
    );
  }

  Map<String, dynamic> haritayaDonustur() {
    return {
      'tur': tur.name,
      'rutinId': rutinId,
      'rutinAdi': rutinAdi,
      'gonderenId': gonderenId,
      'gonderenAdi': gonderenAdi,
      'baslik': baslik,
      'icerik': icerik,
      'hedefSekme': hedefSekme,
      'tarih': tarih.toIso8601String(),
      'okunduMu': okunduMu,
    };
  }
}
