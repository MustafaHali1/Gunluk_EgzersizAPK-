// lib/ozellikler/toplu_rutinler/sunum/bilesenler/gorev_ekle_duzenle_dialogu.dart

import 'package:flutter/material.dart';
import '../../../../cekirdek/tema/uygulama_renkleri.dart';
import '../../alan/rutin_hareketi_modeli.dart';

/// Yeni görev ekleme veya mevcut görevi düzenleme için ortak temiz dialog bileşeni.
/// Süre/tekrar hedef değeri, puan ve fotoğraflı kanıt zorunluluğu seçimlerini içerir.
class GorevEkleDuzenleDialogu extends StatefulWidget {
  final RutinHareketiModeli? mevcutHareket;
  final int siraIndeksi;

  const GorevEkleDuzenleDialogu({
    super.key,
    this.mevcutHareket,
    required this.siraIndeksi,
  });

  static Future<RutinHareketiModeli?> goster(
    BuildContext context, {
    RutinHareketiModeli? mevcutHareket,
    int siraIndeksi = 0,
  }) {
    return showDialog<RutinHareketiModeli>(
      context: context,
      builder: (_) => GorevEkleDuzenleDialogu(
        mevcutHareket: mevcutHareket,
        siraIndeksi: siraIndeksi,
      ),
    );
  }

  @override
  State<GorevEkleDuzenleDialogu> createState() => _GorevEkleDuzenleDialoguState();
}

class _GorevEkleDuzenleDialoguState extends State<GorevEkleDuzenleDialogu> {
  late final TextEditingController _baslikController;
  late final TextEditingController _hedefDegerController;
  late final TextEditingController _nesneController;
  late String _tur;
  late int _puan;
  late bool _kanitZorunluMu;
  late bool _nesneGerekli;

  @override
  void initState() {
    super.initState();
    final m = widget.mevcutHareket;
    _baslikController = TextEditingController(text: m?.baslik ?? '');
    _hedefDegerController = TextEditingController(
      text: m?.hedefDeger != null ? '${m!.hedefDeger}' : '20',
    );
    _nesneController = TextEditingController(text: m?.beklenenNesneAdi ?? '');
    _tur = m?.tur ?? 'kontrol';
    _puan = m?.puan ?? 15;
    _kanitZorunluMu = m?.kanitZorunluMu ?? true;
    _nesneGerekli = m?.nesneGerektirirMi ?? false;
  }

  @override
  void dispose() {
    _baslikController.dispose();
    _hedefDegerController.dispose();
    _nesneController.dispose();
    super.dispose();
  }

