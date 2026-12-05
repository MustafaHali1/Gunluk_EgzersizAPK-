// lib/ozellikler/toplu_rutinler/sunum/bilesenler/rutin_olusturma_formu.dart

import 'package:flutter/material.dart';
import '../../../../cekirdek/tema/uygulama_renkleri.dart';
import '../../alan/rutin_hareketi_modeli.dart';
import 'gorev_ekle_duzenle_dialogu.dart';

/// Yeni bir toplu rutin oluşturma formu:
/// 4 hazır şablon, hedef günler (Pzt-Paz), zaman bloğu ve tam görev düzenleme içerir.
class RutinOlusturmaFormu extends StatefulWidget {
  final Future<void> Function({
    required String baslik,
    required String aciklama,
    required String kategori,
    required List<RutinHareketiModeli> hareketler,
    required List<String> hedefGunler,
    required String zamanBlogu,
  }) onKaydet;

  const RutinOlusturmaFormu({
    super.key,
    required this.onKaydet,
  });

  static Future<void> goster(
    BuildContext context, {
    required Future<void> Function({
      required String baslik,
      required String aciklama,
      required String kategori,
      required List<RutinHareketiModeli> hareketler,
      required List<String> hedefGunler,
      required String zamanBlogu,
    }) onKaydet,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => RutinOlusturmaFormu(onKaydet: onKaydet),
    );
  }

  @override
  State<RutinOlusturmaFormu> createState() => _RutinOlusturmaFormuState();
}

class _RutinOlusturmaFormuState extends State<RutinOlusturmaFormu> {
  final _baslikDenetleyici = TextEditingController();
  final _aciklamaDenetleyici = TextEditingController();
  String _secilenKategori = 'Sabah';
  String _zamanBlogu = 'serbest';
  List<String> _hedefGunler = ['1', '2', '3', '4', '5', '6', '7'];
  bool _yukleniyor = false;

  final List<RutinHareketiModeli> _hareketler = [];

  static const _gunEtiketleri = {
    '1': 'Pzt',
    '2': 'Sal',
    '3': 'Çar',
    '4': 'Per',
    '5': 'Cum',
    '6': 'Cmt',
    '7': 'Paz',
  };

  @override
  void dispose() {
    _baslikDenetleyici.dispose();
    _aciklamaDenetleyici.dispose();
    super.dispose();
  }

