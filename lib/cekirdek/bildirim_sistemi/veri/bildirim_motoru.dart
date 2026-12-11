// lib/cekirdek/bildirim_sistemi/veri/bildirim_motoru.dart

import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../firebase_options.dart';
import '../../hatalar/merkezi_kaydedici.dart';
import '../../sabitler/uygulama_sabitleri.dart';
import '../alan/bildirim_olayi_modeli.dart';
import '../alan/bildirim_tercihi_modeli.dart';
import 'bildirim_kanallari.dart';
import 'bildirim_kutusu_deposu.dart';
import 'bildirim_tercih_deposu.dart';
import 'cihaz_token_deposu.dart';
import 'eski_bildirim_temizleyici.dart';
import 'sunucu_push_tetikleyici.dart';

/// Uygulama kapalıyken veya arka plandayken gelen FCM veri paketlerini işler.
@pragma('vm:entry-point')
Future<void> bildirimMotoruArkaPlanIsleyicisi(RemoteMessage mesaj) async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
    }
  } catch (_) {}

  await BildirimMotoru.uzakMesajiYereldeIsle(mesaj);
}

/// Bildirim üzerinden direkt "Yanıtla" aksiyonu tetiklendiğinde arka planda çalışır.
@pragma('vm:entry-point')
Future<void> arkaPlanSosyalBildirimYaniti(NotificationResponse yanit) async {
  WidgetsFlutterBinding.ensureInitialized();
  if (yanit.actionId != BildirimMotoru.yanitlaAksiyonId) return;
  final metin = (yanit.input ?? '').trim();
  if (metin.isEmpty || yanit.payload == null) return;

  try {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
    }
    final veri = jsonDecode(yanit.payload!) as Map<String, dynamic>;
    final rutinId = veri['rutinId']?.toString() ?? '';
    final rutinAdi = veri['rutinAdi']?.toString() ?? 'Toplu Rutin';
    if (rutinId.isEmpty) return;

    final prefs = await SharedPreferences.getInstance();
    final uid = prefs.getString('yerel_toplu_kullanici_id') ?? '';
    final ad = prefs.getString('yerel_kullanici_adi') ?? 'Kullanıcı';
    if (uid.isEmpty) return;

    await FirebaseFirestore.instance
        .collection('toplu_rutinler')
        .doc(rutinId)
        .collection('mesajlar')
        .add({
      'grupId': rutinId,
      'gonderenId': uid,
      'gonderenAdi': ad,
      'tur': 'metin',
      'metin': metin,
      'tepkiler': <String, dynamic>{},
      'tarih': DateTime.now().toIso8601String(),
      'durum': 'gonderildi',
      'sabitlendiMi': false,
    });

    await SunucuPushTetikleyici.olayGonder(
      tur: BildirimTuru.sohbetMesaji,
      rutinId: rutinId,
      rutinAdi: rutinAdi,
      gonderenId: uid,
      gonderenAdi: ad,
      icerik: '@$ad: $metin',
      hedefSekme: 'sohbet',
    );
  } catch (e) {
    MerkeziKaydedici.bilgiYaz('Bildirimden hızlı yanıt gönderilemedi: $e');
  }
}

/// Tüm sosyal bildirim yaşam döngüsünü (FCM + Yerel Kanal/Gruplama + Deep Link + Tepsi Temizliği) yöneten tek motor.
class BildirimMotoru {
  static const String yanitlaAksiyonId = 'aksiyon_sohbet_yanitla';

  final FirebaseMessaging _messaging;
  final FlutterLocalNotificationsPlugin _yerel;
  final CihazTokenDeposu _tokenDeposu;
  final BildirimTercihDeposu _tercihDeposu;
  final BildirimKutusuDeposu _kutusuDeposu;

  bool _baslatildi = false;
  String _aktifKullaniciId = '';
  String? _aktifAcikRutinId;
  GoRouter? _router;

  BildirimMotoru({
    FirebaseMessaging? messaging,
    FlutterLocalNotificationsPlugin? yerel,
    CihazTokenDeposu? tokenDeposu,
    BildirimTercihDeposu? tercihDeposu,
    BildirimKutusuDeposu? kutusuDeposu,
  })  : _messaging = messaging ?? FirebaseMessaging.instance,
        _yerel = yerel ?? FlutterLocalNotificationsPlugin(),
        _tokenDeposu = tokenDeposu ?? CihazTokenDeposu(),
        _tercihDeposu = tercihDeposu ?? BildirimTercihDeposu(),
        _kutusuDeposu = kutusuDeposu ?? BildirimKutusuDeposu();

