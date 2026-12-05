// lib/ozellikler/toplu_rutinler/sunum/kontrolculer/kanit_kamera_kontrolcusu.dart

import 'dart:typed_data';
import 'package:camera/camera.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../cekirdek/hatalar/merkezi_kaydedici.dart';
import '../../alan/grup_kanit_modeli.dart';
import '../../alan/kanit_jesti.dart';
import '../../alan/rutin_hareketi_modeli.dart';
import '../../alan/toplu_rutin_modeli.dart';
import '../../veri/firestore_grup_servisi.dart';
import '../../veri/gorsel_sikistirma_servisi.dart';
import '../../veri/supabase_depolama_servisi.dart';
import '../../veri/yapay_zeka_dogrulama_servisi.dart';
import 'kullanici_profil_kontrolcusu.dart';

enum KanitAsamasi {
  hazirlaniyor,
  hazir,
  fotografCekildi,
  yapayZekaInceliyor,
  bulutaYukleniyor,
  basarili,
  aiReddetti, // 3. Yol: Kullanıcı isterse tekrar çeker, isterse Sosyal Onay ile gönderir
  hata,
}

class KanitKameraDurumu {
  final KanitAsamasi asama;
  final KanitJesti? secilenJest;
  final bool kurtarmaJestiAktifMi;
  final bool onKameraAktifMi;
  final String? hataMesaji;
  final String? basariMesaji;
  final double? guvenSkoru;
  final Uint8List? sonCekilenBaytlar;
  final String? sonYuklenenUrl;

  const KanitKameraDurumu({
    this.asama = KanitAsamasi.hazirlaniyor,
    this.secilenJest,
    this.kurtarmaJestiAktifMi = false,
    this.onKameraAktifMi = true,
    this.hataMesaji,
    this.basariMesaji,
    this.guvenSkoru,
    this.sonCekilenBaytlar,
    this.sonYuklenenUrl,
  });

  KanitKameraDurumu kopyala({
    KanitAsamasi? asama,
    KanitJesti? secilenJest,
    bool? kurtarmaJestiAktifMi,
    bool? onKameraAktifMi,
    String? hataMesaji,
    String? basariMesaji,
    double? guvenSkoru,
    Uint8List? sonCekilenBaytlar,
    String? sonYuklenenUrl,
    bool temizleSonCekim = false,
  }) {
    return KanitKameraDurumu(
      asama: asama ?? this.asama,
      secilenJest: secilenJest ?? this.secilenJest,
      kurtarmaJestiAktifMi: kurtarmaJestiAktifMi ?? this.kurtarmaJestiAktifMi,
      onKameraAktifMi: onKameraAktifMi ?? this.onKameraAktifMi,
      hataMesaji: hataMesaji,
      basariMesaji: basariMesaji,
      guvenSkoru: guvenSkoru ?? this.guvenSkoru,
      sonCekilenBaytlar: temizleSonCekim ? null : (sonCekilenBaytlar ?? this.sonCekilenBaytlar),
      sonYuklenenUrl: temizleSonCekim ? null : (sonYuklenenUrl ?? this.sonYuklenenUrl),
    );
  }
}

final kanitKameraKontrolcusuSaglayici =
    NotifierProvider<KanitKameraKontrolcusu, KanitKameraDurumu>(
  KanitKameraKontrolcusu.new,
);

/// 50KB sıkıştırma, 3-Yol AI doğrulama, ön/arka kamera değişimi ve paralel bulut yükleme kontrolcüsü.
class KanitKameraKontrolcusu extends Notifier<KanitKameraDurumu> {
  CameraController? kameraKontrolcusu;
  List<CameraDescription> _kameralar = [];
  final YapayZekaDogrulamaServisi _aiServisi = YapayZekaDogrulamaServisi();
  final SupabaseDepolamaServisi _depolamaServisi = SupabaseDepolamaServisi();

  @override
  KanitKameraDurumu build() {
    ref.onDispose(() {
      kameraKontrolcusu?.dispose();
    });
    return const KanitKameraDurumu();
  }

  FirestoreGrupServisi get _grupServisi => ref.read(firestoreGrupServisiSaglayici);

