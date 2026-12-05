// lib/ozellikler/toplu_rutinler/veri/yapay_zeka_dogrulama_servisi.dart

import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import '../../../cekirdek/hatalar/merkezi_kaydedici.dart';
import '../../../cekirdek/sabitler/gizli_anahtarlar.dart';

/// Fotoğraf doğrulama yolu (Yol 1: Doğal Nesne, Yol 2: Canlı Jest, Yol 3: Sosyal Onay).
enum DogrulamaYolu {
  dogalNesne,
  canliJest,
  sosyalOnay,
}

/// Yapay zeka fotoğraf analizi sonucunu temsil eden model.
class YapayZekaDogrulamaSonucu {
  final bool onaylandiMi;
  final bool eylemTespitEdildiMi;
  final bool jestTespitEdildiMi;
  final double guvenSkoru;
  final String aciklama;
  final bool sosyalFallbackMi;

  const YapayZekaDogrulamaSonucu({
    required this.onaylandiMi,
    required this.eylemTespitEdildiMi,
    required this.jestTespitEdildiMi,
    required this.guvenSkoru,
    required this.aciklama,
    this.sosyalFallbackMi = false,
  });

  factory YapayZekaDogrulamaSonucu.sosyalFallback(String aciklama) {
    return YapayZekaDogrulamaSonucu(
      onaylandiMi: true,
      eylemTespitEdildiMi: true,
      jestTespitEdildiMi: true,
      guvenSkoru: 0.85,
      aciklama: aciklama,
      sosyalFallbackMi: true,
    );
  }
}

/// Gemini Flash Multimodal API ile 3-Yol Doğrulama ve Masumiyet Karinesi uygulayan servis.
class YapayZekaDogrulamaServisi {
  /// Fotoğraf baytlarını seçilen doğrulama yoluna göre çelişkisiz şekilde inceler.
  Future<YapayZekaDogrulamaSonucu> fotografiDenetle({
    required Uint8List fotoBaytlari,
    required String rutinBasligi,
    required String gorevBasligi,
    required DogrulamaYolu yol,
    String? beklenenNesne,
    String? istenenJest,
  }) async {
    if (yol == DogrulamaYolu.sosyalOnay) {
      return YapayZekaDogrulamaSonucu.sosyalFallback(
        'Sosyal onay yoluyla grubun değerlendirmesine sunularak onaylandı ✅',
      );
    }

    final apiAnahtari = GizliAnahtarlar.geminiApiKey;
    if (apiAnahtari.isEmpty || apiAnahtari.contains('BURAYA')) {
      return YapayZekaDogrulamaSonucu.sosyalFallback(
        'Kanıt grubun denetimine bırakılarak onaylandı ✅',
      );
    }

    final url = Uri.parse(
      'https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent?key=$apiAnahtari',
    );

    final resimBase64 = base64Encode(fotoBaytlari);
    final komutIstemi = _promptOlustur(
      rutinBasligi: rutinBasligi,
      gorevBasligi: gorevBasligi,
      yol: yol,
      beklenenNesne: beklenenNesne,
      istenenJest: istenenJest,
    );

    final istekGovdesi = jsonEncode({
      "contents": [
        {
          "parts": [
            {"text": komutIstemi},
            {
              "inline_data": {
                "mime_type": "image/jpeg",
                "data": resimBase64,
              }
            }
          ]
        }
      ],
      "generationConfig": {
        "temperature": 0.1,
        "response_mime_type": "application/json",
      }
    });

    try {
      final yanit = await http
          .post(
            url,
            headers: {'Content-Type': 'application/json'},
            body: istekGovdesi,
          )
          .timeout(const Duration(seconds: 4));

      if (yanit.statusCode == 200) {
        final cozulmus = jsonDecode(yanit.body);
        final adayMetin = cozulmus['candidates']?[0]?['content']?['parts']?[0]?['text'] as String?;
        if (adayMetin != null) {
          final jsonSonuc = jsonDecode(adayMetin);
          final bool onaylandi = jsonSonuc['onaylandiMi'] as bool? ?? true;
          final double guven = (jsonSonuc['guvenSkoru'] as num?)?.toDouble() ?? 0.9;
          final String aciklama = jsonSonuc['aciklama'] as String? ?? 'Görev doğrulandı.';

          return YapayZekaDogrulamaSonucu(
            onaylandiMi: onaylandi,
            eylemTespitEdildiMi: onaylandi,
            jestTespitEdildiMi: onaylandi,
            guvenSkoru: guven,
            aciklama: aciklama,
          );
        }
      }

      return YapayZekaDogrulamaSonucu.sosyalFallback(
        'Yapay zeka meşgul, kanıt grubun denetimine bırakılarak onaylandı ✅',
      );
    } catch (hata, yiginIzi) {
      MerkeziKaydedici.hataYaz('Gemini Flash çağrısında hata, sosyal fallback devreye girdi', hata: hata, yiginIzi: yiginIzi);
      return YapayZekaDogrulamaSonucu.sosyalFallback(
        'Bağlantı zayıf, kanıt grubun denetimine bırakılarak onaylandı ✅',
      );
    }
  }

