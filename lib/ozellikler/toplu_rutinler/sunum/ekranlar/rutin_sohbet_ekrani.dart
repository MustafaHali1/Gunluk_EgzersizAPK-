// lib/ozellikler/toplu_rutinler/sunum/ekranlar/rutin_sohbet_ekrani.dart

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../cekirdek/tema/uygulama_renkleri.dart';
import '../../alan/toplu_rutin_modeli.dart';
import '../../alan/grup_mesaj_modeli.dart';
import '../bilesenler/canli_yaris_cubugu.dart';
import '../bilesenler/sabitlenmis_mesaj_seridi.dart';
import '../bilesenler/kanit_karti_bileseni.dart';
import '../bilesenler/sohbet_sistem_karti.dart';
import '../bilesenler/yaris_baslatma_dialogu.dart';
import '../kontrolculer/grup_kontrolcusu.dart';
import '../kontrolculer/grup_sohbet_kontrolcusu.dart';
import '../kontrolculer/rutin_yaris_kontrolcusu.dart';

/// WhatsApp tarzı mesajlaşma, üst canlı yarış panosu, sabitlenmiş mesaja kaydırma,
/// çift tik (✓✓) ve emoji tepkileri içeren bağımsız sohbet ekranı.
/// Renkler doğrudan UygulamaRenkleri sınıfından çağrılır (Thin UI).
class RutinSohbetEkrani extends ConsumerStatefulWidget {
  final TopluRutinModeli rutin;
  final VoidCallback? onLiderligeGit;

  const RutinSohbetEkrani({
    super.key,
    required this.rutin,
    this.onLiderligeGit,
  });

  @override
  ConsumerState<RutinSohbetEkrani> createState() => _RutinSohbetEkraniState();
}

class _RutinSohbetEkraniState extends ConsumerState<RutinSohbetEkrani> {
  final TextEditingController _mesajDenetleyici = TextEditingController();
  final ScrollController _sohbetKaydirici = ScrollController();
  final Map<String, GlobalKey> _mesajAnahtarlari = {};
  String? _vurgulananMesajId;

  @override
  void dispose() {
    _mesajDenetleyici.dispose();
    _sohbetKaydirici.dispose();
    super.dispose();
  }

  GlobalKey _anahtarGetir(String mesajId) {
    return _mesajAnahtarlari.putIfAbsent(mesajId, () => GlobalKey());
  }

  void _sabitMesajaKaydir() {
    final sabitId = widget.rutin.sabitlenmisMesaj?['id'] as String?;
    if (sabitId == null || sabitId.isEmpty) return;

    final key = _mesajAnahtarlari[sabitId];
    if (key?.currentContext != null) {
      Scrollable.ensureVisible(
        key!.currentContext!,
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeInOut,
        alignment: 0.3,
      );
      setState(() => _vurgulananMesajId = sabitId);
      Future.delayed(const Duration(seconds: 2), () {
        if (mounted && _vurgulananMesajId == sabitId) {
          setState(() => _vurgulananMesajId = null);
        }
      });
    }
  }