  void _sablonYukle(String sablonAdi) {
    setState(() {
      _hareketler.clear();
      if (sablonAdi == 'aile_sabah') {
        _baslikDenetleyici.text = '🌟 Aile Sabah Başlangıcı';
        _aciklamaDenetleyici.text = 'Her sabah güne zinde başlamak için 4 temel adım.';
        _secilenKategori = 'Sabah';
        _zamanBlogu = 'sabah';
        _hareketler.addAll([
          const RutinHareketiModeli(
            id: 'h1',
            baslik: '2 Bardak Ilık Su İç',
            tur: 'kontrol',
            puan: 10,
            kanitZorunluMu: false,
            siraIndeksi: 0,
          ),
          const RutinHareketiModeli(
            id: 'h2',
            baslik: 'Yatağını Topla',
            tur: 'kontrol',
            puan: 10,
            nesneGerektirirMi: true,
            beklenenNesneAdi: 'Toplanmış Yatak',
            siraIndeksi: 1,
          ),
          const RutinHareketiModeli(
            id: 'h3',
            baslik: '2 Dakika Tüm Vücut Esneme',
            tur: 'sureli',
            hedefDeger: 120,
            puan: 15,
            siraIndeksi: 2,
          ),
          const RutinHareketiModeli(
            id: 'h4',
            baslik: '15 Derin Squat',
            tur: 'tekrarli',
            hedefDeger: 15,
            puan: 20,
            siraIndeksi: 3,
          ),
        ]);
      } else if (sablonAdi == 'fitness_10dk') {
        _baslikDenetleyici.text = '🔥 10 Dk Evde Fitness';
        _aciklamaDenetleyici.text = 'Ekipmansız hızlı yağ yakımı ve kuvvet antrenmanı.';
        _secilenKategori = 'Fitness';
        _zamanBlogu = 'serbest';
        _hareketler.addAll([
          const RutinHareketiModeli(
            id: 'f1',
            baslik: '30 Sn Jumping Jack',
            tur: 'sureli',
            hedefDeger: 30,
            puan: 15,
            siraIndeksi: 0,
          ),
          const RutinHareketiModeli(
            id: 'f2',
            baslik: '20 Derin Squat',
            tur: 'tekrarli',
            hedefDeger: 20,
            puan: 20,
            siraIndeksi: 1,
          ),
          const RutinHareketiModeli(
            id: 'f3',
            baslik: '15 Şınav',
            tur: 'tekrarli',
            hedefDeger: 15,
            puan: 25,
            siraIndeksi: 2,
          ),
          const RutinHareketiModeli(
            id: 'f4',
            baslik: '45 Sn Plank',
            tur: 'sureli',
            hedefDeger: 45,
            puan: 25,
            siraIndeksi: 3,
          ),
        ]);
      } else if (sablonAdi == 'omurga') {
        _baslikDenetleyici.text = '🦴 Masa Başı Omurga Kurtarma';
        _aciklamaDenetleyici.text = 'Boyun, sırt ve bel ağrılarını önleyen günlük mobilite.';
        _secilenKategori = 'Esneme';
        _zamanBlogu = 'ogle';
        _hareketler.addAll([
          const RutinHareketiModeli(
            id: 'o1',
            baslik: 'Kedi-Deve Hareketi',
            tur: 'sureli',
            hedefDeger: 60,
            puan: 15,
            siraIndeksi: 0,
          ),
          const RutinHareketiModeli(
            id: 'o2',
            baslik: 'Boyun & Omuz Esnetme',
            tur: 'sureli',
            hedefDeger: 60,
            puan: 15,
            siraIndeksi: 1,
          ),
          const RutinHareketiModeli(
            id: 'o3',
            baslik: 'Göğüs Açma & Kürek Kemiği Sıkıştırma',
            tur: 'tekrarli',
            hedefDeger: 15,
            puan: 15,
            siraIndeksi: 2,
          ),
        ]);
      } else if (sablonAdi == 'aksam_detoks') {
        _baslikDenetleyici.text = '🌙 Akşam Rahatlama & Dijital Detoks';
        _aciklamaDenetleyici.text = 'Uyku öncesi zihni dinlendirme ve kitap okuma rutini.';
        _secilenKategori = 'Gece';
        _zamanBlogu = 'aksam';
        _hareketler.addAll([
          const RutinHareketiModeli(
            id: 'g1',
            baslik: 'Ekranları Kapat (22:30)',
            tur: 'kontrol',
            puan: 10,
            kanitZorunluMu: false,
            siraIndeksi: 0,
          ),
          const RutinHareketiModeli(
            id: 'g2',
            baslik: '5 Dk Diyafram Nefesi',
            tur: 'sureli',
            hedefDeger: 300,
            puan: 20,
            siraIndeksi: 1,
          ),
          const RutinHareketiModeli(
            id: 'g3',
            baslik: '15 Sayfa Kitap Oku',
            tur: 'tekrarli',
            hedefDeger: 15,
            puan: 25,
            nesneGerektirirMi: true,
            beklenenNesneAdi: 'Kitap',
            siraIndeksi: 2,
          ),
        ]);
      }
    });
  }

  Future<void> _yeniHareketEkleDialogu() async {
    final yeni = await GorevEkleDuzenleDialogu.goster(
      context,
      siraIndeksi: _hareketler.length,
    );
    if (yeni != null && mounted) {
      setState(() => _hareketler.add(yeni));
    }
  }

  Future<void> _kaydet() async {
    final baslik = _baslikDenetleyici.text.trim();
    if (baslik.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Lütfen bir rutin başlığı girin.')),
      );
      return;
    }