  void routerBagla(GoRouter router) => _router = router;

  void aktifRutinAyarla(String? rutinId) {
    _aktifAcikRutinId = rutinId;
    if (rutinId != null && rutinId.isNotEmpty) {
      okunduTemizle(rutinId);
    }
  }

  /// Uygulama kökünden bir kez çağrılır: eski kalıntıları temizler, izin ister, token kaydeder ve 3 durumu bağlar.
  Future<void> baslat({
    required String kullaniciId,
    GoRouter? router,
  }) async {
    if (router != null) _router = router;
    if (kullaniciId.isEmpty) return;

    final kullaniciDegisti = _aktifKullaniciId != kullaniciId;
    _aktifKullaniciId = kullaniciId;

    await EskiBildirimTemizleyici.calistir(kullaniciId: kullaniciId);

    if (!_baslatildi) {
      _baslatildi = true;
      await _yerelBaslat(_yerel);
      FirebaseMessaging.onBackgroundMessage(bildirimMotoruArkaPlanIsleyicisi);

      try {
        await _messaging.requestPermission(alert: true, badge: true, sound: true);
        _messaging.onTokenRefresh.listen((yeniToken) {
          if (_aktifKullaniciId.isNotEmpty) {
            _tokenDeposu.tokenKaydet(
              kullaniciId: _aktifKullaniciId,
              fcmToken: yeniToken,
            );
          }
        });

        FirebaseMessaging.onMessage.listen((mesaj) async {
          await uzakMesajiYereldeIsle(
            mesaj,
            yerel: _yerel,
            tercihDeposu: _tercihDeposu,
            aktifAcikRutinId: _aktifAcikRutinId,
            mevcutKullaniciId: _aktifKullaniciId,
          );
        });

        FirebaseMessaging.onMessageOpenedApp.listen((mesaj) {
          _derinBaglantiyaGit(mesaj.data);
        });

        final ilkMesaj = await _messaging.getInitialMessage();
        if (ilkMesaj != null) {
          Future.delayed(const Duration(milliseconds: 450), () {
            _derinBaglantiyaGit(ilkMesaj.data);
          });
        }
      } catch (e, yiginIzi) {
        MerkeziKaydedici.hataYaz('BildirimMotoru başlatma hatası', hata: e, yiginIzi: yiginIzi);
      }
    }

    if (kullaniciDegisti) {
      try {
        final token = await _messaging.getToken();
        if (token != null && token.isNotEmpty) {
          await _tokenDeposu.tokenKaydet(kullaniciId: kullaniciId, fcmToken: token);
        }
        await _tercihDeposu.getir(kullaniciId);
      } catch (_) {}
    }
  }

  /// Bildirim tepsisindeki o rutine ait tüm bildirimleri siler ve kutuyu okundu yapar.
  Future<void> okunduTemizle(String rutinId) async {
    if (rutinId.isEmpty) return;
    try {
      await _yerel.cancel(id: _rutinBildirimId(rutinId));
      if (_aktifKullaniciId.isNotEmpty) {
        await _kutusuDeposu.rutinBildirimleriniOkunduYap(
          kullaniciId: _aktifKullaniciId,
          rutinId: rutinId,
        );
      }
    } catch (_) {}
  }

  /// Hem ön planda hem arka plan isolate'inde gelen FCM mesajını doğrulayıp yerel bildirim basar.
  static Future<void> uzakMesajiYereldeIsle(
    RemoteMessage mesaj, {
    FlutterLocalNotificationsPlugin? yerel,
    BildirimTercihDeposu? tercihDeposu,
    String? aktifAcikRutinId,
    String? mevcutKullaniciId,
  }) async {
    final veri = mesaj.data;
    final rutinId = veri['rutinId']?.toString() ?? '';
    if (rutinId.isEmpty) return;

    // 1. Kullanıcı zaten bu rutinin ekranındaysa ön planda bildirim basma
    if (aktifAcikRutinId != null && aktifAcikRutinId == rutinId) return;

    // 2. Kendi mesajına bildirim basma
    final prefs = await SharedPreferences.getInstance();
    final uid = (mevcutKullaniciId != null && mevcutKullaniciId.isNotEmpty)
        ? mevcutKullaniciId
        : (prefs.getString('yerel_toplu_kullanici_id') ?? '');
    final gonderenId = veri['gonderenId']?.toString() ?? '';
    if (uid.isNotEmpty && gonderenId == uid) return;

    // 3. Kanal, gece sessizliği ve rutin sessizliği kontrolü
    final tur = BildirimTuru.metindenCoz(veri['tur']?.toString());
    final tercih = await (tercihDeposu ?? BildirimTercihDeposu()).yerelGetir();
    if (!shouldNotify(tercih: tercih, tur: tur, rutinId: rutinId)) return;

    final eklenti = yerel ?? FlutterLocalNotificationsPlugin();
    await _yerelBaslat(eklenti);

    final olay = BildirimOlayi.haritadanUret(veri, mesaj.messageId ?? '');
    await bildirimiGoster(eklenti: eklenti, olay: olay);
  }