  void _mesajGonder() {
    final metin = _mesajDenetleyici.text.trim();
    if (metin.isEmpty) return;

    _mesajDenetleyici.clear();
    ref.read(grupSohbetKontrolcusuSaglayici).mesajGonder(
          rutinId: widget.rutin.id,
          metin: metin,
        );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_sohbetKaydirici.hasClients) {
        _sohbetKaydirici.animateTo(
          _sohbetKaydirici.position.maxScrollExtent + 100,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _mesajSecenekleri(GrupMesajModeli mesaj) {
    final metinBirincil = UygulamaRenkleri.metinBirincil(context);
    final kartZemin = UygulamaRenkleri.kartZemini(context);
    final birincil = UygulamaRenkleri.birincil(context);

    showModalBottomSheet(
      context: context,
      backgroundColor: kartZemin,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Hızlı Emoji Tepkileri
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: ['🔥', '👏', '💪', '❤️', '🎉'].map((emoji) {
                  return InkWell(
                    borderRadius: BorderRadius.circular(24),
                    onTap: () {
                      Navigator.pop(ctx);
                      ref.read(grupSohbetKontrolcusuSaglayici).tepkiVer(
                            grupId: widget.rutin.id,
                            mesajId: mesaj.id,
                            emoji: emoji,
                          );
                    },
                    child: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: UygulamaRenkleri.yukseltilmisZemin(context),
                        shape: BoxShape.circle,
                      ),
                      child: Text(emoji, style: const TextStyle(fontSize: 22)),
                    ),
                  );
                }).toList(),
              ),
            ),
            const Divider(height: 1),
            ListTile(
              leading: Icon(
                mesaj.sabitlendiMi ? Icons.push_pin_outlined : Icons.push_pin,
                color: birincil,
              ),
              title: Text(
                mesaj.sabitlendiMi ? 'Sabitlemeyi Kaldır' : 'Mesajı Başa Sabitle 📌',
                style: TextStyle(color: metinBirincil, fontWeight: FontWeight.w600),
              ),
              onTap: () {
                Navigator.pop(ctx);
                if (mesaj.sabitlendiMi) {
                  ref.read(grupSohbetKontrolcusuSaglayici).mesajSabitlemeKaldir(widget.rutin.id);
                } else {
                  ref.read(grupSohbetKontrolcusuSaglayici).mesajSabitle(
                        rutinId: widget.rutin.id,
                        mesaj: mesaj,
                      );
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _tikIkonu(BuildContext context, MesajGonderimDurumu durum) {
    final birincil = UygulamaRenkleri.birincil(context);
    final metinIkincil = UygulamaRenkleri.metinIkincil(context);

    switch (durum) {
      case MesajGonderimDurumu.beklemede:
        return Icon(Icons.access_time, size: 12, color: metinIkincil);
      case MesajGonderimDurumu.gonderildi:
        return Icon(Icons.check, size: 13, color: metinIkincil);
      case MesajGonderimDurumu.iletildi:
        return Icon(Icons.done_all, size: 13, color: birincil);
    }
  }

  @override
  Widget build(BuildContext context) {
    final uid = ref.watch(mevcutKullaniciIdSaglayici).value ?? '';
    final mesajlarAsync = ref.watch(rutinMesajlariSaglayici(widget.rutin.id));
    final uyeler = ref.watch(rutinUyeleriSaglayici(widget.rutin.id)).value ?? [];
    final lider = RutinYarisKontrolcusu.canliLideriBul(uyeler);

    final birincil = UygulamaRenkleri.birincil(context);
    final birincilMetin = UygulamaRenkleri.birincilUzeriMetin(context);
    final kartZemin = UygulamaRenkleri.kartZemini(context);
    final arkaPlan = UygulamaRenkleri.arkaPlan(context);
    final metinBirincil = UygulamaRenkleri.metinBirincil(context);
    final metinIkincil = UygulamaRenkleri.metinIkincil(context);
    final kenarlik = UygulamaRenkleri.kenarlik(context);

    final benimBalon = UygulamaRenkleri.benimBalonZemin(context);
    final benimMetin = UygulamaRenkleri.benimBalonMetin(context);
    final baskasiBalon = UygulamaRenkleri.baskasiBalonZemin(context);
    final baskasiMetin = UygulamaRenkleri.baskasiBalonMetin(context);

    return Container(
      color: arkaPlan,
      child: Column(
        children: [
          // ÜST SABİT CANLI YARIŞ PANOSU
          CanliYarisCubugu(
            yarisVerisi: widget.rutin.aktifYaris,
            liderAdi: lider?.gorunenAd,
            liderPuani: lider?.yarisPuani,
            onYarisBaslatTiklandi: () => YarisBaslatmaDialogu.goster(context, rutinId: widget.rutin.id),
            onLiderligeGitTiklandi: widget.onLiderligeGit,
          ),

          // SABİTLENMİŞ MESAJ ŞERİDİ (Tıklanınca mesaja kaydırır)
          SabitlenmisMesajSeridi(
            sabitlenmisMesaj: widget.rutin.sabitlenmisMesaj,
            onTiklandi: _sabitMesajaKaydir,
            onKaldirTiklandi: () {
              ref.read(grupSohbetKontrolcusuSaglayici).mesajSabitlemeKaldir(widget.rutin.id);
            },
          ),

          // MESAJ LİSTESİ
          Expanded(
            child: mesajlarAsync.when(
              data: (mesajlar) {
                // Karşı tarafın mesajlarını 'iletildi' (✓✓) yap
                if (uid.isNotEmpty && mesajlar.isNotEmpty) {
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    ref.read(firestoreGrupServisiSaglayici).mesajlariIletildiIsaretle(
                          rutinId: widget.rutin.id,
                          mevcutKullaniciId: uid,
                          mesajlar: mesajlar,
                        );
                  });
                }

                if (mesajlar.isEmpty) {
                  return Center(
                    child: Text(
                      'Sohbet odasına ilk mesajı sen yaz! 👋',
                      style: TextStyle(color: metinIkincil),
                    ),
                  );
                }

                return ListView.builder(
                  controller: _sohbetKaydirici,
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  itemCount: mesajlar.length,
                  itemBuilder: (context, index) {
                    final m = mesajlar[index];
                    final benimMi = m.gonderenId == uid;
                    final key = _anahtarGetir(m.id);

                    if (m.tur == 'sistem' || m.tur == 'yaris_duyurusu' || m.tur == 'kupa_duyurusu') {
                      return KeyedSubtree(
                        key: key,
                        child: SohbetSistemKarti(mesaj: m),
                      );
                    }

                    if (m.tur == 'kanit_karti') {
                      return KeyedSubtree(
                        key: key,
                        child: KanitKartiBileseni(
                          mesaj: m,
                          mevcutKullaniciId: uid,
                          onTepkiVer: (emoji) {
                            ref.read(grupSohbetKontrolcusuSaglayici).tepkiVer(
                                  grupId: widget.rutin.id,
                                  mesajId: m.id,
                                  emoji: emoji,
                                );
                          },
                        ),
                      );
                    }

                    final vurguluMu = _vurgulananMesajId == m.id;

                    return KeyedSubtree(
                      key: key,
                      child: InkWell(
                        onLongPress: () => _mesajSecenekleri(m),
                        borderRadius: BorderRadius.circular(16),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 300),
                          color: vurguluMu ? birincil.withValues(alpha: 0.14) : Colors.transparent,
                          child: Align(
                            alignment: benimMi ? Alignment.centerRight : Alignment.centerLeft,
                            child: Container(
                              constraints: BoxConstraints(
                                maxWidth: MediaQuery.of(context).size.width * 0.78,
                              ),
                              margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                              decoration: BoxDecoration(
                                color: benimMi ? benimBalon : baskasiBalon,
                                borderRadius: BorderRadius.only(
                                  topLeft: const Radius.circular(16),
                                  topRight: const Radius.circular(16),
                                  bottomLeft: Radius.circular(benimMi ? 16 : 4),
                                  bottomRight: Radius.circular(benimMi ? 4 : 16),
                                ),
                                border: Border.all(
                                  color: benimMi ? Colors.transparent : kenarlik,
                                  width: 0.8,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.04),
                                    blurRadius: 3,
                                    offset: const Offset(0, 1),
                                  ),
                                ],
                              ),
                              child: Column(
                                crossAxisAlignment: benimMi ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                                children: [
                                  if (!benimMi)
                                    Padding(
                                      padding: const EdgeInsets.only(bottom: 2),
                                      child: Text(
                                        '@${m.gonderenAdi}',
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.bold,
                                          color: birincil,
                                        ),
                                      ),
                                    ),
                                  Text(
                                    m.metin,
                                    style: TextStyle(
                                      color: benimMi ? benimMetin : baskasiMetin,
                                      fontSize: 14,
                                    ),
                                  ),
                                  if (m.tepkiler.isNotEmpty) ...[
                                    const SizedBox(height: 4),
                                    Wrap(
                                      spacing: 4,
                                      children: m.tepkiler.entries.map((entry) {
                                        return Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                          decoration: BoxDecoration(
                                            color: kartZemin.withValues(alpha: 0.85),
                                            borderRadius: BorderRadius.circular(10),
                                            border: Border.all(color: kenarlik, width: 0.6),
                                          ),
                                          child: Text(
                                            '${entry.key} ${entry.value.length}',
                                            style: TextStyle(fontSize: 10.5, color: metinBirincil),
                                          ),
                                        );
                                      }).toList(),
                                    ),
                                  ],
                                  const SizedBox(height: 3),
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      if (m.sabitlendiMi)
                                        Padding(
                                          padding: const EdgeInsets.only(right: 4),
                                          child: Icon(Icons.push_pin, size: 10, color: metinIkincil),
                                        ),
                                      Text(
                                        '${m.tarih.hour.toString().padLeft(2, '0')}:${m.tarih.minute.toString().padLeft(2, '0')}',
                                        style: TextStyle(fontSize: 10, color: metinIkincil),
                                      ),
                                      if (benimMi) ...[
                                        const SizedBox(width: 4),
                                        _tikIkonu(context, m.durum),
                                      ],
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                );
              },
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('Hata: $e', style: TextStyle(color: metinIkincil))),
            ),
          ),

          // MESAJ YAZMA ÇUBUĞU
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: kartZemin,
              border: Border(top: BorderSide(color: kenarlik, width: 0.8)),
            ),
            child: SafeArea(
              child: Row(
                children: [
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      decoration: BoxDecoration(
                        color: arkaPlan,
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(color: kenarlik, width: 0.8),
                      ),
                      child: TextField(
                        controller: _mesajDenetleyici,
                        style: TextStyle(color: metinBirincil, fontSize: 14),
                        decoration: InputDecoration(
                          hintText: 'Bir mesaj yaz...',
                          hintStyle: TextStyle(color: metinIkincil, fontSize: 13),
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          filled: false,
                        ),
                        onSubmitted: (_) => _mesajGonder(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  CircleAvatar(
                    backgroundColor: birincil,
                    radius: 20,
                    child: IconButton(
                      icon: Icon(Icons.send, color: birincilMetin, size: 18),
                      onPressed: _mesajGonder,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
