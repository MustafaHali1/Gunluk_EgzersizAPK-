// lib/cekirdek/bildirim_sistemi/sunum/bilesenler/bildirim_kutusu_sayfasi.dart

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../ozellikler/toplu_rutinler/sunum/kontrolculer/grup_kontrolcusu.dart';
import '../../../sabitler/uygulama_sabitleri.dart' show UygulamaSabitleri;
import '../../../tema/uygulama_renkleri.dart';
import '../../alan/bildirim_olayi_modeli.dart';
import '../bildirim_merkezi_kontrolcusu.dart';

/// Üst çubukta okunmamış rozetiyle görünen 🔔 bildirim kutusu butonu.
class BildirimZiliButonu extends ConsumerWidget {
  const BildirimZiliButonu({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final okunmamis = ref.watch(okunmamisBildirimSayisiSaglayici);
    return IconButton(
      tooltip: 'Bildirim Kutusu',
      onPressed: () => BildirimKutusuSayfasi.goster(context),
      icon: Badge(
        isLabelVisible: okunmamis > 0,
        label: Text(okunmamis > 9 ? '9+' : '$okunmamis'),
        child: const Icon(Icons.notifications_outlined),
      ),
    );
  }
}

/// Telefon bildirim tepsisinden silinse bile kaçırılmayan uygulama içi bildirim kutusu.
class BildirimKutusuSayfasi extends ConsumerWidget {
  const BildirimKutusuSayfasi({super.key});

  static Future<void> goster(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => const SizedBox(
        height: 520,
        child: BildirimKutusuSayfasi(),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final kutuAsync = ref.watch(bildirimKutusuSaglayici);
    final birincil = UygulamaRenkleri.birincil(context);
    final metinBirincil = UygulamaRenkleri.metinBirincil(context);
    final metinIkincil = UygulamaRenkleri.metinIkincil(context);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 12, 8),
          child: Row(
            children: [
              Icon(Icons.notifications_active_outlined, color: birincil),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Bildirim Kutusu',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: metinBirincil,
                  ),
                ),
              ),
              TextButton(
                onPressed: () async {
                  final uid = await ref.read(mevcutKullaniciIdSaglayici.future);
                  await ref
                      .read(bildirimKutusuDeposuSaglayici)
                      .tumunuOkunduYap(uid);
                },
                child: const Text('Tümünü Oku'),
              ),
            ],
          ),
        ),
        const Divider(height: 1),
        Expanded(
          child: kutuAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (_, _) => Center(
              child: Text(
                'Bildirimler yüklenemedi',
                style: TextStyle(color: metinIkincil),
              ),
            ),
            data: (liste) {
              if (liste.isEmpty) {
                return Center(
                  child: Text(
                    'Henüz yeni bildirimin yok.',
                    style: TextStyle(color: metinIkincil),
                  ),
                );
              }
              return ListView.separated(
                itemCount: liste.length,
                separatorBuilder: (_, _) => const Divider(height: 1),
                itemBuilder: (ctx, i) {
                  final olay = liste[i];
                  return ListTile(
                    leading: CircleAvatar(
                      backgroundColor: olay.okunduMu
                          ? metinIkincil.withValues(alpha: 0.12)
                          : birincil.withValues(alpha: 0.18),
                      child: Icon(
                        _ikonSec(olay.tur),
                        color: olay.okunduMu ? metinIkincil : birincil,
                        size: 20,
                      ),
                    ),
                    title: Text(
                      olay.baslik.isNotEmpty ? olay.baslik : olay.rutinAdi,
                      style: TextStyle(
                        fontWeight:
                            olay.okunduMu ? FontWeight.normal : FontWeight.bold,
                        color: metinBirincil,
                      ),
                    ),
                    subtitle: Text(
                      olay.icerik,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: metinIkincil, fontSize: 13),
                    ),
                    trailing: olay.okunduMu
                        ? null
                        : Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              color: birincil,
                              shape: BoxShape.circle,
                            ),
                          ),
                    onTap: () {
                      Navigator.of(ctx).pop();
                      ref.read(bildirimMotoruSaglayici).okunduTemizle(olay.rutinId);
                      final uri = Uri(
                        path: UygulamaSabitleri.rotaTopluRutinler,
                        queryParameters: {
                          'rutinId': olay.rutinId,
                          'sekme': olay.hedefSekme,
                        },
                      ).toString();
                      ctx.go(uri);
                    },
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }

  IconData _ikonSec(BildirimTuru tur) {
    return switch (tur) {
      BildirimTuru.sohbetMesaji => Icons.chat_bubble_outline,
      BildirimTuru.kanitPaylasimi => Icons.photo_camera_outlined,
      BildirimTuru.tepki => Icons.local_fire_department_outlined,
      BildirimTuru.yarisDuyurusu => Icons.emoji_events_outlined,
      BildirimTuru.seriUyarisi => Icons.bolt_outlined,
    };
  }
}
