// lib/ozellikler/toplu_rutinler/veri/firestore_grup_servisi.dart

import 'dart:convert';
import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../cekirdek/hatalar/merkezi_kaydedici.dart';
import '../alan/grup_kanit_modeli.dart';
import '../alan/grup_mesaj_modeli.dart';
import '../alan/grup_modeli.dart';
import '../alan/grup_rutin_modeli.dart';
import '../alan/grup_uyesi_modeli.dart';
import '../alan/toplu_rutin_modeli.dart';
import '../alan/rutin_hareketi_modeli.dart';

final firestoreGrupServisiSaglayici = Provider<FirestoreGrupServisi>((ref) {
  return FirestoreGrupServisi();
});

/// Firebase Firestore üzerinde toplu rutinler, canlı sohbet, kanıt paylaşımı,
/// yarış panoları ve liderlik tablosunu yöneten ana servis.
class FirestoreGrupServisi {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;
  final Map<String, TopluRutinModeli> _yerelGuncelHarita = {};

  FirestoreGrupServisi({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  /// Aktif kullanıcının kimliğini döner. Oturum açık değilse anonim giriş yapar.
  Future<String> mevcutKullaniciKimligiAl() async {
    try {
      User? kullanici = _auth.currentUser;
      if (kullanici == null) {
        final kimlikSonucu = await _auth.signInAnonymously();
        kullanici = kimlikSonucu.user;
      }
      if (kullanici != null) return kullanici.uid;
    } catch (e) {
      MerkeziKaydedici.bilgiYaz('FirebaseAuth anonim girişte hata, yerel UUID kullanılıyor: $e');
    }

    final tercihler = await SharedPreferences.getInstance();
    String? yerelId = tercihler.getString('yerel_toplu_kullanici_id');
    if (yerelId == null) {
      yerelId = 'kul_${DateTime.now().millisecondsSinceEpoch}_${Random().nextInt(9999)}';
      await tercihler.setString('yerel_toplu_kullanici_id', yerelId);
    }
    return yerelId;
  }

  /// 6 karakterli rastgele benzersiz bir davet kodu üretir (Örn: "SNAV26").
  String _davetKoduUret() {
    const karakterler = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final rastgele = Random();
    return List.generate(
      6,
      (index) => karakterler[rastgele.nextInt(karakterler.length)],
    ).join();
  }

  // ==========================================
  // TOPLU RUTİN İŞLEMLERİ (Rutin Bazlı Katılım)
  // ==========================================

  /// Kullanıcının dahil olduğu toplu rutinleri canlı dinler.
  Stream<List<TopluRutinModeli>> kullaniciRutinleriniDinle(String kullaniciId) {
    return _firestore
        .collection('toplu_rutinler')
        .where('uyeIdleri', arrayContains: kullaniciId)
        .snapshots(includeMetadataChanges: true)
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        final yerel = _yerelGuncelHarita[doc.id];
        if (yerel != null) return yerel;
        return TopluRutinModeli.haritadan(doc.data(), doc.id);
      }).toList();
    }).handleError((hata, yiginIzi) {
      MerkeziKaydedici.hataYaz('Kullanıcı rutinleri dinlenirken hata', hata: hata, yiginIzi: yiginIzi);
      return _yerelGuncelHarita.values.toList();
    });
  }

  /// Tek bir toplu rutini Firestore'dan gerçek zamanlı (canlı) dinler.
  /// İzin değişiklikleri çıkıp girmeden anında tüm üyelere yansır.
  Stream<TopluRutinModeli?> tekRutinDinle(String rutinId) {
    return _firestore
        .collection('toplu_rutinler')
        .doc(rutinId)
        .snapshots(includeMetadataChanges: true)
        .map((doc) {
      if (!doc.exists || doc.data() == null) return _yerelGuncelHarita[rutinId];
      final rutin = TopluRutinModeli.haritadan(doc.data()!, doc.id);
      _yerelGuncelHarita[rutinId] = rutin;
      return rutin;
    }).handleError((hata, yiginIzi) {
      MerkeziKaydedici.hataYaz('Tek rutin dinlenirken hata', hata: hata, yiginIzi: yiginIzi);
      return _yerelGuncelHarita[rutinId];
    });
  }

  /// Yeni bir toplu rutin oluşturur.
  Future<TopluRutinModeli> rutinOlustur({
    required String baslik,
    required String aciklama,
    required String kategori,
    required List<RutinHareketiModeli> hareketler,
    required String kurucuAdi,
    List<String> hedefGunler = const ['1', '2', '3', '4', '5', '6', '7'],
    String zamanBlogu = 'serbest',
  }) async {
    final uid = await mevcutKullaniciKimligiAl();
    final rutinRef = _firestore.collection('toplu_rutinler').doc();
    final davetKodu = _davetKoduUret();

    final yeniRutin = TopluRutinModeli(
      id: rutinRef.id,
      baslik: baslik,
      aciklama: aciklama,
      kategori: kategori,
      zamanBlogu: zamanBlogu,
      davetKodu: davetKodu,
      kurucuKullaniciId: uid,
      yoneticiIdleri: [uid],
      uyeIdleri: [uid],
      hedefGunler: hedefGunler,
      hareketler: hareketler,
      mevcutSeriGun: 0,
      olusturulmaTarihi: DateTime.now(),
    );

    await rutinRef.set(yeniRutin.haritaya());

    // Kurucu üyeyi rutinin üyeler tablosuna ekle
    await rutinRef.collection('uyeler').doc(uid).set({
      'kullaniciId': uid,
      'kullaniciAdi': kurucuAdi,
      'gorunenAd': kurucuAdi,
      'rol': 'kurucu',
      'toplamPuan': 0,
      'yarisPuani': 0,
      'kupaSayisi': 0,
      'mevcutSeri': 0,
      'enUzunSeri': 0,
      'tamamlananGorevSayisi': 0,
      'tamamlananGunSayisi': 0,
      'haftalikTamamlananGunler': <String>[],
      'katilmaTarihi': DateTime.now().toIso8601String(),
    });

    // Açılış sistem mesajı gönder
    await rutinRef.collection('mesajlar').add({
      'rutinId': rutinRef.id,
      'grupId': rutinRef.id,
      'gonderenId': 'sistem',
      'gonderenAdi': 'Sistem',
      'tur': 'sistem',
      'metin': '🎉 "$baslik" rutini başarıyla oluşturuldu! Arkadaşlarını davet etmek için kod: $davetKodu',
      'tarih': DateTime.now().toIso8601String(),
      'durum': 'iletildi',
      'sabitlendiMi': false,
    });

    return yeniRutin;
  }

  /// 6 haneli davet kodunu kullanarak bir rutine katılır.
  Future<TopluRutinModeli?> kodaGoreRutineKatil({
    required String davetKodu,
    required String kullaniciAdi,
  }) async {
    final temizKod = davetKodu.trim().toUpperCase();
    final uid = await mevcutKullaniciKimligiAl();

    final sorgu = await _firestore
        .collection('toplu_rutinler')
        .where('davetKodu', isEqualTo: temizKod)
        .limit(1)
        .get();

    if (sorgu.docs.isEmpty) return null;

    final doc = sorgu.docs.first;
    final rutin = TopluRutinModeli.haritadan(doc.data(), doc.id);

    if (!rutin.uyeIdleri.contains(uid)) {
      await doc.reference.update({
        'uyeIdleri': FieldValue.arrayUnion([uid]),
      });

      await doc.reference.collection('uyeler').doc(uid).set({
        'kullaniciId': uid,
        'kullaniciAdi': kullaniciAdi,
        'gorunenAd': kullaniciAdi,
        'rol': 'uye',
        'toplamPuan': 0,
        'yarisPuani': 0,
        'kupaSayisi': 0,
        'mevcutSeri': 0,
        'enUzunSeri': 0,
        'tamamlananGorevSayisi': 0,
        'tamamlananGunSayisi': 0,
        'haftalikTamamlananGunler': <String>[],
        'katilmaTarihi': DateTime.now().toIso8601String(),
      }, SetOptions(merge: true));

      // Sohbete hoş geldin mesajı at
      await doc.reference.collection('mesajlar').add({
        'rutinId': doc.id,
        'grupId': doc.id,
        'gonderenId': 'sistem',
        'gonderenAdi': 'Sistem',
        'tur': 'sistem',
        'metin': '👋 @$kullaniciAdi davet koduyla rutine katıldı!',
        'tarih': DateTime.now().toIso8601String(),
        'durum': 'iletildi',
        'sabitlendiMi': false,
      });
    }

    return rutin;
  }

  /// Bir alt hareketi tarih bazlı sıfırlamayla tamamlar; günlük oran (%75), seri ve +50 bonusu işler.
  Future<void> hareketTamamla({
    required String rutinId,
    required String hareketId,
    required int kazanilanPuan,
    required String kullaniciAdi,
  }) async {
    final uid = await mevcutKullaniciKimligiAl();
    final rutinRef = _firestore.collection('toplu_rutinler').doc(rutinId);
    final doc = await rutinRef.get();
    if (!doc.exists || doc.data() == null) return;

    final rutin = TopluRutinModeli.haritadan(doc.data()!, doc.id);
    final bugun = RutinHareketiModeli.tarihAnahtari();
    final dun = RutinHareketiModeli.tarihAnahtari(DateTime.now().subtract(const Duration(days: 1)));

    bool zatenTamamlanmis = false;
    final guncelHareketler = rutin.hareketler.map((h) {
      final mevcutListe = h.bugunTamamlayanlar();
      if (h.id == hareketId) {
        if (mevcutListe.contains(uid)) {
          zatenTamamlanmis = true;
          return h.kopyala(
            bugunTamamlayanUyeIdleri: mevcutListe,
            sonTamamlanmaTarihi: bugun,
          );
        }
        return h.kopyala(
          bugunTamamlayanUyeIdleri: [...mevcutListe, uid],
          sonTamamlanmaTarihi: bugun,
        );
      }
      return h.kopyala(
        bugunTamamlayanUyeIdleri: mevcutListe,
        sonTamamlanmaTarihi: h.sonTamamlanmaTarihi == bugun ? bugun : null,
      );
    }).toList();

    if (zatenTamamlanmis) return;

    // Kullanıcının bugünkü tamamlama oranını hesapla
    int kullaniciTamamlanan = 0;
    for (final h in guncelHareketler) {
      if (h.bugunTamamlayanlar().contains(uid)) {
        kullaniciTamamlanan++;
      }
    }
    final toplamHareket = guncelHareketler.length;
    final kullaniciOran = toplamHareket > 0 ? kullaniciTamamlanan / toplamHareket : 0.0;
    final yuzdeYuzBittiMi = toplamHareket > 0 && kullaniciTamamlanan == toplamHareket;
    final gunlukEsikGecildiMi = kullaniciOran >= 0.75;

    final int toplamKazanilanPuan = kazanilanPuan + (yuzdeYuzBittiMi ? 50 : 0);

    // Üye dokümanını oku ve gün/seri/puan güncelle
    final uyeRef = rutinRef.collection('uyeler').doc(uid);
    final uyeDoc = await uyeRef.get();
    final uyeVeri = uyeDoc.data() ?? {};

    final mevcutSonAktif = uyeVeri['sonAktifGun'] as String?;
    final mevcutSeri = (uyeVeri['mevcutSeri'] as num?)?.toInt() ?? 0;
    final enUzunSeri = (uyeVeri['enUzunSeri'] as num?)?.toInt() ?? 0;
    final tamamlananGun = (uyeVeri['tamamlananGunSayisi'] as num?)?.toInt() ?? 0;
    final haftalikGunler = List<String>.from(uyeVeri['haftalikTamamlananGunler'] as List? ?? []);

    int yeniSeri = mevcutSeri;
    int yeniEnUzun = enUzunSeri;
    int yeniTamamlananGun = tamamlananGun;
    String? yeniSonAktif = mevcutSonAktif;

    if (gunlukEsikGecildiMi && mevcutSonAktif != bugun) {
      yeniTamamlananGun = tamamlananGun + 1;
      yeniSeri = (mevcutSonAktif == dun) ? mevcutSeri + 1 : 1;
      if (yeniSeri > yeniEnUzun) yeniEnUzun = yeniSeri;
      yeniSonAktif = bugun;
      if (!haftalikGunler.contains(bugun)) {
        haftalikGunler.add(bugun);
        if (haftalikGunler.length > 14) {
          haftalikGunler.removeRange(0, haftalikGunler.length - 14);
        }
      }
    }

    final aktifYarisVarMi = rutin.aktifYaris != null && rutin.aktifYaris!['tamamlandiMi'] != true;

    await uyeRef.set({
      'kullaniciId': uid,
      'gorunenAd': kullaniciAdi,
      'kullaniciAdi': kullaniciAdi,
      'toplamPuan': FieldValue.increment(toplamKazanilanPuan),
      if (aktifYarisVarMi) 'yarisPuani': FieldValue.increment(toplamKazanilanPuan),
      'tamamlananGorevSayisi': FieldValue.increment(1),
      'tamamlananGunSayisi': yeniTamamlananGun,
      'mevcutSeri': yeniSeri,
      'enUzunSeri': yeniEnUzun,
      'sonAktifGun': yeniSonAktif,
      'haftalikTamamlananGunler': haftalikGunler,
    }, SetOptions(merge: true));

    // Grup ortak %100 tamamlama kontrolü
    final geciciRutin = rutin.kopyala(hareketler: guncelHareketler);
    final ortakYuzde = geciciRutin.ortakTamamlanmaYuzdesi();
    final grupYuzdeYuzKutlamasi =
        ortakYuzde == 100 && rutin.sonGrupTamamlanmaTarihi != bugun;

    final guncelRutin = geciciRutin.kopyala(
      mevcutSeriGun: grupYuzdeYuzKutlamasi ? rutin.mevcutSeriGun + 1 : rutin.mevcutSeriGun,
      sonGrupTamamlanmaTarihi: grupYuzdeYuzKutlamasi ? bugun : rutin.sonGrupTamamlanmaTarihi,
    );

    await rutinGuncelle(guncelRutin);

    if (grupYuzdeYuzKutlamasi) {
      await rutinRef.collection('mesajlar').add({
        'rutinId': rutinId,
        'grupId': rutinId,
        'gonderenId': 'sistem',
        'gonderenAdi': 'Sistem',
        'tur': 'sistem',
        'metin': '🎉 Tebrikler ekip! "${rutin.baslik}" bugün fire vermeden %100 tamamlandı!',
        'tarih': DateTime.now().toIso8601String(),
        'durum': 'iletildi',
        'sabitlendiMi': false,
      });
    }
  }

  /// Çekilen kanıt fotoğrafını Firestore'a ve sohbete işler (Puanı hareketTamamla atomik işler).
  Future<void> kanitKaydetVeSohbeteAt({
    required GrupKanitModeli kanit,
    required int kazanilanPuan,
  }) async {
    final rutinId = kanit.rutinId.isNotEmpty ? kanit.rutinId : kanit.grupId;
    final rutinRef = _firestore.collection('toplu_rutinler').doc(rutinId);

    // 1. Kanıtlar koleksiyonuna ekle
    final kanitDocRef = await rutinRef.collection('kanitlar').add(kanit.haritayaDonustur());

    // 2. Sohbete başarı kanıt kartı olarak at
    final guncelKanit = GrupKanitModeli(
      id: kanitDocRef.id,
      grupId: rutinId,
      rutinId: rutinId,
      rutinBasligi: kanit.rutinBasligi,
      kullaniciId: kanit.kullaniciId,
      kullaniciAdi: kanit.kullaniciAdi,
      fotoUrl: kanit.fotoUrl,
      istenenDinamikPoz: kanit.istenenDinamikPoz,
      kanitTuru: kanit.kanitTuru,
      kanitDamgasi: kanit.kanitDamgasi,
      aiOnaylandiMi: kanit.aiOnaylandiMi,
      aiGuvenSkoru: kanit.aiGuvenSkoru,
      aiGeriBildirimi: kanit.aiGeriBildirimi,
      tarih: kanit.tarih,
      reaksiyonlar: kanit.reaksiyonlar,
    );

    final mesaj = GrupMesajModeli(
      id: '',
      grupId: rutinId,
      gonderenId: kanit.kullaniciId,
      gonderenAdi: kanit.kullaniciAdi,
      tur: 'kanit_karti',
      metin: '📸 ${kanit.rutinBasligi} kanıtını yükledi! (+$kazanilanPuan Puan)',
      kanit: guncelKanit,
      tarih: DateTime.now(),
      durum: MesajGonderimDurumu.gonderildi,
      sabitlendiMi: false,
    );

    await rutinRef.collection('mesajlar').add(mesaj.haritayaDonustur());
  }

  // ==========================================
  // SOHBET & MESAJ SABİTLEME (Pin) İŞLEMLERİ
  // ==========================================

  /// Canlı sohbet akışını dinler (Yerel kuyruktaki mesajlar durumunu bildirir).
  Stream<List<GrupMesajModeli>> mesajlariDinle(String rutinId) {
    return _firestore
        .collection('toplu_rutinler')
        .doc(rutinId)
        .collection('mesajlar')
        .orderBy('tarih', descending: false)
        .snapshots(includeMetadataChanges: true)
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        final beklemede = doc.metadata.hasPendingWrites;
        return GrupMesajModeli.haritadanUret(doc.data(), doc.id, yerelBeklemedeMi: beklemede);
      }).toList();
    }).handleError((e, yiginIzi) {
      MerkeziKaydedici.hataYaz('Mesajlar dinlenirken hata', hata: e, yiginIzi: yiginIzi);
      return <GrupMesajModeli>[];
    });
  }

  /// Sohbete yeni bir mesaj gönderir.
  Future<void> mesajGonder({
    required String rutinId,
    required String metin,
    required String gonderenAdi,
  }) async {
    final uid = await mevcutKullaniciKimligiAl();
    final mesaj = GrupMesajModeli(
      id: '',
      grupId: rutinId,
      gonderenId: uid,
      gonderenAdi: gonderenAdi,
      tur: 'metin',
      metin: metin,
      tarih: DateTime.now(),
      durum: MesajGonderimDurumu.gonderildi,
      sabitlendiMi: false,
    );

    await _firestore
        .collection('toplu_rutinler')
        .doc(rutinId)
        .collection('mesajlar')
        .add(mesaj.haritayaDonustur());
  }

  /// Sohbette bir mesajı başa sabitler (Pin 📌).
  Future<void> mesajSabitle({
    required String rutinId,
    required String mesajId,
    required String metin,
    required String gonderenAdi,
  }) async {
    await _firestore.collection('toplu_rutinler').doc(rutinId).update({
      'sabitlenmisMesaj': {
        'id': mesajId,
        'metin': metin,
        'gonderenKullaniciAdi': gonderenAdi,
        'tarih': DateTime.now().toIso8601String(),
      },
    });

    await _firestore
        .collection('toplu_rutinler')
        .doc(rutinId)
        .collection('mesajlar')
        .doc(mesajId)
        .update({'sabitlendiMi': true});
  }

  /// Sabitlenmiş mesajı kaldırır ve ilgili mesaj dokümanındaki sabitlendiMi bayrağını temizler.
  Future<void> mesajSabitlemeKaldir(String rutinId) async {
    final rutinRef = _firestore.collection('toplu_rutinler').doc(rutinId);
    final rutinDoc = await rutinRef.get();
    final sabit = rutinDoc.data()?['sabitlenmisMesaj'] as Map<String, dynamic>?;
    final sabitMesajId = sabit?['id'] as String?;

    await rutinRef.update({
      'sabitlenmisMesaj': FieldValue.delete(),
    });

    if (sabitMesajId != null && sabitMesajId.isNotEmpty) {
      try {
        await rutinRef.collection('mesajlar').doc(sabitMesajId).update({
          'sabitlendiMi': false,
        });
      } catch (_) {}
    }
  }

  /// Karşı taraftan gelen ve henüz 'gonderildi' olan mesajları 'iletildi' (✓✓) olarak işaretler.
  Future<void> mesajlariIletildiIsaretle({
    required String rutinId,
    required String mevcutKullaniciId,
    required List<GrupMesajModeli> mesajlar,
  }) async {
    final guncellenecekler = mesajlar
        .where(
          (m) =>
              m.gonderenId != mevcutKullaniciId &&
              m.gonderenId != 'sistem' &&
              m.durum == MesajGonderimDurumu.gonderildi,
        )
        .toList();

    if (guncellenecekler.isEmpty) return;

    final batch = _firestore.batch();
    final mesajlarRef = _firestore.collection('toplu_rutinler').doc(rutinId).collection('mesajlar');
    for (final m in guncellenecekler) {
      batch.update(mesajlarRef.doc(m.id), {'durum': 'iletildi'});
    }
    try {
      await batch.commit();
    } catch (_) {}
  }

  // ==========================================
  // SÜRELİ YARIŞ (Sprint / Lig) İŞLEMLERİ
  // ==========================================

  /// Rutin içinde süreli bir yarış başlatır ve tüm üyelerin yarış puanını sıfırlar.
  Future<void> yarisBaslat({
    required String rutinId,
    required String baslik,
    required int gunSayisi,
    required int hedefPuan,
    required String baslatanKullaniciAdi,
  }) async {
    final simdi = DateTime.now();
    final bitis = simdi.add(Duration(days: gunSayisi));
    final rutinRef = _firestore.collection('toplu_rutinler').doc(rutinId);

    // Tüm üyelerin yarış puanını sıfırla (genel toplamPuan korunur)
    try {
      final uyelerSnap = await rutinRef.collection('uyeler').get();
      final batch = _firestore.batch();
      for (final uyeDoc in uyelerSnap.docs) {
        batch.update(uyeDoc.reference, {'yarisPuani': 0});
      }
      await batch.commit();
    } catch (_) {}

    final yarisVerisi = {
      'id': 'yaris_${simdi.millisecondsSinceEpoch}',
      'baslik': baslik,
      'baslangicTarihi': simdi.toIso8601String(),
      'bitisTarihi': bitis.toIso8601String(),
      'gunSayisi': gunSayisi,
      'hedefPuan': hedefPuan,
      'baslatanKullaniciAdi': baslatanKullaniciAdi,
      'tamamlandiMi': false,
    };

    await rutinRef.update({'aktifYaris': yarisVerisi});

    // Sohbete yarış duyurusu at
    await rutinRef.collection('mesajlar').add({
      'rutinId': rutinId,
      'grupId': rutinId,
      'gonderenId': 'sistem',
      'gonderenAdi': 'Sistem',
      'tur': 'yaris_duyurusu',
      'metin': '🏁 @$baslatanKullaniciAdi "$baslik" yarışını başlattı! Süre: $gunSayisi Gün. Kim kazanacak?',
      'tarih': simdi.toIso8601String(),
      'durum': 'iletildi',
      'sabitlendiMi': false,
    });
  }

  /// Süresi dolan yarışı sonlandırır, şampiyonu ilan eder, +1 kupa verir ve sohbete kupa kartı atar.
  Future<void> yarisiTamamlaVeSampiyonIlanEt({
    required String rutinId,
    required Map<String, dynamic> yarisVerisi,
    required List<GrupUyesiModeli> uyeler,
  }) async {
    if (uyeler.isEmpty) return;

    final sirali = List<GrupUyesiModeli>.from(uyeler)
      ..sort((a, b) {
        final yarisFark = b.yarisPuani.compareTo(a.yarisPuani);
        if (yarisFark != 0) return yarisFark;
        return b.toplamPuan.compareTo(a.toplamPuan);
      });

    final sampiyon = sirali.first;
    final yarisBasligi = yarisVerisi['baslik'] as String? ?? 'Süreli Yarış';
    final rutinRef = _firestore.collection('toplu_rutinler').doc(rutinId);

    // 1. Şampiyonun rutin içi kupa sayısını ve global profil kupa sayısını +1 artır
    try {
      await rutinRef.collection('uyeler').doc(sampiyon.kullaniciId).set({
        'kupaSayisi': FieldValue.increment(1),
      }, SetOptions(merge: true));

      await _firestore.collection('kullanicilar').doc(sampiyon.kullaniciId).set({
        'kazanilanKupaSayisi': FieldValue.increment(1),
      }, SetOptions(merge: true));
    } catch (_) {}

    // 2. Sohbete şampiyonluk kupa kartı at
    await rutinRef.collection('mesajlar').add({
      'rutinId': rutinId,
      'grupId': rutinId,
      'gonderenId': 'sistem',
      'gonderenAdi': 'Sistem',
      'tur': 'kupa_duyurusu',
      'metin':
          '🏆 "$yarisBasligi" Bitti! Şampiyon: @${sampiyon.gorunenAd} (${sampiyon.yarisPuani} Yarış Puanı) — +1 Kupa kazandı!',
      'tarih': DateTime.now().toIso8601String(),
      'durum': 'iletildi',
      'sabitlendiMi': false,
    });

    // 3. Aktif yarışı temizle (Rutin kapanmadan normal seyrine devam eder)
    await rutinRef.update({'aktifYaris': FieldValue.delete()});
  }

  /// Bir üyenin yönetici yetkisini verir veya alır (Kurucuya asla dokunulamaz).
  Future<void> uyeYoneticiDurumuDegistir({
    required String rutinId,
    required String uyeId,
    required bool yoneticiYap,
  }) async {
    final rutinRef = _firestore.collection('toplu_rutinler').doc(rutinId);
    final doc = await rutinRef.get();
    final kurucuId = doc.data()?['kurucuKullaniciId'] as String?;
    if (kurucuId != null && kurucuId == uyeId) {
      return; // Kurucu koruması
    }

    await rutinRef.update({
      'yoneticiIdleri': yoneticiYap
          ? FieldValue.arrayUnion([uyeId])
          : FieldValue.arrayRemove([uyeId]),
    });
    await rutinRef.collection('uyeler').doc(uyeId).set({
      'rol': yoneticiYap ? 'yonetici' : 'uye',
    }, SetOptions(merge: true));
  }

  // ==========================================
  // RUTİN BİLGİSİ, ÜYE VE YÖNETİM AYARLARI
  // ==========================================

  /// Rutinin üyeler listesini dinler.
  Stream<List<GrupUyesiModeli>> uyeleriDinle(String rutinId) {
    return _firestore
        .collection('toplu_rutinler')
        .doc(rutinId)
        .collection('uyeler')
        .orderBy('toplamPuan', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs
          .map((doc) => GrupUyesiModeli.haritadanUret(doc.data(), doc.id))
          .toList();
    }).handleError((e) {
      return <GrupUyesiModeli>[];
    });
  }

  Stream<List<GrupUyesiModeli>> grupUyeleriniDinle(String grupId) => uyeleriDinle(grupId);

  /// Rutin bilgilerini, hareketlerini ve izinlerini hem yerel önbellekte hem Firestore'da günceller.
  Future<void> rutinGuncelle(TopluRutinModeli rutin) async {
    _yerelGuncelHarita[rutin.id] = rutin;
    try {
      final tercihler = await SharedPreferences.getInstance();
      await tercihler.setString('rutin_onbellek_${rutin.id}', jsonEncode(rutin.haritaya()));
    } catch (e) {
      MerkeziKaydedici.bilgiYaz('Yerel rutin önbellek yazma uyarısı: $e');
    }

    try {
      await _firestore
          .collection('toplu_rutinler')
          .doc(rutin.id)
          .set(rutin.haritaya(), SetOptions(merge: true));
    } catch (e, yiginIzi) {
      MerkeziKaydedici.hataYaz('Firestore rutin güncelleme uyarısı (yerel kayıt korundu)', hata: e, yiginIzi: yiginIzi);
    }
  }

  /// Yerel önbellekten güncel rutini getirir (varsa).
  Future<TopluRutinModeli?> yerelRutinOnbellegiGetir(String rutinId) async {
    if (_yerelGuncelHarita.containsKey(rutinId)) {
      return _yerelGuncelHarita[rutinId];
    }
    try {
      final tercihler = await SharedPreferences.getInstance();
      final jsonStr = tercihler.getString('rutin_onbellek_$rutinId');
      if (jsonStr != null) {
        final harita = jsonDecode(jsonStr) as Map<String, dynamic>;
        final rutin = TopluRutinModeli.haritadan(harita, rutinId);
        _yerelGuncelHarita[rutinId] = rutin;
        return rutin;
      }
    } catch (_) {}
    return null;
  }

  /// Bir üyeyi rutinden çıkarır (Yönetici yetkisi, Kurucu asla çıkarılamaz).
  Future<void> uyeCikar(String rutinId, String uyeId) async {
    final rutinRef = _firestore.collection('toplu_rutinler').doc(rutinId);
    final doc = await rutinRef.get();
    final kurucuId = doc.data()?['kurucuKullaniciId'] as String?;
    if (kurucuId != null && kurucuId == uyeId) {
      return; // Kurucu koruması
    }

    await rutinRef.update({
      'uyeIdleri': FieldValue.arrayRemove([uyeId]),
      'yoneticiIdleri': FieldValue.arrayRemove([uyeId]),
    });
    await rutinRef.collection('uyeler').doc(uyeId).delete();
  }

  /// Kullanıcının kendi isteğiyle rutinden ayrılması.
  Future<void> rutindenAyril(String rutinId) async {
    final uid = await mevcutKullaniciKimligiAl();
    await uyeCikar(rutinId, uid);
  }

  // ==========================================
  // ESKİ V1 METODLARI (Geriye Uyumluluk Köprüsü)
  // ==========================================

  Stream<List<GrupModeli>> kullaniciGruplariniDinle() async* {
    final uid = await mevcutKullaniciKimligiAl();
    yield* _firestore
        .collection('gruplar')
        .where('uyeIdleri', arrayContains: uid)
        .snapshots()
        .map((s) => s.docs.map((d) => GrupModeli.haritadanUret(d.data(), d.id)).toList());
  }

  Stream<List<GrupModeli>> kullanicininGruplariniDinle(String kullaniciId) {
    return _firestore
        .collection('gruplar')
        .where('uyeIdleri', arrayContains: kullaniciId)
        .snapshots()
        .map((s) => s.docs.map((d) => GrupModeli.haritadanUret(d.data(), d.id)).toList());
  }

  Stream<List<GrupRutinModeli>> grupRutinleriniDinle(String grupId) {
    return _firestore
        .collection('gruplar')
        .doc(grupId)
        .collection('rutinler')
        .snapshots()
        .map((s) => s.docs.map((d) => GrupRutinModeli.haritadanUret(d.data(), d.id)).toList());
  }

  Stream<List<GrupMesajModeli>> grupMesajlariniDinle(String grupId) {
    return mesajlariDinle(grupId);
  }

  Future<GrupModeli> grupOlustur({
    required String ad,
    required String aciklama,
    required String kurucuAdi,
  }) async {
    final uid = await mevcutKullaniciKimligiAl();
    final ref = _firestore.collection('gruplar').doc();
    final davetKodu = _davetKoduUret();
    final grup = GrupModeli(
      id: ref.id,
      ad: ad,
      aciklama: aciklama,
      davetKodu: davetKodu,
      olusturanKullaniciId: uid,
      uyeIdleri: [uid],
      olusturmaTarihi: DateTime.now(),
    );
    await ref.set(grup.haritayaDonustur());
    return grup;
  }

  Future<GrupModeli> davetKoduylaGrubaKatil({
    required String davetKodu,
    required String kullaniciAdi,
  }) async {
    final uid = await mevcutKullaniciKimligiAl();
    final sorgu = await _firestore.collection('gruplar').where('davetKodu', isEqualTo: davetKodu.trim().toUpperCase()).limit(1).get();
    if (sorgu.docs.isEmpty) throw Exception('Grup bulunamadı');
    final doc = sorgu.docs.first;
    await doc.reference.update({'uyeIdleri': FieldValue.arrayUnion([uid])});
    return GrupModeli.haritadanUret(doc.data(), doc.id);
  }

  Future<void> grupRutiniEkle(GrupRutinModeli rutin) async {
    await _firestore.collection('gruplar').doc(rutin.grupId).collection('rutinler').add(rutin.haritayaDonustur());
  }

  Future<void> mesajaTepkiVer({
    required String grupId,
    required String mesajId,
    required String emoji,
    required String kullaniciId,
  }) async {
    final ref = _firestore.collection('toplu_rutinler').doc(grupId).collection('mesajlar').doc(mesajId);
    final doc = await ref.get();
    if (!doc.exists) return;
    final mesaj = GrupMesajModeli.haritadanUret(doc.data()!, doc.id);
    final guncel = mesaj.tepkiGuncelle(emoji, kullaniciId);
    await ref.update({'tepkiler': guncel.tepkiler});
  }
}