  String _promptOlustur({
    required String rutinBasligi,
    required String gorevBasligi,
    required DogrulamaYolu yol,
    String? beklenenNesne,
    String? istenenJest,
  }) {
    if (yol == DogrulamaYolu.dogalNesne) {
      return '''
Sen kullanıcı dostu, motive edici bir alışkanlık denetçisisin.
Kullanıcı "$rutinBasligi" rutinindeki "$gorevBasligi" görevi için doğal nesne/ortam fotoğrafı çekti.
Beklenen nesne veya ortam: "${beklenenNesne ?? gorevBasligi}".

KESİN KURALLAR (MASUMİYET KARİNESİ):
1. Kullanıcıdan el jesti veya selfie İSTEME. Sadece nesne/ortam fotoğrafı beklenmektedir.
2. Yalnızca fotoğraf %100 bariz hile ise (tamamen kapkara/kapatılmış kamera, boş düz tavan/duvar, başka ekrandan çekilmiş fotoğraf) "onaylandiMi": false dön.
3. Işık azsa, açı darsa veya emin olamıyorsan DAİMA "onaylandiMi": true dön. Asla bahane uydurma.

YALNIZCA geçerli JSON dön:
{
  "onaylandiMi": true,
  "guvenSkoru": 0.95,
  "aciklama": "Harika! Nesne başarıyla doğrulandı."
}
''';
    }

    return '''
Sen kullanıcı dostu, motive edici bir alışkanlık denetçisisin.
Kullanıcı "$rutinBasligi" rutinindeki "$gorevBasligi" görevini BİTİRDİKTEN SONRA kanıt olarak canlı el pozu/selfie çekti.
İstenen canlı poz: "${istenenJest ?? '✌️ Zafer Pozu / El İşareti'}".

KESİN KURALLAR (MASUMİYET KARİNESİ):
1. Fotoğrafta kullanıcının "$gorevBasligi" hareketini o anda yapıyor olmasını KESİNLİKLE ARAMA! ("squat yapmıyor", "spor ortamı değil" gibi bahanelerle ASLA reddetme!)
2. Kullanıcının sadece canlı bir el/yüz/poz çektiğini doğrula. Kameranın önü kapalı değilse, kapkara ekran, boş tavan/duvar veya başka bir ekrandan çekilmiş sahte fotoğraf değilse DAİMA ONAYLA.
3. Şüphede kaldığın, bulanık veya kısmi kadraj olan her durumda DAİMA "onaylandiMi": true dön.

YALNIZCA geçerli JSON dön:
{
  "onaylandiMi": true,
  "guvenSkoru": 0.95,
  "aciklama": "Harika poz! Görev başarıyla doğrulandı."
}
''';
  }
}
