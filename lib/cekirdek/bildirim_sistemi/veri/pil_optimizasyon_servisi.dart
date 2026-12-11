// lib/cekirdek/bildirim_sistemi/veri/pil_optimizasyon_servisi.dart

import 'dart:io';
import 'package:flutter/services.dart';

/// Android OEM (Xiaomi, Samsung, Oppo, Huawei) arka plan pil kısıtlamasını
/// kontrol eder ve tek dokunuşla cihazın pil istisnası ekranını açar.
class PilOptimizasyonServisi {
  static const MethodChannel _kanal =
      MethodChannel('com.mustafahali.gunlukegzersiz/pil');

  static Future<bool> kisitlamaYokMu() async {
    if (!Platform.isAndroid) return true;
    try {
      final sonuc = await _kanal.invokeMethod<bool>('pilOptimizasyonuDevreDisiMi');
      return sonuc ?? true;
    } catch (_) {
      return true;
    }
  }

  static Future<void> ayarlariAc() async {
    if (!Platform.isAndroid) return;
    try {
      await _kanal.invokeMethod('pilOptimizasyonuAyariniAc');
    } catch (_) {}
  }
}