    if (_hareketler.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Lütfen en az bir egzersiz veya görev ekleyin.')),
      );
      return;
    }

    if (_hedefGunler.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Lütfen en az 1 hedef gün seçin.')),
      );
      return;
    }

    setState(() => _yukleniyor = true);
    try {
      await widget.onKaydet(
        baslik: baslik,
        aciklama: _aciklamaDenetleyici.text.trim(),
        kategori: _secilenKategori,
        hareketler: _hareketler,
        hedefGunler: _hedefGunler,
        zamanBlogu: _zamanBlogu,
      );
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        setState(() => _yukleniyor = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Hata oluştu: $e')),
        );
      }
    }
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
    final tehlike = UygulamaRenkleri.tehlikeRengi(context);

    return Container(
      decoration: BoxDecoration(
        color: kartZemin,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        border: Border(top: BorderSide(color: kenarlik, width: 1)),
      ),
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 12,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: kenarlik,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Yeni Toplu Rutin Kur',
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.bold,
                    color: metinBirincil,
                  ),
                ),
                IconButton(
                  icon: Icon(Icons.close, color: metinIkincil),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            const SizedBox(height: 8),

            // 4 HAZIR ŞABLON
            Text(
              'Hazır Şablonlar (1-Dokunuşla Doldur):',
              style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12.5, color: metinIkincil),
            ),
            const SizedBox(height: 8),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _sablonCipi('🌟', 'Aile Sabahı', 'aile_sabah', yukseltilmis, kenarlik, metinBirincil),
                  const SizedBox(width: 8),
                  _sablonCipi('🔥', '10 Dk Fitness', 'fitness_10dk', yukseltilmis, kenarlik, metinBirincil),
                  const SizedBox(width: 8),
                  _sablonCipi('🦴', 'Omurga Kurtarma', 'omurga', yukseltilmis, kenarlik, metinBirincil),
                  const SizedBox(width: 8),
                  _sablonCipi('🌙', 'Akşam Detoks', 'aksam_detoks', yukseltilmis, kenarlik, metinBirincil),
                ],
              ),
            ),
            const SizedBox(height: 14),

            TextField(
              controller: _baslikDenetleyici,
              style: TextStyle(color: metinBirincil, fontWeight: FontWeight.w500),
              decoration: InputDecoration(
                labelText: 'Rutin Başlığı',
                hintText: 'örn: Sabah Canlanma, 30 Gün Şınav',
                filled: true,
                fillColor: yukseltilmis,
              ),
            ),
            const SizedBox(height: 10),

            TextField(
              controller: _aciklamaDenetleyici,
              style: TextStyle(color: metinBirincil, fontSize: 13),
              maxLines: 2,
              decoration: InputDecoration(
                labelText: 'Açıklama (İsteğe Bağlı)',
                hintText: 'örn: Her gün 21:00\'e kadar kanıtlarımızı atıyoruz.',
                filled: true,
                fillColor: yukseltilmis,
              ),
            ),
            const SizedBox(height: 10),

            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: _secilenKategori,
                    dropdownColor: kartZemin,
                    style: TextStyle(color: metinBirincil, fontSize: 13, fontWeight: FontWeight.w500),
                    decoration: InputDecoration(
                      labelText: 'Kategori',
                      filled: true,
                      fillColor: yukseltilmis,
                    ),
                    items: [
                      DropdownMenuItem(value: 'Sabah', child: Text('🌅 Sabah', style: TextStyle(color: metinBirincil))),
                      DropdownMenuItem(value: 'Fitness', child: Text('💪 Fitness', style: TextStyle(color: metinBirincil))),
                      DropdownMenuItem(value: 'Esneme', child: Text('🧘 Esneme', style: TextStyle(color: metinBirincil))),
                      DropdownMenuItem(value: 'Gece', child: Text('🌙 Gece', style: TextStyle(color: metinBirincil))),
                      DropdownMenuItem(value: 'Saglik', child: Text('🥗 Sağlık', style: TextStyle(color: metinBirincil))),
                      DropdownMenuItem(value: 'Zihin', child: Text('🧠 Zihin', style: TextStyle(color: metinBirincil))),
                    ],
                    onChanged: (v) => setState(() => _secilenKategori = v ?? 'Sabah'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: _zamanBlogu,
                    dropdownColor: kartZemin,
                    style: TextStyle(color: metinBirincil, fontSize: 13, fontWeight: FontWeight.w500),
                    decoration: InputDecoration(
                      labelText: 'Zaman Dilimi',
                      filled: true,
                      fillColor: yukseltilmis,
                    ),
                    items: [
                      DropdownMenuItem(value: 'serbest', child: Text('♾️ Tüm Gün', style: TextStyle(color: metinBirincil))),
                      DropdownMenuItem(value: 'sabah', child: Text('☀️ Sabah', style: TextStyle(color: metinBirincil))),
                      DropdownMenuItem(value: 'ogle', child: Text('⛅ Öğle', style: TextStyle(color: metinBirincil))),
                      DropdownMenuItem(value: 'aksam', child: Text('🌙 Akşam', style: TextStyle(color: metinBirincil))),
                    ],
                    onChanged: (v) => setState(() => _zamanBlogu = v ?? 'serbest'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // HEDEF GÜNLER SEÇİCİ (Pzt - Paz)
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Hedef Günler:',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: metinBirincil),
                ),
                Row(
                  children: [
                    _hizliGunKisayol('Her Gün', ['1', '2', '3', '4', '5', '6', '7'], birincil),
                    const SizedBox(width: 8),
                    _hizliGunKisayol('Hafta İçi', ['1', '2', '3', '4', '5'], birincil),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: _gunEtiketleri.entries.map((e) {
                final secili = _hedefGunler.contains(e.key);
                return InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: () {
                    setState(() {
                      if (secili && _hedefGunler.length > 1) {
                        _hedefGunler = List.from(_hedefGunler)..remove(e.key);
                      } else if (!secili) {
                        _hedefGunler = List.from(_hedefGunler)..add(e.key)..sort();
                      }
                    });
                  },
                  child: Container(
                    width: 40,
                    height: 36,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: secili ? birincil : yukseltilmis,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: secili ? birincil : kenarlik),
                    ),
                    child: Text(
                      e.value,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.bold,
                        color: secili ? birincilMetin : metinIkincil,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 16),

            // HAREKETLER LİSTESİ
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'İçindeki Görevler (${_hareketler.length}):',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: metinBirincil),
                ),
                TextButton.icon(
                  onPressed: _yeniHareketEkleDialogu,
                  icon: Icon(Icons.add_circle_outline, size: 18, color: birincil),
                  label: Text('Görev Ekle', style: TextStyle(color: birincil, fontWeight: FontWeight.bold)),
                ),
              ],
            ),

            if (_hareketler.isEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: yukseltilmis,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: kenarlik),
                ),
                alignment: Alignment.center,
                child: Text(
                  'Yukarıdan bir hazır şablon seçin veya "+ Görev Ekle"ye basın.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: metinIkincil, fontSize: 13),
                ),
              )
            else
              Container(
                decoration: BoxDecoration(
                  color: yukseltilmis,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: kenarlik),
                ),
                child: ReorderableListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: _hareketler.length,
                  onReorderItem: (oldIndex, newIndex) {
                    setState(() {
                      final item = _hareketler.removeAt(oldIndex);
                      _hareketler.insert(newIndex, item);
                    });
                  },
                  itemBuilder: (context, index) {
                    final h = _hareketler[index];
                    return ListTile(
                      key: ValueKey(h.id),
                      leading: CircleAvatar(
                        radius: 15,
                        backgroundColor: birincil.withValues(alpha: 0.16),
                        child: Text(
                          '${index + 1}',
                          style: TextStyle(color: birincil, fontWeight: FontWeight.bold, fontSize: 12),
                        ),
                      ),
                      title: Text(
                        h.baslik,
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: metinBirincil),
                      ),
                      subtitle: Text(
                        '+${h.puan} Puan • ${h.kanitZorunluMu ? '📷 Kanıtlı' : '⚡ Hızlı Tik'}${h.nesneGerektirirMi ? ' • 📦 ${h.beklenenNesneAdi}' : ''}',
                        style: TextStyle(fontSize: 11, color: metinIkincil),
                      ),
                      trailing: IconButton(
                        icon: Icon(Icons.delete_outline, color: tehlike, size: 20),
                        onPressed: () => setState(() => _hareketler.removeAt(index)),
                      ),
                    );
                  },
                ),
              ),

            const SizedBox(height: 20),

            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: _yukleniyor ? null : _kaydet,
                style: ElevatedButton.styleFrom(
                  backgroundColor: birincil,
                  foregroundColor: birincilMetin,
                  elevation: 0,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                child: _yukleniyor
                    ? SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(color: birincilMetin, strokeWidth: 2.5),
                      )
                    : const Text(
                        'Rutini Kur ve Başlat 🚀',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _hizliGunKisayol(String etiket, List<String> gunler, Color birincil) {
    return InkWell(
      onTap: () => setState(() => _hedefGunler = List.from(gunler)),
      child: Text(
        etiket,
        style: TextStyle(fontSize: 11.5, color: birincil, fontWeight: FontWeight.w600),
      ),
    );
  }

  Widget _sablonCipi(
    String emoji,
    String etiket,
    String anahtar,
    Color zemin,
    Color kenarlik,
    Color metinRengi,
  ) {
    return ActionChip(
      backgroundColor: zemin,
      side: BorderSide(color: kenarlik),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      avatar: Text(emoji, style: const TextStyle(fontSize: 14)),
      label: Text(
        etiket,
        style: TextStyle(
          color: metinRengi,
          fontWeight: FontWeight.w600,
          fontSize: 12,
        ),
      ),
      onPressed: () => _sablonYukle(anahtar),
    );
  }
}
