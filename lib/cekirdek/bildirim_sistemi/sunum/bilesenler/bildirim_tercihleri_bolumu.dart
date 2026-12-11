// lib/cekirdek/bildirim_sistemi/sunum/bilesenler/bildirim_tercihleri_bolumu.dart

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../tema/uygulama_renkleri.dart';
import '../../veri/pil_optimizasyon_servisi.dart';
import '../bildirim_merkezi_kontrolcusu.dart';

/// Ayarlar ekranı için kanal bazlı bildirim, gece sessizliği ve OEM pil kısıtlaması kartı.
class BildirimTercihleriBolumu extends ConsumerStatefulWidget {
  const BildirimTercihleriBolumu({super.key});

  @override
  ConsumerState<BildirimTercihleriBolumu> createState() =>
      _BildirimTercihleriBolumuState();
}

class _BildirimTercihleriBolumuState
    extends ConsumerState<BildirimTercihleriBolumu> {
  bool _pilKisitlamasiYok = true;

  @override
  void initState() {
    super.initState();
    _pilDurumunuKontrolEt();
  }

  Future<void> _pilDurumunuKontrolEt() async {
    final durum = await PilOptimizasyonServisi.kisitlamaYokMu();
    if (mounted) setState(() => _pilKisitlamasiYok = durum);
  }

  @override
  Widget build(BuildContext context) {
    final tercihAsync = ref.watch(bildirimTercihiKontrolcusuSaglayici);
    final birincil = UygulamaRenkleri.birincil(context);
    const tehlike = UygulamaRenkleri.tehlike;
    final metinBirincil = UygulamaRenkleri.metinBirincil(context);
    final metinIkincil = UygulamaRenkleri.metinIkincil(context);

    return tercihAsync.when(
      loading: () => const SizedBox.shrink(),
      error: (_, _) => const SizedBox.shrink(),
      data: (tercih) {
        final kontrolcu =
            ref.read(bildirimTercihiKontrolcusuSaglayici.notifier);
        return Card(
          margin: const EdgeInsets.symmetric(vertical: 8),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Bildirim Kanalları & Teslimat',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                    color: metinBirincil,
                  ),
                ),
                const SizedBox(height: 6),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Sohbet Mesajları'),
                  value: tercih.kanalSohbetAcik,
                  onChanged: (v) =>
                      kontrolcu.guncelle(tercih.kopyala(kanalSohbetAcik: v)),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Kanıtlar & Tepkiler'),
                  value: tercih.kanalKanitAcik,
                  onChanged: (v) =>
                      kontrolcu.guncelle(tercih.kopyala(kanalKanitAcik: v)),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Yarış & Liderlik Duyuruları'),
                  value: tercih.kanalYarisAcik,
                  onChanged: (v) =>
                      kontrolcu.guncelle(tercih.kopyala(kanalYarisAcik: v)),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Gece Sessizliği (22:00 - 08:00)'),
                  value: tercih.geceSessizligiAcik,
                  onChanged: (v) => kontrolcu
                      .guncelle(tercih.kopyala(geceSessizligiAcik: v)),
                ),
                const Divider(),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    _pilKisitlamasiYok
                        ? Icons.verified_outlined
                        : Icons.battery_alert_outlined,
                    color: _pilKisitlamasiYok ? birincil : tehlike,
                  ),
                  title: const Text('Arka Plan Pil İzni (Xiaomi / Samsung)'),
                  subtitle: Text(
                    _pilKisitlamasiYok
                        ? 'Pil kısıtlaması yok — bildirimler anlık gelir.'
                        : 'Bildirimlerin gecikmemesi için pil kısıtlamasını kapat.',
                    style: TextStyle(
                      fontSize: 12,
                      color: _pilKisitlamasiYok ? metinIkincil : tehlike,
                    ),
                  ),
                  trailing: TextButton(
                    onPressed: () async {
                      await PilOptimizasyonServisi.ayarlariAc();
                      await Future.delayed(const Duration(seconds: 1));
                      await _pilDurumunuKontrolEt();
                    },
                    child: const Text('Ayarla'),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Tek bir rutini süreli veya süresiz sessize almak için diyalog.
class RutinSessizeAlDialogu {
  static Future<void> goster(
    BuildContext context,
    WidgetRef ref, {
    required String rutinId,
    required bool suAnSessizde,
  }) async {
    final kontrolcu = ref.read(bildirimTercihiKontrolcusuSaglayici.notifier);
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Bildirimleri Sessize Al'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.schedule),
              title: const Text('8 Saat Sessize Al'),
              onTap: () async {
                Navigator.of(ctx).pop();
                await kontrolcu.rutinSessizeAl(
                  rutinId: rutinId,
                  bitisTarihi: DateTime.now().add(const Duration(hours: 8)),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.date_range),
              title: const Text('1 Hafta Sessize Al'),
              onTap: () async {
                Navigator.of(ctx).pop();
                await kontrolcu.rutinSessizeAl(
                  rutinId: rutinId,
                  bitisTarihi: DateTime.now().add(const Duration(days: 7)),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.notifications_off_outlined),
              title: const Text('Her Zaman Sessiz'),
              onTap: () async {
                Navigator.of(ctx).pop();
                await kontrolcu.rutinSessizeAl(rutinId: rutinId);
              },
            ),
            if (suAnSessizde)
              ListTile(
                leading: const Icon(Icons.notifications_active_outlined),
                title: const Text('Bildirimleri Tekrar Aç'),
                onTap: () async {
                  Navigator.of(ctx).pop();
                  await kontrolcu.rutinSessizdenCikar(rutinId);
                },
              ),
          ],
        ),
      ),
    );
  }
}
