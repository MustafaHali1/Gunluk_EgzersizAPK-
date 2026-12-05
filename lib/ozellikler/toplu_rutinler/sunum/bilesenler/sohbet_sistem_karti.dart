// lib/ozellikler/toplu_rutinler/sunum/bilesenler/sohbet_sistem_karti.dart

import 'package:flutter/material.dart';
import '../../../../cekirdek/tema/uygulama_renkleri.dart';
import '../../alan/grup_mesaj_modeli.dart';

/// Sistem mesajları, yarış başlangıç duyuruları ve şampiyonluk kupa kartları için ortalanmış rozet bileşeni.
class SohbetSistemKarti extends StatelessWidget {
  final GrupMesajModeli mesaj;

  const SohbetSistemKarti({
    super.key,
    required this.mesaj,
  });

  @override
  Widget build(BuildContext context) {
    final kupaAltin = UygulamaRenkleri.kupa(context);
    final birincil = UygulamaRenkleri.birincil(context);
    final yukseltilmis = UygulamaRenkleri.yukseltilmisZemin(context);
    final kenarlik = UygulamaRenkleri.kenarlik(context);
    final metinBirincil = UygulamaRenkleri.metinBirincil(context);

    final bool kupaMi = mesaj.tur == 'kupa_duyurusu';
    final bool yarisMi = mesaj.tur == 'yaris_duyurusu';

    final Color cerceveRengi = kupaMi
        ? kupaAltin
        : (yarisMi ? kupaAltin.withValues(alpha: 0.6) : kenarlik);
    final Color zeminRengi = kupaMi
        ? kupaAltin.withValues(alpha: 0.16)
        : (yarisMi ? kupaAltin.withValues(alpha: 0.09) : yukseltilmis);

    return Center(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: zeminRengi,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: cerceveRengi, width: kupaMi ? 1.5 : 1),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (kupaMi)
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: Icon(Icons.emoji_events, color: kupaAltin, size: 20),
              )
            else if (yarisMi)
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: Icon(Icons.flag, color: kupaAltin, size: 18),
              )
            else
              Padding(
                padding: const EdgeInsets.only(right: 6),
                child: Icon(Icons.info_outline, color: birincil, size: 15),
              ),
            Flexible(
              child: Text(
                mesaj.metin,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: kupaMi ? 12.5 : 11.5,
                  fontWeight: kupaMi || yarisMi ? FontWeight.bold : FontWeight.w500,
                  color: metinBirincil,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
