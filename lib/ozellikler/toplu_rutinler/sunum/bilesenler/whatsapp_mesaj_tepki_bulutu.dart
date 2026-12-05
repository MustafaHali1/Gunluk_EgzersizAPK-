// lib/ozellikler/toplu_rutinler/sunum/bilesenler/whatsapp_mesaj_tepki_bulutu.dart

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../cekirdek/tema/uygulama_renkleri.dart';
import '../../alan/grup_mesaj_modeli.dart';

/// Mesaja uzun basıldığında mesajın hemen üzerinde WhatsApp tarzı yüzen emoji bulutu
/// ve altında Sabitle / Kopyala aksiyon menüsü gösteren bileşen.
class WhatsappMesajTepkiBulutu extends StatefulWidget {
  final GrupMesajModeli mesaj;
  final Offset dokunmaKonumu;
  final ValueChanged<String> onEmojiSecildi;
  final VoidCallback onSabitleDegistir;

  const WhatsappMesajTepkiBulutu({
    super.key,
    required this.mesaj,
    required this.dokunmaKonumu,
    required this.onEmojiSecildi,
    required this.onSabitleDegistir,
  });

  static Future<void> goster(
    BuildContext context, {
    required GrupMesajModeli mesaj,
    required Offset dokunmaKonumu,
    required ValueChanged<String> onEmojiSecildi,
    required VoidCallback onSabitleDegistir,
  }) {
    return showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Kapat',
      barrierColor: Colors.black.withValues(alpha: 0.45),
      transitionDuration: const Duration(milliseconds: 160),
      pageBuilder: (ctx, _, _) => WhatsappMesajTepkiBulutu(
        mesaj: mesaj,
        dokunmaKonumu: dokunmaKonumu,
        onEmojiSecildi: onEmojiSecildi,
        onSabitleDegistir: onSabitleDegistir,
      ),
    );
  }

  @override
  State<WhatsappMesajTepkiBulutu> createState() => _WhatsappMesajTepkiBulutuState();
}

class _WhatsappMesajTepkiBulutuState extends State<WhatsappMesajTepkiBulutu> {
  bool _tumEmojilerAcik = false;

  static const _hizliEmojiler = ['👍', '❤️', '😂', '😮', '🔥', '👏', '💪', '🎉'];
  static const _genisEmojiler = [
    '👍', '❤️', '😂', '😮', '😢', '🙏',
    '🔥', '👏', '💪', '🎉', '🏆', '🥇',
    '⚡', '🚀', '💯', '✅', '🙌', '🤩',
    '😎', '🤝', '💥', '🌟', '🏃', '🧘',
  ];

  @override
  Widget build(BuildContext context) {
    final ekran = MediaQuery.of(context).size;
    final kartZemin = UygulamaRenkleri.kartZemini(context);
    final yukseltilmis = UygulamaRenkleri.yukseltilmisZemin(context);
    final kenarlik = UygulamaRenkleri.kenarlik(context);
    final birincil = UygulamaRenkleri.birincil(context);
    final metinBirincil = UygulamaRenkleri.metinBirincil(context);
    final metinIkincil = UygulamaRenkleri.metinIkincil(context);

    // Yüzen bulutu dokunulan noktanın üstüne konumlandır (ekran dışına taşmadan)
    final double ustKonum = (widget.dokunmaKonumu.dy - 140).clamp(70.0, ekran.height - 270);

    return Material(
      type: MaterialType.transparency,
      child: Stack(
        children: [
          Positioned.fill(
            child: GestureDetector(
              onTap: () => Navigator.of(context).pop(),
              behavior: HitTestBehavior.opaque,
            ),
          ),
          Positioned(
            top: ustKonum,
            left: 20,
            right: 20,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // 1. YÜZEN OVAL EMOJİ BULUTU
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  decoration: BoxDecoration(
                    color: kartZemin,
                    borderRadius: BorderRadius.circular(_tumEmojilerAcik ? 20 : 32),
                    border: Border.all(color: kenarlik, width: 1),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.25),
                        blurRadius: 16,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: _tumEmojilerAcik
                      ? Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          alignment: WrapAlignment.center,
                          children: _genisEmojiler.map((emoji) {
                            return InkWell(
                              borderRadius: BorderRadius.circular(18),
                              onTap: () {
                                Navigator.of(context).pop();
                                widget.onEmojiSecildi(emoji);
                              },
                              child: Padding(
                                padding: const EdgeInsets.all(6),
                                child: Text(emoji, style: const TextStyle(fontSize: 24)),
                              ),
                            );
                          }).toList(),
                        )
                      : SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              ..._hizliEmojiler.map((emoji) {
                                return InkWell(
                                  borderRadius: BorderRadius.circular(20),
                                  onTap: () {
                                    Navigator.of(context).pop();
                                    widget.onEmojiSecildi(emoji);
                                  },
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                    child: Text(emoji, style: const TextStyle(fontSize: 24)),
                                  ),
                                );
                              }),
                              const SizedBox(width: 4),
                              InkWell(
                                borderRadius: BorderRadius.circular(16),
                                onTap: () => setState(() => _tumEmojilerAcik = true),
                                child: CircleAvatar(
                                  radius: 15,
                                  backgroundColor: yukseltilmis,
                                  child: Icon(Icons.add, size: 18, color: metinIkincil),
                                ),
                              ),
                            ],
                          ),
                        ),
                ),

                const SizedBox(height: 10),

                // 2. KOMPAKT WHATSAPP TARZI AKSİYON KUTUSU (Başa Sabitle + Metni Kopyala)
                Container(
                  width: 220,
                  decoration: BoxDecoration(
                    color: kartZemin,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: kenarlik, width: 1),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.22),
                        blurRadius: 14,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      InkWell(
                        onTap: () {
                          Navigator.of(context).pop();
                          widget.onSabitleDegistir();
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                          child: Row(
                            children: [
                              Icon(
                                widget.mesaj.sabitlendiMi ? Icons.push_pin_outlined : Icons.push_pin,
                                size: 18,
                                color: birincil,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  widget.mesaj.sabitlendiMi ? 'Sabitlemeyi Kaldır' : 'Başa Sabitle 📌',
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w600,
                                    color: metinBirincil,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      Divider(height: 1, color: kenarlik),
                      InkWell(
                        onTap: () async {
                          final metin = widget.mesaj.metin;
                          final messenger = ScaffoldMessenger.of(context);
                          Navigator.of(context).pop();
                          await Clipboard.setData(ClipboardData(text: metin));
                          messenger.showSnackBar(
                            const SnackBar(
                              content: Text('Mesaj kopyalandı 📋'),
                              duration: Duration(seconds: 2),
                            ),
                          );
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                          child: Row(
                            children: [
                              Icon(Icons.copy_outlined, size: 18, color: metinIkincil),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  'Metni Kopyala',
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w600,
                                    color: metinBirincil,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
