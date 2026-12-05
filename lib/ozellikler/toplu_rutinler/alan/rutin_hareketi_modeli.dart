// lib/ozellikler/toplu_rutinler/alan/rutin_hareketi_modeli.dart

/// Rutin içindeki her bir alt egzersiz veya alışkanlık görevini temsil eden model.
class RutinHareketiModeli {
  final String id;
  final String baslik; // Örn: "20 Derin Squat", "Diş Fırçalama"
  final String tur; // 'sureli', 'tekrarli', 'kontrol'
  final int? hedefDeger; // 45 sn veya 20 tekrar
  final int puan; // 10, 20, 25 puan
  final bool nesneGerektirirMi; // Diş fırçası, su bardağı vb.
  final String? beklenenNesneAdi; // "Diş Fırçası", "Su Bardağı", "Kitap"
  final bool kanitZorunluMu; // true -> kamera açılır, false -> hızlı tik
  final List<String> bugunTamamlayanUyeIdleri;
  final String? sonTamamlanmaTarihi; // YYYY-MM-DD formatında tarih
  final int siraIndeksi;

  const RutinHareketiModeli({
    required this.id,
    required this.baslik,
    this.tur = 'kontrol',
    this.hedefDeger,
    this.puan = 15,
    this.nesneGerektirirMi = false,
    this.beklenenNesneAdi,
    this.kanitZorunluMu = true,
    this.bugunTamamlayanUyeIdleri = const [],
    this.sonTamamlanmaTarihi,
    this.siraIndeksi = 0,
  });

  /// Verilen tarihi YYYY-MM-DD biçiminde metne çevirir.
  static String tarihAnahtari([DateTime? tarih]) {
    final t = tarih ?? DateTime.now();
    final yil = t.year.toString().padLeft(4, '0');
    final ay = t.month.toString().padLeft(2, '0');
    final gun = t.day.toString().padLeft(2, '0');
    return '$yil-$ay-$gun';
  }

  /// Referans günde (varsayılan bugün) hareketi tamamlayan üye ID listesini döner.
  /// Eğer sonTamamlanmaTarihi bugüne eşit değilse ertesi gün otomatik boş döner.
  List<String> bugunTamamlayanlar([DateTime? referansTarih]) {
    final bugun = tarihAnahtari(referansTarih);
    if (sonTamamlanmaTarihi != null && sonTamamlanmaTarihi != bugun) {
      return const [];
    }
    return bugunTamamlayanUyeIdleri;
  }

  /// Belirtilen kullanıcının bu hareketi bugün tamamlayıp tamamlamadığını kontrol eder.
  bool bugunTamamlandiMi(String kullaniciId, [DateTime? referansTarih]) {
    if (kullaniciId.isEmpty) return false;
    return bugunTamamlayanlar(referansTarih).contains(kullaniciId);
  }

  factory RutinHareketiModeli.haritadan(Map<String, dynamic> harita) {
    return RutinHareketiModeli(
      id: harita['id'] as String? ?? '',
      baslik: harita['baslik'] as String? ?? '',
      tur: harita['tur'] as String? ?? 'kontrol',
      hedefDeger: (harita['hedefDeger'] as num?)?.toInt(),
      puan: (harita['puan'] as num?)?.toInt() ?? 15,
      nesneGerektirirMi: harita['nesneGerektirirMi'] as bool? ?? false,
      beklenenNesneAdi: harita['beklenenNesneAdi'] as String?,
      kanitZorunluMu: harita['kanitZorunluMu'] as bool? ?? true,
      bugunTamamlayanUyeIdleri: List<String>.from(
        harita['bugunTamamlayanUyeIdleri'] as List? ?? [],
      ),
      sonTamamlanmaTarihi: harita['sonTamamlanmaTarihi'] as String?,
      siraIndeksi: (harita['siraIndeksi'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> haritaya() {
    return {
      'id': id,
      'baslik': baslik,
      'tur': tur,
      'hedefDeger': hedefDeger,
      'puan': puan,
      'nesneGerektirirMi': nesneGerektirirMi,
      'beklenenNesneAdi': beklenenNesneAdi,
      'kanitZorunluMu': kanitZorunluMu,
      'bugunTamamlayanUyeIdleri': bugunTamamlayanUyeIdleri,
      'sonTamamlanmaTarihi': sonTamamlanmaTarihi,
      'siraIndeksi': siraIndeksi,
    };
  }

  RutinHareketiModeli kopyala({
    String? baslik,
    String? tur,
    int? hedefDeger,
    bool sifirlaHedefDeger = false,
    int? puan,
    bool? nesneGerektirirMi,
    String? beklenenNesneAdi,
    bool sifirlaBeklenenNesne = false,
    bool? kanitZorunluMu,
    List<String>? bugunTamamlayanUyeIdleri,
    String? sonTamamlanmaTarihi,
    int? siraIndeksi,
  }) {
    return RutinHareketiModeli(
      id: id,
      baslik: baslik ?? this.baslik,
      tur: tur ?? this.tur,
      hedefDeger: sifirlaHedefDeger ? null : (hedefDeger ?? this.hedefDeger),
      puan: puan ?? this.puan,
      nesneGerektirirMi: nesneGerektirirMi ?? this.nesneGerektirirMi,
      beklenenNesneAdi: sifirlaBeklenenNesne ? null : (beklenenNesneAdi ?? this.beklenenNesneAdi),
      kanitZorunluMu: kanitZorunluMu ?? this.kanitZorunluMu,
      bugunTamamlayanUyeIdleri: bugunTamamlayanUyeIdleri ?? this.bugunTamamlayanUyeIdleri,
      sonTamamlanmaTarihi: sonTamamlanmaTarihi ?? this.sonTamamlanmaTarihi,
      siraIndeksi: siraIndeksi ?? this.siraIndeksi,
    );
  }
}
