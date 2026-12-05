// lib/ozellikler/toplu_rutinler/sunum/bilesenler/yaris_baslatma_dialogu.dart

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../cekirdek/tema/uygulama_renkleri.dart';
import '../kontrolculer/rutin_yaris_kontrolcusu.dart';

/// Ayarlanabilir süreli (7/10/14/30 veya özel gün) yarış başlatma penceresi.
/// Renkler doğrudan UygulamaRenkleri sınıfından çağrılır.
class YarisBaslatmaDialogu extends ConsumerStatefulWidget {
  final String rutinId;

  const YarisBaslatmaDialogu({
    super.key,
    required this.rutinId,
  });

  static Future<void> goster(BuildContext context, {required String rutinId}) {
    return showDialog<void>(
      context: context,
      builder: (_) => YarisBaslatmaDialogu(rutinId: rutinId),
    );
  }

  @override
  ConsumerState<YarisBaslatmaDialogu> createState() => _YarisBaslatmaDialoguState();
}

class _YarisBaslatmaDialoguState extends ConsumerState<YarisBaslatmaDialogu> {
  final _baslikDenetleyici = TextEditingController(text: '10 Günlük Meydan Okuma');
  final _ozelGunDenetleyici = TextEditingController(text: '21');
  int _secilenGun = 10;
  bool _ozelGunSecili = false;
  bool _yukleniyor = false;

  @override
  void dispose() {
    _baslikDenetleyici.dispose();
    _ozelGunDenetleyici.dispose();
    super.dispose();
  }

  Future<void> _baslat() async {
    int gun = _secilenGun;
    if (_ozelGunSecili) {
      final girilen = int.tryParse(_ozelGunDenetleyici.text.trim()) ?? 0;
      if (girilen < 1 || girilen > 365) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Özel gün sayısı 1 ile 365 arasında olmalıdır.')),
        );
        return;
      }
      gun = girilen;
    }

    final baslik = _baslikDenetleyici.text.trim().isEmpty
        ? '$gun Günlük Yarış'
        : _baslikDenetleyici.text.trim();

    setState(() => _yukleniyor = true);
    await ref.read(rutinYarisKontrolcusuSaglayici).yarisBaslat(
          rutinId: widget.rutinId,
          baslik: baslik,
          gunSayisi: gun,
          hedefPuan: gun * 50,
        );

    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final birincil = UygulamaRenkleri.birincil(context);
    final birincilMetin = UygulamaRenkleri.birincilUzeriMetin(context);
    final kartZemin = UygulamaRenkleri.kartZemini(context);
    final yukseltilmis = UygulamaRenkleri.yukseltilmisZemin(context);
    final kenarlik = UygulamaRenkleri.kenarlik(context);
    final metinBirincil = UygulamaRenkleri.metinBirincil(context);
    final metinIkincil = UygulamaRenkleri.metinIkincil(context);

    return AlertDialog(
      backgroundColor: kartZemin,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Row(
        children: [
          Icon(Icons.emoji_events_outlined, color: birincil),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Yeni Süreli Yarış Başlat 🏁',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: metinBirincil),
            ),
          ),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _baslikDenetleyici,
              style: TextStyle(color: metinBirincil),
              decoration: const InputDecoration(labelText: 'Yarış Başlığı'),
            ),
            const SizedBox(height: 14),
            Text(
              'Yarış Süresi Seç:',
              style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12, color: metinIkincil),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ...[7, 10, 14, 30].map((gun) {
                  final secili = !_ozelGunSecili && _secilenGun == gun;
                  return ChoiceChip(
                    label: Text('$gun Gün'),
                    selected: secili,
                    selectedColor: birincil,
                    backgroundColor: yukseltilmis,
                    side: BorderSide(color: secili ? birincil : kenarlik),
                    labelStyle: TextStyle(
                      color: secili ? birincilMetin : metinBirincil,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                    onSelected: (_) => setState(() {
                      _ozelGunSecili = false;
                      _secilenGun = gun;
                      _baslikDenetleyici.text = '$gun Günlük Meydan Okuma';
                    }),
                  );
                }),
                ChoiceChip(
                  label: const Text('Özel Gün ✏️'),
                  selected: _ozelGunSecili,
                  selectedColor: birincil,
                  backgroundColor: yukseltilmis,
                  side: BorderSide(color: _ozelGunSecili ? birincil : kenarlik),
                  labelStyle: TextStyle(
                    color: _ozelGunSecili ? birincilMetin : metinBirincil,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                  onSelected: (_) => setState(() => _ozelGunSecili = true),
                ),
              ],
            ),
            if (_ozelGunSecili) ...[
              const SizedBox(height: 12),
              TextField(
                controller: _ozelGunDenetleyici,
                keyboardType: TextInputType.number,
                style: TextStyle(color: metinBirincil, fontWeight: FontWeight.bold),
                decoration: const InputDecoration(
                  labelText: 'Gün Sayısı (1 - 365)',
                  hintText: 'örn: 5, 12, 21',
                ),
              ),
            ],
            const SizedBox(height: 10),
            Text(
              'Not: Süre bitince rutin kapanmaz; en çok yarış puanı toplayan +1 Kupa 🏆 kazanır.',
              style: TextStyle(fontSize: 11, color: metinIkincil),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _yukleniyor ? null : () => Navigator.pop(context),
          child: Text('Vazgeç', style: TextStyle(color: metinIkincil)),
        ),
        ElevatedButton(
          onPressed: _yukleniyor ? null : _baslat,
          style: ElevatedButton.styleFrom(
            backgroundColor: birincil,
            foregroundColor: birincilMetin,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
          child: _yukleniyor
              ? SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2, color: birincilMetin),
                )
              : const Text('Başlat 🚀', style: TextStyle(fontWeight: FontWeight.bold)),
        ),
      ],
    );
  }
}