  /// Test edilebilir saf bildirim karar fonksiyonu.
  static bool shouldNotify({
    required BildirimTercihiModeli tercih,
    required BildirimTuru tur,
    required String rutinId,
    DateTime? zaman,
  }) {
    if (!tercih.kanalAcikMi(tur)) return false;
    if (tercih.geceSessizligindeMi(zaman)) return false;
    final (sessizdeMi, _) = tercih.rutinSessizDurumu(rutinId, zaman);
    if (sessizdeMi) return false;
    return true;
  }

  /// Android kanal seçimi, WhatsApp tarzı MessagingStyle gruplama ve hızlı yanıt aksiyonuyla bildirimi basar.
  static Future<void> bildirimiGoster({
    required FlutterLocalNotificationsPlugin eklenti,
    required BildirimOlayi olay,
  }) async {
    final kanal = BildirimKanallari.kanalSec(olay.tur);
    final payload = jsonEncode({
      'rutinId': olay.rutinId,
      'rutinAdi': olay.rutinAdi,
      'hedefSekme': olay.hedefSekme,
    });

    final aksiyonlar = olay.tur == BildirimTuru.sohbetMesaji
        ? <AndroidNotificationAction>[
            const AndroidNotificationAction(
              yanitlaAksiyonId,
              'Yanıtla',
              showsUserInterface: false,
              inputs: [AndroidNotificationActionInput(label: 'Yanıt yaz...')],
            ),
          ]
        : null;

    final mesajStili = olay.tur == BildirimTuru.sohbetMesaji
        ? MessagingStyleInformation(
            const Person(name: 'Ben', key: 'ben'),
            groupConversation: true,
            conversationTitle: olay.rutinAdi,
            messages: [
              Message(
                olay.icerik,
                olay.tarih,
                Person(name: olay.gonderenAdi, key: olay.gonderenId),
              ),
            ],
          )
        : null;

    final androidDetay = AndroidNotificationDetails(
      kanal.id,
      kanal.name,
      channelDescription: kanal.description,
      importance: Importance.high,
      priority: Priority.high,
      groupKey: 'grup_${olay.rutinId}',
      styleInformation: mesajStili,
      actions: aksiyonlar,
    );

    await eklenti.show(
      id: _rutinBildirimId(olay.rutinId),
      title: olay.baslik.isNotEmpty ? olay.baslik : olay.rutinAdi,
      body: olay.icerik,
      notificationDetails: NotificationDetails(
        android: androidDetay,
        iOS: const DarwinNotificationDetails(),
      ),
      payload: payload,
    );
  }

  static Future<void> _yerelBaslat(FlutterLocalNotificationsPlugin eklenti) async {
    const ayar = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      iOS: DarwinInitializationSettings(),
    );
    await eklenti.initialize(
      settings: ayar,
      onDidReceiveBackgroundNotificationResponse: arkaPlanSosyalBildirimYaniti,
    );
    await BildirimKanallari.kanallariOlustur(eklenti);
  }

  void _derinBaglantiyaGit(Map<String, dynamic> veri) {
    final rutinId = veri['rutinId']?.toString() ?? '';
    final sekme = veri['hedefSekme']?.toString() ?? 'sohbet';
    if (rutinId.isEmpty) return;

    okunduTemizle(rutinId);
    final uri = Uri(
      path: UygulamaSabitleri.rotaTopluRutinler,
      queryParameters: {'rutinId': rutinId, 'sekme': sekme},
    ).toString();
    _router?.go(uri);
  }

  static int _rutinBildirimId(String rutinId) =>
      200000 + (rutinId.hashCode.abs() % 100000);
}
