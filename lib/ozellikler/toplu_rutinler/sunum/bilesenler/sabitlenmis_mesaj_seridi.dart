// lib/ozellikler/toplu_rutinler/sunum/bilesenler/sabitlenmis_mesaj_seridi.dart

import 'package:flutter/material.dart';
import '../../../../cekirdek/tema/uygulama_renkleri.dart';

/// WhatsApp tarzında dikey vurgu çizgili, @gonderen + tek satır önizlemeli sabitlenmiş mesaj şeridi.
class SabitlenmisMesajSeridi extends StatelessWidget {
  final Map<String, dynamic>? sabitlenmisMesaj;
  final VoidCallback? onTiklandi;
  final VoidCallback? onKaldirTiklandi;

  const SabitlenmisMesajSeridi({
    super.key,
    required this.sabitlenmisMesaj,
    this.onTiklandi,
    this.onKaldirTiklandi,
  });

  @override
  Widget build(BuildContext context) {
    if (sabitlenmisMesaj == null) return const SizedBox.shrink();

    final gonderen = sabitlenmisMesaj!['gonderenKullaniciAdi'] as String? ?? 'Yönetici';
    final metin = sabitlenmisMesaj!['metin'] as String? ?? '';

    final birincil = UygulamaRenkleri.birincil(context);
    final kartZemin = UygulamaRenkleri.kartZemini(context);
    final metinBirincil = UygulamaRenkleri.metinBirincil(context);
    final metinIkincil = UygulamaRenkleri.metinIkincil(context);
    final kenarlik = UygulamaRenkleri.kenarlik(context);

    return Container(
      decoration: BoxDecoration(
        color: kartZemin,
        border: Border(
          bottom: BorderSide(color: kenarlik, width: 1),
        ),
      ),
      child: InkWell(
        onTap: onTiklandi,
        child: IntrinsicHeight(
          child: Row(
            children: [
              // WhatsApp tarzı sol dikey vurgu çizgisi
              Container(width: 4, color: birincil),
              const SizedBox(width: 10),
              Icon(Icons.push_pin, size: 17, color: birincil),
              const SizedBox(width: 10),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Sabitlenen Mesaj • @$gonderen',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: birincil,
                        ),
                      ),
                      const SizedBox(height: 1),
                      Text(
                        metin,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 12.5, color: metinBirincil),
                      ),
                    ],
                  ),
                ),
              ),
              if (onKaldirTiklandi != null)
                IconButton(
                  icon: Icon(Icons.close, size: 17, color: metinIkincil),
                  onPressed: onKaldirTiklandi,
                  tooltip: 'Sabitlemeyi Kaldır',
                ),
            ],
          ),
        ),
      ),
    );
  }
}