  /// Kamerayı başlatır. Nesneli görevde varsayılan arka kamera, jest görevinde ön kamera açılır.
  Future<void> kameraVePozBaslat({bool onKameraTercih = true}) async {
    state = state.kopyala(
      asama: KanitAsamasi.hazirlaniyor,
      onKameraAktifMi: onKameraTercih,
      temizleSonCekim: true,
    );

    try {
      final secilenJest = JestHavuzu.rastgeleJestSec();
      _kameralar = await availableCameras();
      if (_kameralar.isEmpty) {
        state = state.kopyala(
          asama: KanitAsamasi.hata,
          hataMesaji: 'Cihazda kullanılabilir kamera bulunamadı.',
        );
        return;
      }

      await _kamerayiSecVeAc(onKameraTercih);

      state = state.kopyala(
        asama: KanitAsamasi.hazir,
        secilenJest: secilenJest,
        kurtarmaJestiAktifMi: false,
        onKameraAktifMi: onKameraTercih,
      );
    } catch (hata, yiginIzi) {
      MerkeziKaydedici.hataYaz('Kamera başlatma hatası', hata: hata, yiginIzi: yiginIzi);
      state = state.kopyala(
        asama: KanitAsamasi.hata,
        hataMesaji: 'Kamera açılamadı. Lütfen kamera izinlerini kontrol edin.',
      );
    }
  }

  Future<void> _kamerayiSecVeAc(bool onKamera) async {
    final hedefYon = onKamera ? CameraLensDirection.front : CameraLensDirection.back;
    final secilenKamera = _kameralar.firstWhere(
      (k) => k.lensDirection == hedefYon,
      orElse: () => _kameralar.first,
    );

    await kameraKontrolcusu?.dispose();
    kameraKontrolcusu = CameraController(
      secilenKamera,
      ResolutionPreset.medium,
      enableAudio: false,
    );
    await kameraKontrolcusu!.initialize();
  }

  /// Ön ve arka kamera arasında geçiş yapar.
  Future<void> kameraYonuDegistir() async {
    if (_kameralar.length < 2) return;
    final yeniYon = !state.onKameraAktifMi;
    state = state.kopyala(asama: KanitAsamasi.hazirlaniyor, onKameraAktifMi: yeniYon);
    try {
      await _kamerayiSecVeAc(yeniYon);
      state = state.kopyala(asama: KanitAsamasi.hazir, onKameraAktifMi: yeniYon);
    } catch (_) {
      state = state.kopyala(asama: KanitAsamasi.hazir);
    }
  }

  /// Kullanıcı "Nesne Yanımda Değil" butonuna bastığında canlı jest moduna ve ön kameraya geçer.
  Future<void> kurtarmaJestineGec() async {
    state = state.kopyala(
      kurtarmaJestiAktifMi: true,
      secilenJest: state.secilenJest ?? JestHavuzu.rastgeleJestSec(),
    );
    if (!state.onKameraAktifMi && _kameralar.length >= 2) {
      await kameraYonuDegistir();
    }
  }

  /// AI reddi sonrası kullanıcı tekrar çekmek isterse kamerayı hazır konuma döndürür.
  void tekrarCekimeHazirla() {
    state = state.kopyala(
      asama: KanitAsamasi.hazir,
      hataMesaji: null,
      temizleSonCekim: true,
    );
  }