  void _kaydet() {
    final ad = _baslikController.text.trim();
    if (ad.isEmpty) return;

    final int? hedef = _tur == 'kontrol'
        ? null
        : (int.tryParse(_hedefDegerController.text.trim()) ?? 20);

    final nesneAdi = _kanitZorunluMu && _nesneGerekli && _nesneController.text.trim().isNotEmpty
        ? _nesneController.text.trim()
        : null;

    final sonuc = RutinHareketiModeli(
      id: widget.mevcutHareket?.id ?? 'h_${DateTime.now().millisecondsSinceEpoch}',
      baslik: ad,
      tur: _tur,
      hedefDeger: hedef,
      puan: _puan,
      nesneGerektirirMi: _kanitZorunluMu && _nesneGerekli && nesneAdi != null,
      beklenenNesneAdi: nesneAdi,
      kanitZorunluMu: _kanitZorunluMu,
      bugunTamamlayanUyeIdleri: widget.mevcutHareket?.bugunTamamlayanUyeIdleri ?? const [],
      sonTamamlanmaTarihi: widget.mevcutHareket?.sonTamamlanmaTarihi,
      siraIndeksi: widget.mevcutHareket?.siraIndeksi ?? widget.siraIndeksi,
    );

    Navigator.of(context).pop(sonuc);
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

    final duzenlemeMi = widget.mevcutHareket != null;

    return AlertDialog(
      backgroundColor: kartZemin,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Text(
        duzenlemeMi ? 'Görevi Düzenle' : 'Yeni Egzersiz / Görev Ekle',
        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17, color: metinBirincil),
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _baslikController,
              style: TextStyle(color: metinBirincil),
              decoration: const InputDecoration(labelText: 'Görev Adı (örn: 20 Squat)'),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _tur,
              dropdownColor: kartZemin,
              style: TextStyle(color: metinBirincil, fontSize: 14),
              decoration: const InputDecoration(labelText: 'Ölçüm Türü'),
              items: [
                DropdownMenuItem(
                  value: 'kontrol',
                  child: Text('☑️ Kontrol / Tamamlandı', style: TextStyle(color: metinBirincil)),
                ),
                DropdownMenuItem(
                  value: 'sureli',
                  child: Text('⏱️ Süre Bazlı (Saniye)', style: TextStyle(color: metinBirincil)),
                ),
                DropdownMenuItem(
                  value: 'tekrarli',
                  child: Text('🔢 Tekrar Bazlı', style: TextStyle(color: metinBirincil)),
                ),
              ],
              onChanged: (v) => setState(() => _tur = v ?? 'kontrol'),
            ),
            if (_tur != 'kontrol') ...[
              const SizedBox(height: 12),
              TextField(
                controller: _hedefDegerController,
                keyboardType: TextInputType.number,
                style: TextStyle(color: metinBirincil),
                decoration: InputDecoration(
                  labelText: _tur == 'sureli' ? 'Hedef Süre (Saniye)' : 'Hedef Tekrar Sayısı',
                  hintText: _tur == 'sureli' ? 'örn: 45' : 'örn: 20',
                ),
              ),
            ],
            const SizedBox(height: 14),
            Text(
              'Puan Değeri:',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: metinIkincil),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              children: [5, 10, 15, 20, 25, 30].map((p) {
                final secili = _puan == p;
                return ChoiceChip(
                  label: Text('+$p'),
                  selected: secili,
                  selectedColor: birincil,
                  backgroundColor: yukseltilmis,
                  side: BorderSide(color: secili ? birincil : kenarlik),
                  labelStyle: TextStyle(
                    color: secili ? birincilMetin : metinBirincil,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                  onSelected: (_) => setState(() => _puan = p),
                );
              }).toList(),
            ),
            const SizedBox(height: 8),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              activeThumbColor: birincil,
              title: Text('Fotoğraflı Kanıt Zorunlu', style: TextStyle(color: metinBirincil, fontSize: 14)),
              subtitle: Text(
                _kanitZorunluMu
                    ? 'Kamera açılır, AI & grup onayı alır'
                    : 'Hızlı Onay: Tek dokunuşla "Yaptım" işaretlenir',
                style: TextStyle(color: metinIkincil, fontSize: 11.5),
              ),
              value: _kanitZorunluMu,
              onChanged: (v) => setState(() => _kanitZorunluMu = v),
            ),
            if (_kanitZorunluMu) ...[
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                activeThumbColor: birincil,
                title: Text('Doğal Nesne Var mı?', style: TextStyle(color: metinBirincil, fontSize: 14)),
                subtitle: Text('Diş fırçası, su bardağı, kitap vb.', style: TextStyle(color: metinIkincil, fontSize: 11.5)),
                value: _nesneGerekli,
                onChanged: (v) => setState(() => _nesneGerekli = v),
              ),
              if (_nesneGerekli)
                TextField(
                  controller: _nesneController,
                  style: TextStyle(color: metinBirincil),
                  decoration: const InputDecoration(
                    labelText: 'Beklenen Nesne Adı (örn: Kitap)',
                  ),
                ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text('Vazgeç', style: TextStyle(color: metinIkincil)),
        ),
        ElevatedButton(
          onPressed: _kaydet,
          style: ElevatedButton.styleFrom(
            backgroundColor: birincil,
            foregroundColor: birincilMetin,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
          child: Text(duzenlemeMi ? 'Güncelle' : 'Ekle', style: const TextStyle(fontWeight: FontWeight.bold)),
        ),
      ],
    );
  }
}
