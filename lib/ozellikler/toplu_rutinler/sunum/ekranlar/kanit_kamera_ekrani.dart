// lib/ozellikler/toplu_rutinler/sunum/ekranlar/kanit_kamera_ekrani.dart

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../cekirdek/tema/uygulama_renkleri.dart';
import '../../alan/grup_rutin_modeli.dart';
import '../../alan/rutin_hareketi_modeli.dart';
import '../../alan/toplu_rutin_modeli.dart';
import '../kontrolculer/kanit_kamera_kontrolcusu.dart';

/// 50KB hızlı çekim, ön/arka kamera çevirme, nesne/jest kurtarma ve 3. Yol Sosyal Onaylı kamera ekranı.
/// Renkler UygulamaRenkleri sınıfından alınır.
class KanitKameraEkrani extends ConsumerStatefulWidget {
  final TopluRutinModeli rutin;
  final RutinHareketiModeli hareket;

  const KanitKameraEkrani({
    super.key,
    required this.rutin,
    required this.hareket,
  });

  /// Geriye dönük uyumluluk yapıcı metodu
  factory KanitKameraEkrani.eskiUyumlu({
    Key? key,
    required GrupRutinModeli rutin,
    required String kullaniciAdi,
  }) {
    final donusturulmusRutin = TopluRutinModeli(
      id: rutin.id,
      baslik: rutin.baslik,
      aciklama: rutin.aciklama,
      kategori: rutin.kategori,
      davetKodu: '',
      kurucuKullaniciId: '',
      olusturulmaTarihi: rutin.olusturmaTarihi,
    );
    final varsayilanHareket = RutinHareketiModeli(
      id: 'h_${rutin.id}',
      baslik: rutin.baslik,
      puan: rutin.puanDegeri,
    );
    return KanitKameraEkrani(key: key, rutin: donusturulmusRutin, hareket: varsayilanHareket);
  }

  @override
  ConsumerState<KanitKameraEkrani> createState() => _KanitKameraEkraniState();
}