  /// Fotoğrafı çeker, ~50KB sıkıştırır, paralel Gemini Flash + Supabase'e gönderir.
  Future<bool> fotografiCekVeDogrula({
    required TopluRutinModeli rutin,
    required RutinHareketiModeli hareket,
  }) async {
    if (kameraKontrolcusu == null || !kameraKontrolcusu!.value.isInitialized) {
      state = state.kopyala(
        asama: KanitAsamasi.hata,
        hataMesaji: 'Kamera henüz hazır değil.',
      );
      return false;
    }

    try {
      state = state.kopyala(asama: KanitAsamasi.fotografCekildi);
      final xFile = await kameraKontrolcusu!.takePicture();
      final hamBaytlar = await xFile.readAsBytes();
      final sikistirilmisBaytlar = await GorselSikistirmaServisi.fotografiSikistir(hamBaytlar);

      state = state.kopyala(
        asama: KanitAsamasi.yapayZekaInceliyor,
        sonCekilenBaytlar: sikistirilmisBaytlar,
      );

      final profil = ref.read(aktifKullaniciProfiliSaglayici).value;
      final kullaniciAdi = profil?.kullaniciAdi ?? 'Kullanıcı';
      final kullaniciId = await _grupServisi.mevcutKullaniciKimligiAl();

      final jest = state.secilenJest ?? JestHavuzu.rastgeleJestSec();
      final bool kurtarmaMi = state.kurtarmaJestiAktifMi;
      final bool nesneYoluMu = hareket.nesneGerektirirMi && !kurtarmaMi;
      final DogrulamaYolu yol = nesneYoluMu ? DogrulamaYolu.dogalNesne : DogrulamaYolu.canliJest;

      // Paralel çalışma: Gemini Flash + Supabase (Supabase hatası izole edilir, akışı çökertmez)
      final sonuclar = await Future.wait([
        _aiServisi.fotografiDenetle(
          fotoBaytlari: sikistirilmisBaytlar,
          rutinBasligi: rutin.baslik,
          gorevBasligi: hareket.baslik,
          yol: yol,
          beklenenNesne: nesneYoluMu ? hareket.beklenenNesneAdi : null,
          istenenJest: nesneYoluMu ? null : '${jest.emoji} ${jest.baslik}',
        ),
        _depolamaServisi
            .kanitFotografiYukle(
              fotoBaytlari: sikistirilmisBaytlar,
              grupId: rutin.id,
              kullaniciId: kullaniciId,
            )
            .catchError((_) => ''),
      ]);

      final aiSonucu = sonuclar[0] as YapayZekaDogrulamaSonucu;
      String fotoUrl = sonuclar[1] as String;
      if (fotoUrl.isEmpty) {
        fotoUrl = await GorselSikistirmaServisi.base64VeriUriUret(sikistirilmisBaytlar);
      }

      // Eğer AI reddettiyse kullanıcıyı kilitleme -> 3. Yol (Sosyal Onay) seçeneği sun!
      if (!aiSonucu.onaylandiMi && !aiSonucu.sosyalFallbackMi) {
        state = state.kopyala(
          asama: KanitAsamasi.aiReddetti,
          hataMesaji: aiSonucu.aciklama,
          sonCekilenBaytlar: sikistirilmisBaytlar,
          sonYuklenenUrl: fotoUrl,
        );
        return false;
      }

      await _kanitiKaydetVeTamamla(
        rutin: rutin,
        hareket: hareket,
        kullaniciId: kullaniciId,
        kullaniciAdi: kullaniciAdi,
        fotoUrl: fotoUrl,
        jest: jest,
        nesneYoluMu: nesneYoluMu,
        kurtarmaMi: kurtarmaMi,
        sosyalOnayMi: aiSonucu.sosyalFallbackMi,
        guvenSkoru: aiSonucu.guvenSkoru,
        aciklama: aiSonucu.aciklama,
      );

      return true;
    } catch (hata, yiginIzi) {
      MerkeziKaydedici.hataYaz('Kanıt doğrulama akışı hatası', hata: hata, yiginIzi: yiginIzi);
      state = state.kopyala(
        asama: KanitAsamasi.hata,
        hataMesaji: 'Fotoğraf işlenirken bir sorun oluştu. Lütfen tekrar deneyin.',
      );
      return false;
    }
  }

