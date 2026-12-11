// lib/cekirdek/bildirim_sistemi/veri/sunucu_push_tetikleyici.dart

import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../hatalar/merkezi_kaydedici.dart';
import '../../sabitler/gizli_anahtarlar.dart';
import '../alan/bildirim_olayi_modeli.dart';

/// İstemci tarafından olay üretildiğinde Supabase `bildirim-dagit` Edge Function'ını tetikler.
/// Üye bulma, sessiz/gece filtreleme, bildirim kutusuna yazma ve ölü token temizliği sunucuda yapılır.
class SunucuPushTetikleyici {
  static Future<void> olayGonder({
    required BildirimTuru tur,
    required String rutinId,
    required String rutinAdi,
    required String gonderenId,
    required String gonderenAdi,
    required String icerik,
    String hedefSekme = 'sohbet',
  }) async {
    if (rutinId.isEmpty || icerik.trim().isEmpty) return;

    try {
      final uri = Uri.parse(
        '${GizliAnahtarlar.supabaseUrl}/functions/v1/bildirim-dagit',
      );
      await http
          .post(
            uri,
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer ${GizliAnahtarlar.supabaseAnonKey}',
              'apikey': GizliAnahtarlar.supabaseAnonKey,
            },
            body: jsonEncode({
              'tur': tur.name,
              'rutinId': rutinId,
              'rutinAdi': rutinAdi,
              'gonderenId': gonderenId,
              'gonderenAdi': gonderenAdi,
              'icerik': icerik,
              'hedefSekme': hedefSekme,
            }),
          )
          .timeout(const Duration(seconds: 6));
    } catch (e) {
      MerkeziKaydedici.bilgiYaz('Sunucu push tetikleme atlandı: $e');
    }
  }
}
