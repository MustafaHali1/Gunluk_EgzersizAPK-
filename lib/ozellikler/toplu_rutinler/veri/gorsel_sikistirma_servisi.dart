// lib/ozellikler/toplu_rutinler/veri/gorsel_sikistirma_servisi.dart

import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;

class _SikistirmaParametresi {
  final Uint8List baytlar;
  final int maxGenislik;
  final int kalite;

  const _SikistirmaParametresi({
    required this.baytlar,
    required this.maxGenislik,
    required this.kalite,
  });
}

Uint8List _izoleSikistir(_SikistirmaParametresi param) {
  final cozulmus = img.decodeImage(param.baytlar);
  if (cozulmus == null) return param.baytlar;

  final olceklenmis = cozulmus.width > param.maxGenislik
      ? img.copyResize(cozulmus, width: param.maxGenislik)
      : cozulmus;

  return Uint8List.fromList(img.encodeJpg(olceklenmis, quality: param.kalite));
}

/// Çekilen kanıt fotoğraflarını UI iş parçacığını dondurmadan ~40-50 KB boyutuna indirir.
class GorselSikistirmaServisi {
  static Future<Uint8List> fotografiSikistir(
    Uint8List hamBaytlar, {
    int maxGenislik = 512,
    int kalite = 72,
  }) async {
    try {
      return await compute(
        _izoleSikistir,
        _SikistirmaParametresi(
          baytlar: hamBaytlar,
          maxGenislik: maxGenislik,
          kalite: kalite,
        ),
      );
    } catch (_) {
      return hamBaytlar;
    }
  }

  /// Supabase yüklemesi başarısız olursa fotoğrafın kaybolmaması için
  /// 320px / %60 JPEG (~15-20 KB) base64 veri URI'si üretir.
  static Future<String> base64VeriUriUret(Uint8List baytlar) async {
    final kucukBaytlar = await fotografiSikistir(
      baytlar,
      maxGenislik: 320,
      kalite: 60,
    );
    return 'data:image/jpeg;base64,${base64Encode(kucukBaytlar)}';
  }
}
