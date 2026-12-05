// lib/ozellikler/toplu_rutinler/sunum/ekranlar/rutin_liderlik_ekrani.dart

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../cekirdek/tema/uygulama_renkleri.dart';
import '../../alan/rutin_hareketi_modeli.dart';
import '../../alan/toplu_rutin_modeli.dart';
import '../kontrolculer/grup_kontrolcusu.dart';

/// Rutin katılımcılarının liderlik podyumu, kupa vitrini, açılıştan beri devamlılık (20/20 gün)
/// ve haftalık Pzt-Paz devamlılık matrisi ekranı.
/// Renkler doğrudan UygulamaRenkleri sınıfından çağrılır (Thin UI).
class RutinLiderlikEkrani extends ConsumerWidget {
  final TopluRutinModeli rutin;

  const RutinLiderlikEkrani({
    super.key,
    required this.rutin,
  });

  static const _gunAdlari = ['Pzt', 'Sal', 'Çar', 'Per', 'Cum', 'Cmt', 'Paz'];

  /// İçinde bulunulan haftanın Pazartesi'den Pazar'a kadar YYYY-MM-DD anahtarlarını üretir.
  List<String> _buHaftaninGunAnahtarlari() {
    final bugun = DateTime.now();
    final pazartesi = bugun.subtract(Duration(days: bugun.weekday - 1));
    return List.generate(7, (i) => RutinHareketiModeli.tarihAnahtari(pazartesi.add(Duration(days: i))));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final uyelerAsync = ref.watch(rutinUyeleriSaglayici(rutin.id));
    final toplamGun = rutin.acilisindanBeriGecenGun > 0 ? rutin.acilisindanBeriGecenGun : 1;
    final aktifYarisVarMi = rutin.aktifYaris != null && rutin.aktifYaris!['tamamlandiMi'] != true;

    final birincil = UygulamaRenkleri.birincil(context);
    final kartZemin = UygulamaRenkleri.kartZemini(context);
    final arkaPlan = UygulamaRenkleri.arkaPlan(context);
    final metinBirincil = UygulamaRenkleri.metinBirincil(context);
    final metinIkincil = UygulamaRenkleri.metinIkincil(context);
    final kenarlik = UygulamaRenkleri.kenarlik(context);
    final kupaAltin = UygulamaRenkleri.kupa(context);
    final basari = UygulamaRenkleri.basariRengi(context);

    final haftaAnahtarlari = _buHaftaninGunAnahtarlari();

    return Container(
      color: arkaPlan,
      child: uyelerAsync.when(
        data: (uyeler) {
          if (uyeler.isEmpty) {
            return Center(
              child: Text('Henüz katılımcı bulunamadı.', style: TextStyle(color: metinIkincil)),
            );
          }

          final siraliUyeler = List.of(uyeler)
            ..sort((a, b) {
              if (aktifYarisVarMi) {
                final yarisFarki = b.yarisPuani.compareTo(a.yarisPuani);
                if (yarisFarki != 0) return yarisFarki;
              }
              final puanFarki = b.toplamPuan.compareTo(a.toplamPuan);
              if (puanFarki != 0) return puanFarki;
              return b.mevcutSeri.compareTo(a.mevcutSeri);
            });

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // PODYUM KARTI
              Container(
                padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      birincil,
                      birincil.withValues(alpha: 0.78),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: birincil.withValues(alpha: 0.25),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.emoji_events, color: kupaAltin, size: 22),
                        const SizedBox(width: 8),
                        Text(
                          aktifYarisVarMi ? 'YARIŞ LİDERLİK PODYUMU' : 'LİDERLİK PODYUMU',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                            letterSpacing: 0.8,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        if (siraliUyeler.length > 1)
                          _podyumBasamagi(siraliUyeler[1], 2, const Color(0xFF94A3B8), 75, aktifYarisVarMi),
                        if (siraliUyeler.isNotEmpty)
                          _podyumBasamagi(siraliUyeler[0], 1, kupaAltin, 100, aktifYarisVarMi),
                        if (siraliUyeler.length > 2)
                          _podyumBasamagi(siraliUyeler[2], 3, const Color(0xFFD97706), 65, aktifYarisVarMi),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              // DEVAMLILIK ORANI BAŞLIĞI
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Tüm Zamanlar Devamlılık Oranı',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                        color: metinBirincil,
                      ),
                    ),
                    Text(
                      'Açılıştan Beri $toplamGun Gün',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: birincil,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),

              // KATILIMCI ORAN & KUPA KARTLARI
              ...siraliUyeler.asMap().entries.map((entry) {
                final sira = entry.key + 1;
                final uye = entry.value;
                final tamamlanan = uye.tamamlananGunSayisi;
                final oranDouble = (tamamlanan / toplamGun).clamp(0.0, 1.0);
                final yuzde = (oranDouble * 100).toInt();

                return Card(
                  color: kartZemin,
                  margin: const EdgeInsets.symmetric(vertical: 5),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 26,
                              height: 26,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: sira <= 3 ? kupaAltin.withValues(alpha: 0.15) : birincil.withValues(alpha: 0.08),
                                shape: BoxShape.circle,
                              ),
                              child: Text(
                                '$sira',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                  color: sira <= 3 ? kupaAltin : metinBirincil,
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      '@${uye.gorunenAd}',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 14,
                                        color: metinBirincil,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  if (uye.kupaSayisi > 0) ...[
                                    const SizedBox(width: 6),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: kupaAltin.withValues(alpha: 0.16),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Text(
                                        '🏆 ${uye.kupaSayisi}',
                                        style: TextStyle(
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.bold,
                                          color: kupaAltin,
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            Text(
                              '$tamamlanan/$toplamGun Gün (%$yuzde)',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                                color: yuzde >= 80 ? basari : birincil,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: oranDouble,
                            minHeight: 6,
                            backgroundColor: birincil.withValues(alpha: 0.1),
                            valueColor: AlwaysStoppedAnimation<Color>(
                              yuzde >= 80 ? basari : birincil,
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              '🔥 ${uye.mevcutSeri} Gün Seri',
                              style: TextStyle(fontSize: 11, color: metinIkincil),
                            ),
                            Text(
                              aktifYarisVarMi
                                  ? '🏁 Yarış: ${uye.yarisPuani}P • Toplam: ${uye.toplamPuan}P'
                                  : '${uye.toplamPuan} Puan',
                              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: metinIkincil),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              }),

              const SizedBox(height: 22),

              // HAFTALIK DEVAMLILIK MATRİSİ (Pzt - Paz)
              Text(
                'Bu Haftanın Devamlılık Matrisi (Pzt - Paz)',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: metinBirincil),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: kartZemin,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: kenarlik),
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        const Expanded(flex: 3, child: SizedBox()),
                        ..._gunAdlari.map(
                          (g) => Expanded(
                            child: Text(
                              g,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.bold,
                                color: metinIkincil,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    ...siraliUyeler.map((uye) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 5),
                        child: Row(
                          children: [
                            Expanded(
                              flex: 3,
                              child: Text(
                                '@${uye.gorunenAd}',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: metinBirincil,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            ...haftaAnahtarlari.map((gunKey) {
                              final yaptiMi = uye.haftalikTamamlananGunler.contains(gunKey);
                              return Expanded(
                                child: Center(
                                  child: Container(
                                    width: 18,
                                    height: 18,
                                    decoration: BoxDecoration(
                                      color: yaptiMi ? basari : kenarlik.withValues(alpha: 0.4),
                                      borderRadius: BorderRadius.circular(5),
                                    ),
                                    child: yaptiMi
                                        ? const Icon(Icons.check, size: 12, color: Colors.white)
                                        : null,
                                  ),
                                ),
                              );
                            }),
                          ],
                        ),
                      );
                    }),
                  ],
                ),
              ),
              const SizedBox(height: 24),
            ],
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Hata: $e', style: TextStyle(color: metinIkincil))),
      ),
    );
  }

  Widget _podyumBasamagi(
    dynamic uye,
    int sira,
    Color renk,
    double yukseklik,
    bool yarisModu,
  ) {
    final gosterilenPuan = yarisModu ? uye.yarisPuani : uye.toplamPuan;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          '@${uye.gorunenAd}',
          style: const TextStyle(
            color: Colors.white,
            fontSize: 11,
            fontWeight: FontWeight.bold,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        if (uye.kupaSayisi > 0)
          Text(
            '🏆 ${uye.kupaSayisi}',
            style: const TextStyle(color: Colors.white70, fontSize: 10, fontWeight: FontWeight.bold),
          ),
        const SizedBox(height: 4),
        Container(
          width: 72,
          height: yukseklik,
          decoration: BoxDecoration(
            color: renk,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.15),
                blurRadius: 4,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          alignment: Alignment.center,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                '$sira',
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),
              Text(
                '${gosterilenPuan}P',
                style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  color: Colors.black54,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
