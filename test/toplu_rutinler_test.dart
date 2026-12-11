// test/toplu_rutinler_test.dart

import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:gunluk_egzersiz/cekirdek/bildirim_sistemi/alan/bildirim_olayi_modeli.dart';
import 'package:gunluk_egzersiz/cekirdek/bildirim_sistemi/alan/bildirim_tercihi_modeli.dart';
import 'package:gunluk_egzersiz/cekirdek/bildirim_sistemi/veri/bildirim_motoru.dart';
import 'package:gunluk_egzersiz/cekirdek/bildirim_sistemi/veri/eski_bildirim_temizleyici.dart';
import 'package:gunluk_egzersiz/ozellikler/toplu_rutinler/alan/kanit_jesti.dart';
import 'package:gunluk_egzersiz/ozellikler/toplu_rutinler/alan/kullanici_profili_modeli.dart';
import 'package:gunluk_egzersiz/ozellikler/toplu_rutinler/alan/rutin_hareketi_modeli.dart';
import 'package:gunluk_egzersiz/ozellikler/toplu_rutinler/alan/toplu_rutin_modeli.dart';
import 'package:gunluk_egzersiz/ozellikler/toplu_rutinler/alan/grup_mesaj_modeli.dart';
import 'package:gunluk_egzersiz/ozellikler/toplu_rutinler/alan/grup_uyesi_modeli.dart';
import 'package:gunluk_egzersiz/ozellikler/toplu_rutinler/veri/gorsel_sikistirma_servisi.dart';
import 'package:gunluk_egzersiz/ozellikler/toplu_rutinler/sunum/kontrolculer/rutin_yaris_kontrolcusu.dart';