class _KanitKameraEkraniState extends ConsumerState<KanitKameraEkrani> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // Nesneli görevde varsayılan arka kamera, jest görevinde ön kamera açılır
      ref.read(kanitKameraKontrolcusuSaglayici.notifier).kameraVePozBaslat(
            onKameraTercih: !widget.hareket.nesneGerektirirMi,
          );
    });
  }

  Future<void> _sosyalOnayGonder() async {
    final nav = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final basari = UygulamaRenkleri.basariRengi(context);
    final basarili = await ref.read(kanitKameraKontrolcusuSaglayici.notifier).sosyalOnayIleGonder(
          rutin: widget.rutin,
          hareket: widget.hareket,
        );
    if (!mounted) return;
    if (basarili) {
      messenger.showSnackBar(
        SnackBar(
          content: Text('👥 Sosyal Onay ile gruba gönderildi! (+${widget.hareket.puan} Puan)'),
          backgroundColor: basari,
        ),
      );
      nav.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final durum = ref.watch(kanitKameraKontrolcusuSaglayici);
    final kontrolcu = ref.read(kanitKameraKontrolcusuSaglayici.notifier);

    final bool nesneliMi = widget.hareket.nesneGerektirirMi && !durum.kurtarmaJestiAktifMi;
    final jest = durum.secilenJest;

    final birincil = UygulamaRenkleri.birincil(context);
    final ikincil = UygulamaRenkleri.ikincil(context);
    final kupaAltin = UygulamaRenkleri.kupa(context);
    final basari = UygulamaRenkleri.basariRengi(context);
    final tehlike = UygulamaRenkleri.tehlikeRengi(context);

    final islemdeMi = durum.asama == KanitAsamasi.fotografCekildi ||
        durum.asama == KanitAsamasi.yapayZekaInceliyor ||
        durum.asama == KanitAsamasi.bulutaYukleniyor;

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: Text('${widget.hareket.baslik} Kanıtı'),
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.cameraswitch_outlined, color: Colors.white),
            tooltip: 'Kamerayı Çevir (Ön / Arka)',
            onPressed: islemdeMi ? null : () => kontrolcu.kameraYonuDegistir(),
          ),
        ],
      ),
      body: Stack(
        children: [
          // 1. Canlı Kamera Vizörü
          if (kontrolcu.kameraKontrolcusu != null && kontrolcu.kameraKontrolcusu!.value.isInitialized)
            Center(
              child: CameraPreview(kontrolcu.kameraKontrolcusu!),
            )
          else
            const Center(
              child: CircularProgressIndicator(color: Colors.white),
            ),

          // 2. Üst Görev Talimatı Rozeti
          Positioned(
            top: 20,
            left: 20,
            right: 20,
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.8),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: nesneliMi ? ikincil : kupaAltin,
                      width: 2,
                    ),
                  ),
                  child: Row(
                    children: [
                      Text(
                        nesneliMi ? '📦' : (jest?.emoji ?? '✌️'),
                        style: const TextStyle(fontSize: 28),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              nesneliMi
                                  ? 'YOL 1 • DOĞAL NESNE GÖREVİ'
                                  : (durum.kurtarmaJestiAktifMi
                                      ? 'YOL 2 • KURTARMA POZU'
                                      : 'YOL 2 • CANLI JEST GÖREVİ'),
                              style: TextStyle(
                                color: nesneliMi ? ikincil : kupaAltin,
                                fontWeight: FontWeight.bold,
                                fontSize: 11,
                              ),
                            ),
                            Text(
                              nesneliMi
                                  ? 'Fotoğrafta "${widget.hareket.beklenenNesneAdi}" göster'
                                  : (jest?.talimat ?? 'Kameraya zafer işareti yap'),
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                // Kurtarma Butonu: "Nesne Yanımda Değil"
                if (nesneliMi) ...[
                  const SizedBox(height: 8),
                  InkWell(
                    onTap: () => kontrolcu.kurtarmaJestineGec(),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.65),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: Colors.white30),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.swap_horiz, color: Colors.white, size: 16),
                          SizedBox(width: 6),
                          Text(
                            'Nesne Yanımda Değil / Çekemiyorum ➔ Canlı Poza Geç',
                            style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),

          // 3. Alt Deklanşör & Durum / 3. Yol Sosyal Onay Paneli
          Positioned(
            bottom: 28,
            left: 0,
            right: 0,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (islemdeMi)
                  Container(
                    margin: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    decoration: BoxDecoration(
                      color: birincil.withValues(alpha: 0.92),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                        ),
                        SizedBox(width: 12),
                        Text(
                          '⚡ 50KB sıkıştırılıp doğrulanıyor...',
                          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  )
                else if (durum.asama == KanitAsamasi.aiReddetti)
                  Container(
                    margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.9),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: kupaAltin, width: 1.5),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          durum.hataMesaji ?? 'Yapay zeka fotoğraftan emin olamadı.',
                          style: const TextStyle(color: Colors.white, fontSize: 12.5),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () => kontrolcu.tekrarCekimeHazirla(),
                                icon: const Icon(Icons.refresh, size: 16),
                                label: const Text('Tekrar Çek'),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: Colors.white,
                                  side: const BorderSide(color: Colors.white54),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              flex: 2,
                              child: ElevatedButton.icon(
                                onPressed: _sosyalOnayGonder,
                                icon: const Icon(Icons.groups, size: 16),
                                label: const Text('Sosyal Onayla Gönder ✅'),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: basari,
                                  foregroundColor: Colors.black87,
                                  textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  )
                else if (durum.asama == KanitAsamasi.hata && durum.hataMesaji != null)
                  Container(
                    margin: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    decoration: BoxDecoration(
                      color: tehlike.withValues(alpha: 0.9),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      durum.hataMesaji!,
                      style: const TextStyle(color: Colors.white, fontSize: 12),
                      textAlign: TextAlign.center,
                    ),
                  ),

                const SizedBox(height: 10),

                // Büyük Deklanşör Butonu
                if (durum.asama != KanitAsamasi.aiReddetti)
                  GestureDetector(
                    onTap: islemdeMi
                        ? null
                        : () async {
                            final nav = Navigator.of(context);
                            final messenger = ScaffoldMessenger.of(context);
                            final basarili = await kontrolcu.fotografiCekVeDogrula(
                              rutin: widget.rutin,
                              hareket: widget.hareket,
                            );
                            if (!mounted) return;
                            if (basarili) {
                              messenger.showSnackBar(
                                SnackBar(
                                  content: Text(
                                    'Tebrikler! ${widget.hareket.baslik} doğrulandı 🎉 (+${widget.hareket.puan} Puan)',
                                  ),
                                  backgroundColor: basari,
                                ),
                              );
                              nav.pop();
                            }
                          },
                    child: Container(
                      width: 76,
                      height: 76,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 4),
                        color: birincil,
                      ),
                      child: const Icon(Icons.camera_alt, color: Colors.white, size: 36),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
