// lib/ozellikler/ayarlar/sunum/ayarlar_ekrani.dart

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../cekirdek/ayarlar/uygulama_tercihleri_servisi.dart';
import '../../../cekirdek/bildirim_sistemi/sunum/bilesenler/bildirim_tercihleri_bolumu.dart';
import '../../../cekirdek/bilesenler/guvenli_onay_dialogu.dart';
import '../../../cekirdek/sabitler/uygulama_sabitleri.dart' show UygulamaSabitleri;
import '../../../cekirdek/tema/uygulama_renkleri.dart';
import '../../toplu_rutinler/sunum/bilesenler/kullanici_adi_secme_dialogu.dart';
import '../../toplu_rutinler/sunum/kontrolculer/kullanici_profil_kontrolcusu.dart';
import '../../yedekleme/sunum/yedekleme_kontrolcusu.dart';

/// iOS / Linear tarzında sade, düzenli ve profesyonel Ayarlar ekranı.
/// Amatör JSON yedekleme butonları kaldırılmıştır; tüm renkler UygulamaRenkleri'nden gelir.
class AyarlarEkrani extends ConsumerWidget {
  const AyarlarEkrani({super.key});

  Future<void> _ertelemeSuresiSec(BuildContext context, WidgetRef ref, int mevcutDk) async {
    const secenekler = <(int, String)>[
      (5, '5 Dakika'),
      (15, '15 Dakika'),
      (30, '30 Dakika'),
      (60, '1 Saat'),
      (120, '2 Saat'),
    ];

    final secim = await _listeSecimDialogu(
      context,
      baslik: 'Alarm Erteleme Süresi',
      secenekler: secenekler,
      seciliDeger: mevcutDk,
    );
    if (secim != null) {
      await ref.read(ertelemeSuresiKontrolcusuSaglayici.notifier).ertelemeSuresiniDegistir(secim);
    }
  }

  Future<void> _gecerlilikSuresiSec(BuildContext context, WidgetRef ref, int mevcutDk) async {
    const secenekler = <(int, String)>[
      (15, '15 Dakika'),
      (30, '30 Dakika'),
      (60, '60 Dakika'),
    ];

    final secim = await _listeSecimDialogu(
      context,
      baslik: 'Bildirim Geçerlilik Süresi',
      secenekler: secenekler,
      seciliDeger: mevcutDk,
    );
    if (secim != null) {
      await ref.read(gecerlilikSuresiKontrolcusuSaglayici.notifier).gecerlilikSuresiniDegistir(secim);
    }
  }

