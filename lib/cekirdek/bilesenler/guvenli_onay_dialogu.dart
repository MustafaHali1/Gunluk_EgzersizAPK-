// lib/cekirdek/bilesenler/guvenli_onay_dialogu.dart

import 'package:flutter/material.dart';
import '../tema/uygulama_renkleri.dart';

/// Uygulama genelinde kritik ve geri dönüşü olmayan işlemler için
/// Tek Onay veya 2 Aşamalı Çift Onay sunan ortak güvenlik bileşeni.
class GuvenliOnayDialogu {
  GuvenliOnayDialogu._();

  /// Tek aşamalı güvenli onay dialogu.
  static Future<bool> onayIste(
    BuildContext context, {
    required String baslik,
    required String mesaj,
    String onayMetni = 'Onayla',
    String vazgecMetni = 'Vazgeç',
    bool tehlikeliMi = false,
  }) async {
    final kartZemin = UygulamaRenkleri.kartZemini(context);
    final metinBirincil = UygulamaRenkleri.metinBirincil(context);
    final metinIkincil = UygulamaRenkleri.metinIkincil(context);
    final birincil = UygulamaRenkleri.birincil(context);
    final birincilMetin = UygulamaRenkleri.birincilUzeriMetin(context);
    final tehlike = UygulamaRenkleri.tehlikeRengi(context);

    final sonuc = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: kartZemin,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          baslik,
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17, color: metinBirincil),
        ),
        content: Text(
          mesaj,
          style: TextStyle(color: metinIkincil, fontSize: 13.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(vazgecMetni, style: TextStyle(color: metinIkincil)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: tehlikeliMi ? tehlike : birincil,
              foregroundColor: tehlikeliMi ? Colors.white : birincilMetin,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            child: Text(onayMetni, style: const TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
    return sonuc == true;
  }

  /// 2 aşamalı Çift Onay dialogu (Veri sıfırlama, rutin silme, üyelikten çıkma/atma).
  static Future<bool> ciftOnayIste(
    BuildContext context, {
    required String ilkBaslik,
    required String ilkMesaj,
    required String ikinciBaslik,
    required String ikinciMesaj,
    String ilkOnayMetni = 'Devam Et',
    String sonOnayMetni = 'Kalıcı Olarak Onayla',
  }) async {
    final ilkOnay = await onayIste(
      context,
      baslik: '$ilkBaslik (1/2)',
      mesaj: ilkMesaj,
      onayMetni: ilkOnayMetni,
      tehlikeliMi: true,
    );
    if (!ilkOnay || !context.mounted) return false;

    final ikinciOnay = await onayIste(
      context,
      baslik: '$ikinciBaslik (2/2)',
      mesaj: ikinciMesaj,
      onayMetni: sonOnayMetni,
      tehlikeliMi: true,
    );
    return ikinciOnay;
  }
}