void main() {
  group('Toplu Rutinler V2 Alan Modelleri Testleri', () {
    test('JestHavuzu rastgele geçerli bir jest dönmelidir', () {
      final jest = JestHavuzu.rastgeleJestSec();
      expect(jest.id.isNotEmpty, true);
      expect(jest.emoji.isNotEmpty, true);
      expect(jest.talimat.isNotEmpty, true);
      expect(JestHavuzu.jestler.contains(jest), true);
    });

    test('KullaniciProfiliModeli doğru serileştirilip geri çözülmelidir', () {
      final profil = KullaniciProfiliModeli(
        kullaniciId: 'test_uid_123',
        kullaniciAdi: 'zeynep',
        kazanilanKupaSayisi: 3,
        kayitTarihi: DateTime(2026, 11, 20),
      );

      final harita = profil.haritaya();
      expect(harita['kullaniciAdi'], 'zeynep');
      expect(harita['kazanilanKupaSayisi'], 3);

      final cozulmus = KullaniciProfiliModeli.haritadan(harita, 'test_uid_123');
      expect(cozulmus.kullaniciId, 'test_uid_123');
      expect(cozulmus.kullaniciAdi, 'zeynep');
      expect(cozulmus.kazanilanKupaSayisi, 3);
    });

    test('TopluRutinModeli açılışından beri geçen gün ve hareketleri doğru yönetmelidir', () {
      final acilis = DateTime.now().subtract(const Duration(days: 9));
      const hareket = RutinHareketiModeli(
        id: 'h1',
        baslik: '20 Squat',
        tur: 'tekrarli',
        hedefDeger: 20,
        puan: 20,
        nesneGerektirirMi: false,
      );

      final rutin = TopluRutinModeli(
        id: 'rutin_1',
        baslik: 'Sabah Canlanma',
        davetKodu: 'SNAV26',
        kurucuKullaniciId: 'uid_1',
        hareketler: [hareket],
        olusturulmaTarihi: acilis,
      );

      expect(rutin.acilisindanBeriGecenGun >= 10, true);
      expect(rutin.hareketler.length, 1);
      expect(rutin.hareketler.first.baslik, '20 Squat');
    });

    test('GrupMesajModeli WhatsApp tik durumlarını ve pin durumunu korumalıdır', () {
      final mesaj = GrupMesajModeli(
        id: 'm1',
        grupId: 'r1',
        gonderenId: 'u1',
        gonderenAdi: 'Mustafa',
        tur: 'metin',
        metin: 'Bugün harikaydık!',
        tarih: DateTime.now(),
        durum: MesajGonderimDurumu.iletildi,
        sabitlendiMi: true,
      );

      final harita = mesaj.haritaya();
      expect(harita['durum'], 'iletildi');
      expect(harita['sabitlendiMi'], true);

      final cozulmus = GrupMesajModeli.haritadan(harita, 'm1');
      expect(cozulmus.durum, MesajGonderimDurumu.iletildi);
      expect(cozulmus.sabitlendiMi, true);
    });

    test('RutinHareketiModeli tarih değiştiğinde bugunTamamlayanlar listesini sıfırlamalıdır', () {
      final dun = DateTime(2026, 12, 4);
      final bugun = DateTime(2026, 12, 5);
      final hareket = RutinHareketiModeli(
        id: 'h1',
        baslik: '15 Şınav',
        bugunTamamlayanUyeIdleri: const ['u1', 'u2'],
        sonTamamlanmaTarihi: RutinHareketiModeli.tarihAnahtari(dun),
      );

      expect(hareket.bugunTamamlandiMi('u1', dun), true);
      expect(hareket.bugunTamamlandiMi('u1', bugun), false);
      expect(hareket.bugunTamamlayanlar(bugun), isEmpty);
    });

    test('TopluRutinModeli ortakTamamlanmaYuzdesi doğru hesaplamalıdır', () {
      final bugun = DateTime(2026, 12, 5);
      final bugunStr = RutinHareketiModeli.tarihAnahtari(bugun);
      final rutin = TopluRutinModeli(
        id: 'r1',
        baslik: 'Aile Sabahı',
        davetKodu: 'TEST11',
        kurucuKullaniciId: 'u1',
        uyeIdleri: const ['u1', 'u2'],
        hareketler: [
          RutinHareketiModeli(
            id: 'h1',
            baslik: 'Su',
            bugunTamamlayanUyeIdleri: const ['u1', 'u2'],
            sonTamamlanmaTarihi: bugunStr,
          ),
          RutinHareketiModeli(
            id: 'h2',
            baslik: 'Squat',
            bugunTamamlayanUyeIdleri: const ['u1'],
            sonTamamlanmaTarihi: bugunStr,
          ),
        ],
        olusturulmaTarihi: bugun,
      );

      // 2 üye x 2 hareket = 4 olası tamamlama, 3 tamamlanmış -> %75
      expect(rutin.ortakTamamlanmaYuzdesi(bugun), 75);
    });

    test('RutinYarisKontrolcusu canlı lideri ve süresi biten yarışı doğru tespit etmelidir', () {
      final uyeler = [
        GrupUyesiModeli(id: 'u1', kullaniciId: 'u1', gorunenAd: 'ahmet', yarisPuani: 40, katilmaTarihi: DateTime(2026)),
        GrupUyesiModeli(id: 'u2', kullaniciId: 'u2', gorunenAd: 'mustafa', yarisPuani: 120, katilmaTarihi: DateTime(2026)),
      ];

      final lider = RutinYarisKontrolcusu.canliLideriBul(uyeler);
      expect(lider?.gorunenAd, 'mustafa');

      final bitenYaris = {
        'bitisTarihi': DateTime(2026, 12, 1).toIso8601String(),
        'tamamlandiMi': false,
      };
      expect(RutinYarisKontrolcusu.aktifYarisSuresiDolduMu(bitenYaris, DateTime(2026, 12, 5)), true);
    });

    test('GorselSikistirmaServisi büyük görseli 512px genişliğe ve düşük boyuta sıkıştırmalıdır', () async {
      final buyukResim = img.Image(width: 1600, height: 1200);
      img.fill(buyukResim, color: img.ColorRgb8(40, 180, 120));
      final hamBaytlar = Uint8List.fromList(img.encodeJpg(buyukResim, quality: 95));

      final sikistirilmis = await GorselSikistirmaServisi.fotografiSikistir(hamBaytlar);
      final cozulmus = img.decodeImage(sikistirilmis);

      expect(cozulmus, isNotNull);
      expect(cozulmus!.width, 512);
      expect(sikistirilmis.length < hamBaytlar.length, true);

      final veriUri = await GorselSikistirmaServisi.base64VeriUriUret(hamBaytlar);
      expect(veriUri.startsWith('data:image/jpeg;base64,'), true);
    });

    test('BildirimTercihiModeli kanal, gece sessizliği ve rutin sessizliğini doğru filtrelemelidir', () {
      final tercih = BildirimTercihiModeli(
        kanalSohbetAcik: true,
        kanalYarisAcik: false,
        geceSessizligiAcik: true,
        sessizRutinler: {
          'r_suresiz': 'suresiz',
          'r_sureli': DateTime(2026, 12, 10, 18, 0).toIso8601String(),
        },
      );

      // Gece 23:30 sessiz
      expect(
        BildirimMotoru.shouldNotify(
          tercih: tercih,
          tur: BildirimTuru.sohbetMesaji,
          rutinId: 'r_normal',
          zaman: DateTime(2026, 12, 10, 23, 30),
        ),
        false,
      );

      // Gündüz 14:00 normal rutin açık, kapalı kanal (yarış) kapalı
      expect(
        BildirimMotoru.shouldNotify(
          tercih: tercih,
          tur: BildirimTuru.sohbetMesaji,
          rutinId: 'r_normal',
          zaman: DateTime(2026, 12, 10, 14, 0),
        ),
        true,
      );
      expect(
        BildirimMotoru.shouldNotify(
          tercih: tercih,
          tur: BildirimTuru.yarisDuyurusu,
          rutinId: 'r_normal',
          zaman: DateTime(2026, 12, 10, 14, 0),
        ),
        false,
      );

      // Süresiz ve süreli sessiz rutinler kapalı
      expect(
        BildirimMotoru.shouldNotify(
          tercih: tercih,
          tur: BildirimTuru.sohbetMesaji,
          rutinId: 'r_suresiz',
          zaman: DateTime(2026, 12, 10, 14, 0),
        ),
        false,
      );
      expect(
        BildirimMotoru.shouldNotify(
          tercih: tercih,
          tur: BildirimTuru.sohbetMesaji,
          rutinId: 'r_sureli',
          zaman: DateTime(2026, 12, 10, 14, 0),
        ),
        false,
      );
    });

    test('EskiBildirimTemizleyici eski SharedPreferences anahtarlarını tamamen silmelidir', () async {
      SharedPreferences.setMockInitialValues({
        'rutin_sessiz_bitis_r1': '2026-12-01T00:00:00',
        'rutin_suresiz_sessiz_r2': true,
        'diger_ayar': 'korunmali',
      });
      final prefs = await SharedPreferences.getInstance();

      await EskiBildirimTemizleyici.calistir(
        kullaniciId: '',
        tercihler: prefs,
      );

      expect(prefs.containsKey('rutin_sessiz_bitis_r1'), false);
      expect(prefs.containsKey('rutin_suresiz_sessiz_r2'), false);
      expect(prefs.getString('diger_ayar'), 'korunmali');
    });
  });
}