  Future<int?> _listeSecimDialogu(
    BuildContext context, {
    required String baslik,
    required List<(int, String)> secenekler,
    required int seciliDeger,
  }) {
    final kartZemin = UygulamaRenkleri.kartZemini(context);
    final metinBirincil = UygulamaRenkleri.metinBirincil(context);
    final birincil = UygulamaRenkleri.birincil(context);

    return showDialog<int>(
      context: context,
      builder: (ctx) => SimpleDialog(
        backgroundColor: kartZemin,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          baslik,
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17, color: metinBirincil),
        ),
        children: secenekler.map((item) {
          final secili = item.$1 == seciliDeger;
          return SimpleDialogOption(
            onPressed: () => Navigator.of(ctx).pop(item.$1),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  item.$2,
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: secili ? FontWeight.bold : FontWeight.normal,
                    color: secili ? birincil : metinBirincil,
                  ),
                ),
                if (secili) Icon(Icons.check, color: birincil, size: 19),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  Future<void> _verileriSifirla(BuildContext context, WidgetRef ref) async {
    final onaylandi = await GuvenliOnayDialogu.ciftOnayIste(
      context,
      ilkBaslik: 'Tüm Verileri Sıfırla',
      ilkMesaj: 'Cihazınızdaki tüm egzersizler, rutinler ve geçmiş antrenman kayıtlarınız silinecektir. Devam etmek istiyor musunuz?',
      ikinciBaslik: 'Son Onay: Kalıcı Sıfırlama',
      ikinciMesaj: 'Bu işlem GERİ ALINAMAZ! Tüm yerel verileriniz kalıcı olarak sıfırlanacaktır.',
      sonOnayMetni: 'Kalıcı Olarak Sıfırla',
    );
    if (!onaylandi || !context.mounted) return;

    final hata = await ref.read(yedeklemeKontrolcusuSaglayici.notifier).tumVerileriSil();
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(hata ?? 'Tüm yerel veriler sıfırlandı.'),
          backgroundColor: hata == null ? UygulamaRenkleri.basariRengi(context) : UygulamaRenkleri.tehlikeRengi(context),
        ),
      );
    }
  }

  String _sureEtiketi(int dk) {
    if (dk >= 60 && dk % 60 == 0) {
      return '${dk ~/ 60} saat';
    }
    return '$dk dk';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final temaModu = ref.watch(temaModuKontrolcusuSaglayici);
    final ertelemeDk = ref.watch(ertelemeSuresiKontrolcusuSaglayici);
    final gecerlilikDk = ref.watch(gecerlilikSuresiKontrolcusuSaglayici);
    final profil = ref.watch(aktifKullaniciProfiliSaglayici).value;
    final kullaniciAdi = profil?.kullaniciAdi ?? 'Belirlenmedi';

    final birincil = UygulamaRenkleri.birincil(context);
    final kartZemin = UygulamaRenkleri.kartZemini(context);
    final kenarlik = UygulamaRenkleri.kenarlik(context);
    final metinBirincil = UygulamaRenkleri.metinBirincil(context);
    final metinIkincil = UygulamaRenkleri.metinIkincil(context);
    final tehlike = UygulamaRenkleri.tehlikeRengi(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          UygulamaSabitleri.sekmeAyarlar,
          style: TextStyle(fontWeight: FontWeight.bold, color: metinBirincil),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        children: [
          // 1. HESAP & GÖRÜNÜM
          _BolumBasligi('HESAP & GÖRÜNÜM', metinIkincil),
          _AyarGrubuKutu(
            kartZemin: kartZemin,
            kenarlik: kenarlik,
            children: [
              ListTile(
                leading: CircleAvatar(
                  radius: 17,
                  backgroundColor: birincil.withValues(alpha: 0.16),
                  child: Text(
                    kullaniciAdi.isNotEmpty ? kullaniciAdi[0].toUpperCase() : 'U',
                    style: TextStyle(color: birincil, fontWeight: FontWeight.bold, fontSize: 14),
                  ),
                ),
                title: Text('Kullanıcı Adı', style: TextStyle(color: metinBirincil, fontWeight: FontWeight.w600, fontSize: 14.5)),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '@$kullaniciAdi',
                      style: TextStyle(color: birincil, fontWeight: FontWeight.bold, fontSize: 13.5),
                    ),
                    const SizedBox(width: 4),
                    Icon(Icons.chevron_right, color: metinIkincil, size: 19),
                  ],
                ),
                onTap: () => KullaniciAdiSecmeDialogu.goster(
                  context,
                  zorunluMu: false,
                  mevcutAd: profil?.kullaniciAdi,
                ),
              ),
              Divider(height: 1, indent: 56, color: kenarlik),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Görünüm Teması',
                      style: TextStyle(color: metinBirincil, fontWeight: FontWeight.w600, fontSize: 14),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: SegmentedButton<ThemeMode>(
                        showSelectedIcon: false,
                        style: SegmentedButton.styleFrom(
                          selectedBackgroundColor: birincil,
                          selectedForegroundColor: UygulamaRenkleri.birincilUzeriMetin(context),
                          foregroundColor: metinBirincil,
                          side: BorderSide(color: kenarlik),
                          textStyle: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                        ),
                        segments: const [
                          ButtonSegment(value: ThemeMode.system, icon: Icon(Icons.brightness_auto, size: 16), label: Text('Sistem')),
                          ButtonSegment(value: ThemeMode.light, icon: Icon(Icons.light_mode, size: 16), label: Text('Açık')),
                          ButtonSegment(value: ThemeMode.dark, icon: Icon(Icons.dark_mode, size: 16), label: Text('Koyu')),
                        ],
                        selected: {temaModu},
                        onSelectionChanged: (secim) {
                          ref.read(temaModuKontrolcusuSaglayici.notifier).temaModunuDegistir(secim.first);
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 22),

          // 2. BİLDİRİMLER & ALARMLAR
          _BolumBasligi('BİLDİRİMLER & ALARMLAR', metinIkincil),
          _AyarGrubuKutu(
            kartZemin: kartZemin,
            kenarlik: kenarlik,
            children: [
              ListTile(
                leading: Icon(Icons.snooze_outlined, color: birincil, size: 22),
                title: Text('Alarm Erteleme Süresi', style: TextStyle(color: metinBirincil, fontWeight: FontWeight.w600, fontSize: 14.5)),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(_sureEtiketi(ertelemeDk), style: TextStyle(color: metinIkincil, fontSize: 13.5)),
                    const SizedBox(width: 4),
                    Icon(Icons.chevron_right, color: metinIkincil, size: 19),
                  ],
                ),
                onTap: () => _ertelemeSuresiSec(context, ref, ertelemeDk),
              ),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 12),
                child: BildirimTercihleriBolumu(),
              ),
              Divider(height: 1, indent: 56, color: kenarlik),
              ListTile(
                leading: Icon(Icons.timer_outlined, color: birincil, size: 22),
                title: Text('Bildirim Geçerlilik Süresi', style: TextStyle(color: metinBirincil, fontWeight: FontWeight.w600, fontSize: 14.5)),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(_sureEtiketi(gecerlilikDk), style: TextStyle(color: metinIkincil, fontSize: 13.5)),
                    const SizedBox(width: 4),
                    Icon(Icons.chevron_right, color: metinIkincil, size: 19),
                  ],
                ),
                onTap: () => _gecerlilikSuresiSec(context, ref, gecerlilikDk),
              ),
            ],
          ),

          const SizedBox(height: 22),

          // 3. UYGULAMA & VERİ
          _BolumBasligi('UYGULAMA & VERİ', metinIkincil),
          _AyarGrubuKutu(
            kartZemin: kartZemin,
            kenarlik: kenarlik,
            children: [
              ListTile(
                leading: Icon(Icons.info_outline, color: metinIkincil, size: 22),
                title: Text('Uygulama Sürümü', style: TextStyle(color: metinBirincil, fontWeight: FontWeight.w600, fontSize: 14.5)),
                trailing: Text('v${UygulamaSabitleri.uygulamaSurumu}', style: TextStyle(color: metinIkincil, fontSize: 13.5)),
              ),
              Divider(height: 1, indent: 56, color: kenarlik),
              ListTile(
                leading: Icon(Icons.delete_forever_outlined, color: tehlike, size: 22),
                title: Text('Tüm Verileri Sıfırla', style: TextStyle(color: tehlike, fontWeight: FontWeight.w600, fontSize: 14.5)),
                trailing: Icon(Icons.chevron_right, color: tehlike.withValues(alpha: 0.7), size: 19),
                onTap: () => _verileriSifirla(context, ref),
              ),
            ],
          ),
          const SizedBox(height: 30),
        ],
      ),
    );
  }
}

class _BolumBasligi extends StatelessWidget {
  final String baslik;
  final Color renk;

  const _BolumBasligi(this.baslik, this.renk);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 6, bottom: 8),
      child: Text(
        baslik,
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.8,
          color: renk,
        ),
      ),
    );
  }
}

class _AyarGrubuKutu extends StatelessWidget {
  final Color kartZemin;
  final Color kenarlik;
  final List<Widget> children;

  const _AyarGrubuKutu({
    required this.kartZemin,
    required this.kenarlik,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: kartZemin,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: kenarlik, width: 1),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(children: children),
    );
  }
}
