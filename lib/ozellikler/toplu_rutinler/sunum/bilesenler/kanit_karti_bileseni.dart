// lib/ozellikler/toplu_rutinler/sunum/bilesenler/kanit_karti_bileseni.dart

import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../../../../cekirdek/tema/uygulama_renkleri.dart';
import '../../alan/grup_mesaj_modeli.dart';

/// Sade, fotoğraf odaklı ve yazı kalabalığından arındırılmış kanıt kartı.
/// Hem bulut URL'lerini (https://) hem Base64 veri URI'lerini (data:image/) destekler.
class KanitKartiBileseni extends StatelessWidget {
  final GrupMesajModeli mesaj;
  final String mevcutKullaniciId;
  final Function(String emoji) onTepkiVer;

  const KanitKartiBileseni({
    super.key,
    required this.mesaj,
    required this.mevcutKullaniciId,
    required this.onTepkiVer,
  });

  Widget _gorselOlustur(BuildContext context, String fotoUrl, Color kenarlik, Color metinIkincil) {
    if (fotoUrl.startsWith('data:image/')) {
      try {
        final virgulIndeks = fotoUrl.indexOf(',');
        if (virgulIndeks != -1) {
          final Uint8List baytlar = base64Decode(fotoUrl.substring(virgulIndeks + 1));
          return Image.memory(
            baytlar,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => _bozukGorsel(kenarlik, metinIkincil),
          );
        }
      } catch (_) {
        return _bozukGorsel(kenarlik, metinIkincil);
      }
    }

    return Image.network(
      fotoUrl,
      fit: BoxFit.cover,
      loadingBuilder: (context, child, progress) {
        if (progress == null) return child;
        return const Center(child: CircularProgressIndicator());
      },
      errorBuilder: (_, _, _) => _bozukGorsel(kenarlik, metinIkincil),
    );
  }

  Widget _bozukGorsel(Color kenarlik, Color metinIkincil) {
    return Container(
      color: kenarlik,
      child: Center(
        child: Icon(Icons.broken_image_outlined, size: 40, color: metinIkincil),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final kanit = mesaj.kanit;
    if (kanit == null) return const SizedBox.shrink();

    final kartZemin = UygulamaRenkleri.kartZemini(context);
    final yukseltilmis = UygulamaRenkleri.yukseltilmisZemin(context);
    final metinBirincil = UygulamaRenkleri.metinBirincil(context);
    final metinIkincil = UygulamaRenkleri.metinIkincil(context);
    final basari = UygulamaRenkleri.basariRengi(context);
    final kenarlik = UygulamaRenkleri.kenarlik(context);

    final sosyalOnayMi = kanit.kanitTuru == 'sosyal_fallback';
    final kisaRozet = kanit.kanitDamgasi.isNotEmpty
        ? kanit.kanitDamgasi
        : kanit.istenenDinamikPoz;

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 14),
      decoration: BoxDecoration(
        color: kartZemin,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: kenarlik, width: 1),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ÜST SATIR: Avatar + Kullanıcı Adı + Tek Kısa Onay Rozeti
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: [
                CircleAvatar(
                  backgroundColor: basari.withValues(alpha: 0.16),
                  radius: 16,
                  child: Text(
                    kanit.kullaniciAdi.isNotEmpty ? kanit.kullaniciAdi[0].toUpperCase() : 'U',
                    style: TextStyle(color: basari, fontWeight: FontWeight.bold, fontSize: 13),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '@${kanit.kullaniciAdi}',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5, color: metinBirincil),
                      ),
                      Text(
                        kanit.rutinBasligi,
                        style: TextStyle(color: metinIkincil, fontSize: 11.5),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: basari.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        sosyalOnayMi ? Icons.groups : Icons.auto_awesome,
                        color: basari,
                        size: 13,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        sosyalOnayMi ? 'Sosyal Onay' : 'AI Onaylı',
                        style: TextStyle(color: basari, fontSize: 10.5, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // BÜYÜK KANIT FOTOĞRAFI
          if (kanit.fotoUrl.isNotEmpty)
            AspectRatio(
              aspectRatio: 4 / 3,
              child: _gorselOlustur(context, kanit.fotoUrl, kenarlik, metinIkincil),
            ),

          // ALT SATIR: Tek Kısa Damga + Emoji Tepkileri
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (kisaRozet.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    margin: const EdgeInsets.only(bottom: 8),
                    decoration: BoxDecoration(
                      color: yukseltilmis,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      kisaRozet,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: metinIkincil,
                      ),
                    ),
                  ),
                Row(
                  children: [
                    _tepkiButonu(context, '👏', mesaj.tepkiler['👏'] ?? []),
                    const SizedBox(width: 8),
                    _tepkiButonu(context, '🔥', mesaj.tepkiler['🔥'] ?? []),
                    const SizedBox(width: 8),
                    _tepkiButonu(context, '💪', mesaj.tepkiler['💪'] ?? []),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _tepkiButonu(BuildContext context, String emoji, List<String> birakanlar) {
    final benBiraktim = birakanlar.contains(mevcutKullaniciId);
    final kupaAltin = UygulamaRenkleri.kupa(context);
    final kenarlik = UygulamaRenkleri.kenarlik(context);
    final metinBirincil = UygulamaRenkleri.metinBirincil(context);

    return InkWell(
      onTap: () => onTepkiVer(emoji),
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: benBiraktim ? kupaAltin.withValues(alpha: 0.2) : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: benBiraktim ? kupaAltin : kenarlik,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(emoji, style: const TextStyle(fontSize: 14)),
            if (birakanlar.isNotEmpty) ...[
              const SizedBox(width: 4),
              Text(
                '${birakanlar.length}',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: benBiraktim ? FontWeight.bold : FontWeight.normal,
                  color: metinBirincil,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
