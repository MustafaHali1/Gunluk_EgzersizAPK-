package com.mustafahali.gunluk_egzersiz

import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.PowerManager
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    companion object {
        private const val KANAL_ADI = "com.mustafahali.gunlukegzersiz/alarm"
        private const val PIL_KANAL_ADI = "com.mustafahali.gunlukegzersiz/pil"
    }

    private var alarmKanali: MethodChannel? = null
    private var bekleyenRutinId: Int? = null
    private var bekleyenTetiklenmeMilis: Long? = null
    private var bekleyenSaatMetni: String? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        val rutinIdExtra = intent?.getIntExtra("acilis_rutin_id", -1) ?: -1
        if (rutinIdExtra > 0) {
            bekleyenRutinId = rutinIdExtra
            val tetikExtra = intent?.getLongExtra("acilis_tetiklenme_milis", 0L) ?: 0L
            bekleyenTetiklenmeMilis = if (tetikExtra > 0L) tetikExtra else System.currentTimeMillis()
            bekleyenSaatMetni = intent?.getStringExtra("acilis_saat_metni")
        }

        alarmKanali = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            KANAL_ADI,
        ).apply {
            setMethodCallHandler { call, result ->
                when (call.method) {
                    "tumAlarmlariKur" -> {
                        @Suppress("UNCHECKED_CAST")
                        val alarmlar = call.arguments as? List<Map<String, Any?>> ?: emptyList()
                        RutinAlarmYoneticisi.tumAlarmlariKur(applicationContext, alarmlar)
                        result.success(true)
                    }
                    "tumAlarmlariIptalEt" -> {
                        RutinAlarmYoneticisi.tumAlarmlariIptalEt(applicationContext)
                        result.success(true)
                    }
                    "simdiTestAlarmiCal" -> {
                        val args = call.arguments as? Map<*, *>
                        val rutinId = (args?.get("rutinId") as? Number)?.toInt() ?: 0
                        val rutinAdi = args?.get("rutinAdi") as? String ?: "Rutin"
                        val muzikYolu = args?.get("muzikYolu") as? String

                        val servisIntent = Intent(applicationContext, RutinAlarmServisi::class.java).apply {
                            action = RutinAlarmServisi.ACTION_BASLAT
                            putExtra("rutinId", rutinId)
                            putExtra("rutinAdi", rutinAdi)
                            putExtra("muzikYolu", muzikYolu)
                        }
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                            applicationContext.startForegroundService(servisIntent)
                        } else {
                            applicationContext.startService(servisIntent)
                        }
                        val aktiviteIntent = Intent(this@MainActivity, RutinAlarmAktivitesi::class.java).apply {
                            putExtra("rutinId", rutinId)
                            putExtra("rutinAdi", rutinAdi)
                            putExtra("muzikYolu", muzikYolu)
                            putExtra("tetiklenmeMilis", System.currentTimeMillis())
                        }
                        startActivity(aktiviteIntent)
                        result.success(true)
                    }
                    "alarmiDurdur" -> {
                        val durdurIntent = Intent(applicationContext, RutinAlarmServisi::class.java).apply {
                            action = RutinAlarmServisi.ACTION_DURDUR
                        }
                        applicationContext.startService(durdurIntent)
                        result.success(true)
                    }
                    "varsayilanErtelemeKaydet" -> {
                        val dakika = (call.arguments as? Number)?.toInt() ?: 15
                        RutinAlarmYoneticisi.varsayilanErtelemeDakikasiKaydet(
                            applicationContext,
                            dakika,
                        )
                        result.success(true)
                    }
                    "acilisRutinIdGetir" -> {
                        val id = bekleyenRutinId
                        bekleyenRutinId = null
                        bekleyenTetiklenmeMilis = null
                        result.success(id)
                    }
                    "acilisRutinBilgisiGetir" -> {
                        val id = bekleyenRutinId
                        val tetik = bekleyenTetiklenmeMilis
                        val saat = bekleyenSaatMetni ?: ""
                        bekleyenRutinId = null
                        bekleyenTetiklenmeMilis = null
                        bekleyenSaatMetni = null
                        if (id != null && id > 0) {
                            result.success(
                                mapOf(
                                    "rutinId" to id,
                                    "tetiklenmeMilis" to (tetik ?: System.currentTimeMillis()),
                                    "saatMetni" to saat,
                                ),
                            )
                        } else {
                            result.success(null)
                        }
                    }
                    else -> result.notImplemented()
                }
            }
        }

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            PIL_KANAL_ADI,
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "pilOptimizasyonuDevreDisiMi" -> {
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                        val pm = getSystemService(Context.POWER_SERVICE) as PowerManager
                        result.success(pm.isIgnoringBatteryOptimizations(packageName))
                    } else {
                        result.success(true)
                    }
                }
                "pilOptimizasyonuAyariniAc" -> {
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                        val intent = Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS).apply {
                            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        }
                        try {
                            startActivity(intent)
                        } catch (_: Exception) {
                            val fallback = Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS).apply {
                                data = Uri.parse("package:$packageName")
                                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                            }
                            startActivity(fallback)
                        }
                    }
                    result.success(true)
                }
                else -> result.notImplemented()
            }
        }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        val rutinId = intent.getIntExtra("acilis_rutin_id", -1)
        if (rutinId > 0) {
            val tetikExtra = intent.getLongExtra("acilis_tetiklenme_milis", 0L)
            val tetik = if (tetikExtra > 0L) tetikExtra else System.currentTimeMillis()
            val saat = intent.getStringExtra("acilis_saat_metni") ?: ""
            bekleyenRutinId = rutinId
            bekleyenTetiklenmeMilis = tetik
            bekleyenSaatMetni = saat
            alarmKanali?.invokeMethod(
                "rutinAc",
                mapOf(
                    "rutinId" to rutinId,
                    "tetiklenmeMilis" to tetik,
                    "saatMetni" to saat,
                ),
            )
        }
    }
}
