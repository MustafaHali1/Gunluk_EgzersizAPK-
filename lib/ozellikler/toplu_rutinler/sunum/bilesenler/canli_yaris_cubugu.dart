// lib/ozellikler/toplu_rutinler/sunum/bilesenler/canli_yaris_cubugu.dart

import 'package:flutter/material.dart';
import '../../../../cekirdek/tema/uygulama_renkleri.dart';
import '../kontrolculer/rutin_yaris_kontrolcusu.dart';

/// Rutin detayında ve sohbetin en tepesinde sabit kalan canlı yarış panosu.
/// Canlı lideri, kalan süreyi gösterir ve dokunulunca Liderlik sekmesine götürür.
class CanliYarisCubugu extends StatelessWidget {
  final Map<String, dynamic>? yarisVerisi;
  final String? liderAdi;
  final int? liderPuani;
  final VoidCallback onYarisBaslatTiklandi;
  final VoidCallback? onLiderligeGitTiklandi;

  const CanliYarisCubugu({
    super.key,
    required this.yarisVerisi,
    this.liderAdi,
    this.liderPuani,
    required this.onYarisBaslatTiklandi,
    this.onLiderligeGitTiklandi,
  });

  @override
  Widget build(BuildContext context) {
    final kupaAltin = UygulamaRenkleri.kupa(context);
    final kartZemin = UygulamaRenkleri.kartZemini(context);
    final metinBirincil = UygulamaRenkleri.metinBirincil(context);
    final kenarlik = UygulamaRenkleri.kenarlik(context);

    if (yarisVerisi == null) {
      return Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: kartZemin,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: kenarlik),
        ),
        child: Row(
          children: [
            const Text('🏆', style: TextStyle(fontSize: 20)),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Şu an aktif bir yarış yok. Arkadaşlarına meydan oku!',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: metinBirincil),
              ),
            ),
            const SizedBox(width: 8),
            ElevatedButton(
              onPressed: onYarisBaslatTiklandi,
              style: ElevatedButton.styleFrom(
                backgroundColor: kupaAltin,
                foregroundColor: Colors.black87,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                textStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              child: const Text('Yarış Başlat 🏁'),
            ),
          ],
        ),
      );
    }

    final baslik = yarisVerisi!['baslik'] as String? ?? 'Süreli Yarış';
    final kalanSure = RutinYarisKontrolcusu.kalanSureMetni(yarisVerisi);
    final liderMetni = (liderAdi != null && liderAdi!.isNotEmpty)
        ? ' • Lider: @$liderAdi 🥇 (${liderPuani ?? 0}P)'
        : '';

    return InkWell(
      onTap: onLiderligeGitTiklandi,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              kupaAltin,
              kupaAltin.withValues(alpha: 0.85),
            ],
          ),
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: kupaAltin.withValues(alpha: 0.25),
              blurRadius: 6,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          children: [
            const Text('🏁', style: TextStyle(fontSize: 22)),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    baslik,
                    style: const TextStyle(
                      color: Colors.black87,
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    '$kalanSure$liderMetni',
                    style: const TextStyle(
                      color: Colors.black87,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(6),
              ),
              child: const Text(
                'Podyum ➔',
                style: TextStyle(color: Colors.black87, fontSize: 11, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
