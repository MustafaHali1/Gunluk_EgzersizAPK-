// lib/ozellikler/toplu_rutinler/sunum/ekranlar/rutin_gorevler_ekrani.dart

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../cekirdek/tema/uygulama_renkleri.dart';
import '../../alan/toplu_rutin_modeli.dart';
import '../../alan/rutin_hareketi_modeli.dart';
import '../bilesenler/canli_yaris_cubugu.dart';
import '../bilesenler/gorev_ekle_duzenle_dialogu.dart';
import '../bilesenler/yaris_baslatma_dialogu.dart';
import '../kontrolculer/grup_kontrolcusu.dart';
import '../kontrolculer/rutin_yaris_kontrolcusu.dart';
import 'kanit_kamera_ekrani.dart';

/// Rutin içerisindeki görevlerin listelendiği, hızlı tik veya kameralı kanıt yolunun başlatıldığı ekran.
/// Renkler doğrudan UygulamaRenkleri sınıfından çağrılır (Thin UI kuralı).
class RutinGorevlerEkrani extends ConsumerWidget {
  final TopluRutinModeli rutin;
  final VoidCallback? onLiderligeGit;

  const RutinGorevlerEkrani({
    super.key,
    required this.rutin,
    this.onLiderligeGit,
  });

  void _kameraAc(BuildContext context, RutinHareketiModeli hareket) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => KanitKameraEkrani(
          rutin: rutin,
          hareket: hareket,
        ),
      ),
    );
  }

  Future<void> _yeniGorevEkle(BuildContext context, WidgetRef ref) async {
    final yeniHareket = await GorevEkleDuzenleDialogu.goster(
      context,
      siraIndeksi: rutin.hareketler.length,
    );
    if (yeniHareket == null) return;

    final guncelHareketler = [...rutin.hareketler, yeniHareket];
    final guncelRutin = rutin.kopyala(hareketler: guncelHareketler);
    await ref.read(topluRutinKontrolcusuSaglayici).rutinGuncelle(guncelRutin);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final uid = ref.watch(mevcutKullaniciIdSaglayici).value ?? '';
    final uyeler = ref.watch(rutinUyeleriSaglayici(rutin.id)).value ?? [];
    final lider = RutinYarisKontrolcusu.canliLideriBul(uyeler);

    final hareketler = rutin.hareketler;
    final yoneticiMi = rutin.yoneticiIdleri.contains(uid) ||
        rutin.kurucuKullaniciId == uid ||
        rutin.uyeIdleri.length <= 1;
    final gorevEkleyebilirMi = !rutin.yalnizcaYoneticiHareketEkleyebilir || yoneticiMi;

    final birincil = UygulamaRenkleri.birincil(context);
    final birincilMetin = UygulamaRenkleri.birincilUzeriMetin(context);
    final kartZemin = UygulamaRenkleri.kartZemini(context);
    final metinBirincil = UygulamaRenkleri.metinBirincil(context);
    final metinIkincil = UygulamaRenkleri.metinIkincil(context);
    final basari = UygulamaRenkleri.basariRengi(context);

    // Tamamlayan üye isimlerini hızlı eşleştirmek için harita
    final uyeAdHaritasi = {for (final u in uyeler) u.kullaniciId: u.gorunenAd};

    return ListView(
      padding: const EdgeInsets.symmetric(vertical: 12),
      children: [
        // Canlı Yarış Panosu (Canlı Lider + Sekme Geçişi)
        CanliYarisCubugu(
          yarisVerisi: rutin.aktifYaris,
          liderAdi: lider?.gorunenAd,
          liderPuani: lider?.yarisPuani,
          onYarisBaslatTiklandi: () => YarisBaslatmaDialogu.goster(context, rutinId: rutin.id),
          onLiderligeGitTiklandi: onLiderligeGit,
        ),

        const SizedBox(height: 8),

        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Bugünün Hareketleri (${hareketler.length}):',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                  color: metinBirincil,
                ),
              ),
              if (gorevEkleyebilirMi)
                TextButton.icon(
                  onPressed: () => _yeniGorevEkle(context, ref),
                  icon: Icon(Icons.add_circle_outline, size: 17, color: birincil),
                  label: Text(
                    'Görev Ekle',
                    style: TextStyle(color: birincil, fontWeight: FontWeight.bold, fontSize: 12.5),
                  ),
                ),
            ],
          ),
        ),

        if (hareketler.isEmpty)
          Padding(
            padding: const EdgeInsets.all(32),
            child: Center(
              child: Text(
                'Bu rutinde henüz tanımlanmış hareket yok.',
                style: TextStyle(color: metinIkincil),
              ),
            ),
          )
        else
          ...hareketler.map((hareket) {
            final bugunYapanIds = hareket.bugunTamamlayanlar();
            final yapildiMi = bugunYapanIds.contains(uid);

            return Card(
              color: kartZemin,
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        CircleAvatar(
                          backgroundColor: yapildiMi
                              ? basari.withValues(alpha: 0.15)
                              : birincil.withValues(alpha: 0.14),
                          child: yapildiMi
                              ? Icon(Icons.check, color: basari)
                              : Icon(
                                  hareket.nesneGerektirirMi
                                      ? Icons.inventory_2_outlined
                                      : (hareket.kanitZorunluMu ? Icons.fitness_center : Icons.bolt),
                                  color: birincil,
                                ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                hareket.baslik,
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: yapildiMi ? metinIkincil : metinBirincil,
                                  decoration: yapildiMi ? TextDecoration.lineThrough : null,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${hareket.hedefDeger != null ? '${hareket.hedefDeger} ${hareket.tur == 'sureli' ? 'Sn' : 'Tekrar'} • ' : ''}+${hareket.puan} Puan ${hareket.nesneGerektirirMi && hareket.beklenenNesneAdi != null ? '• 📦 ${hareket.beklenenNesneAdi}' : ''}',
                                style: TextStyle(fontSize: 12, color: metinIkincil),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        if (yapildiMi)
                          Chip(
                            label: Text(
                              'Tamam ✅',
                              style: TextStyle(color: basari, fontSize: 11, fontWeight: FontWeight.bold),
                            ),
                            backgroundColor: basari.withValues(alpha: 0.12),
                            side: BorderSide(color: basari.withValues(alpha: 0.25)),
                          )
                        else if (hareket.kanitZorunluMu)
                          ElevatedButton.icon(
                            onPressed: () => _kameraAc(context, hareket),
                            icon: const Icon(Icons.camera_alt, size: 14),
                            label: const Text('Kanıtla'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: birincil,
                              foregroundColor: birincilMetin,
                              elevation: 0,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                              textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                            ),
                          )
                        else
                          OutlinedButton.icon(
                            onPressed: () {
                              ref.read(topluRutinKontrolcusuSaglayici).hareketTamamla(
                                    rutinId: rutin.id,
                                    hareketId: hareket.id,
                                    puan: hareket.puan,
                                  );
                            },
                            icon: Icon(Icons.check_circle_outline, size: 15, color: birincil),
                            label: Text('Yaptım', style: TextStyle(color: birincil, fontSize: 12, fontWeight: FontWeight.bold)),
                            style: OutlinedButton.styleFrom(
                              side: BorderSide(color: birincil.withValues(alpha: 0.5)),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            ),
                          ),
                      ],
                    ),
                    // Bugün tamamlayan üye avatarları
                    if (bugunYapanIds.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: bugunYapanIds.map((id) {
                          final ad = uyeAdHaritasi[id] ?? (id == uid ? 'Sen' : 'Üye');
                          final basHarf = ad.isNotEmpty ? ad[0].toUpperCase() : 'Ü';
                          return Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: basari.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: basari.withValues(alpha: 0.25)),
                            ),
                            child: Text(
                              '$basHarf ✓ @$ad',
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w600,
                                color: basari,
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ],
                  ],
                ),
              ),
            );
          }),
      ],
    );
  }
}