  /// 3. Yol: AI reddetse bile kullanıcının tek dokunuşla [Sosyal Onay] ile kanıtı göndermesini sağlar.
  Future<bool> sosyalOnayIleGonder({
    required TopluRutinModeli rutin,
    required RutinHareketiModeli hareket,
  }) async {
    try {
      state = state.kopyala(asama: KanitAsamasi.bulutaYukleniyor);

      final profil = ref.read(aktifKullaniciProfiliSaglayici).value;
      final kullaniciAdi = profil?.kullaniciAdi ?? 'Kullanıcı';
      final kullaniciId = await _grupServisi.mevcutKullaniciKimligiAl();
      final jest = state.secilenJest ?? JestHavuzu.rastgeleJestSec();

      String fotoUrl = state.sonYuklenenUrl ?? '';
      if (fotoUrl.isEmpty && state.sonCekilenBaytlar != null) {
        fotoUrl = await _depolamaServisi
            .kanitFotografiYukle(
              fotoBaytlari: state.sonCekilenBaytlar!,
              grupId: rutin.id,
              kullaniciId: kullaniciId,
            )
            .catchError((_) => '');
        if (fotoUrl.isEmpty) {
          fotoUrl = await GorselSikistirmaServisi.base64VeriUriUret(state.sonCekilenBaytlar!);
        }
      }

      await _kanitiKaydetVeTamamla(
        rutin: rutin,
        hareket: hareket,
        kullaniciId: kullaniciId,
        kullaniciAdi: kullaniciAdi,
        fotoUrl: fotoUrl,
        jest: jest,
        nesneYoluMu: hareket.nesneGerektirirMi && !state.kurtarmaJestiAktifMi,
        kurtarmaMi: state.kurtarmaJestiAktifMi,
        sosyalOnayMi: true,
        guvenSkoru: 0.85,
        aciklama: 'Sosyal onay ile grup değerlendirmesine sunuldu ✅',
      );
      return true;
    } catch (hata, yiginIzi) {
      MerkeziKaydedici.hataYaz('Sosyal onay gönderim hatası', hata: hata, yiginIzi: yiginIzi);
      state = state.kopyala(
        asama: KanitAsamasi.hata,
        hataMesaji: 'Gönderim sırasında hata oluştu.',
      );
      return false;
    }
  }

  Future<void> _kanitiKaydetVeTamamla({
    required TopluRutinModeli rutin,
    required RutinHareketiModeli hareket,
    required String kullaniciId,
    required String kullaniciAdi,
    required String fotoUrl,
    required KanitJesti jest,
    required bool nesneYoluMu,
    required bool kurtarmaMi,
    required bool sosyalOnayMi,
    required double guvenSkoru,
    required String aciklama,
  }) async {
    String damga;
    String kanitTuru;
    if (sosyalOnayMi) {
      damga = '👥 Sosyal Onay (${hareket.baslik})';
      kanitTuru = 'sosyal_fallback';
    } else if (kurtarmaMi) {
      damga = '🎯 ${jest.emoji} ${jest.baslik} [Jest İle Onaylandı]';
      kanitTuru = 'kurtarma_jesti';
    } else if (nesneYoluMu && hareket.beklenenNesneAdi != null) {
      damga = '🎯 ${hareket.beklenenNesneAdi} [Doğal Nesne Onaylı]';
      kanitTuru = 'nesne';
    } else {
      damga = '🎯 ${jest.emoji} ${jest.baslik} [Canlı Jest Onaylı]';
      kanitTuru = 'jest';
    }

    final kanitModeli = GrupKanitModeli(
      id: '',
      grupId: rutin.id,
      rutinId: rutin.id,
      rutinBasligi: '${rutin.baslik} - ${hareket.baslik}',
      kullaniciId: kullaniciId,
      kullaniciAdi: kullaniciAdi,
      fotoUrl: fotoUrl,
      istenenDinamikPoz: nesneYoluMu && hareket.beklenenNesneAdi != null
          ? '📦 ${hareket.beklenenNesneAdi}'
          : '${jest.emoji} ${jest.baslik}',
      kanitTuru: kanitTuru,
      kanitDamgasi: damga,
      aiOnaylandiMi: true,
      aiGuvenSkoru: guvenSkoru,
      aiGeriBildirimi: aciklama,
      tarih: DateTime.now(),
    );

    await _grupServisi.kanitKaydetVeSohbeteAt(
      kanit: kanitModeli,
      kazanilanPuan: hareket.puan,
    );

    await _grupServisi.hareketTamamla(
      rutinId: rutin.id,
      hareketId: hareket.id,
      kazanilanPuan: hareket.puan,
      kullaniciAdi: kullaniciAdi,
    );

    state = state.kopyala(
      asama: KanitAsamasi.basarili,
      basariMesaji: aciklama,
      guvenSkoru: guvenSkoru,
      temizleSonCekim: true,
    );
  }
}
