// supabase/functions/bildirim-dagit/index.ts
// Dağıtım: supabase functions deploy bildirim-dagit --no-verify-jwt

import { serve } from "https://deno.land/std@0.224.0/http/server.ts";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
};

function base64UrlEncode(input: Uint8Array | string): string {
  const bytes = typeof input === "string" ? new TextEncoder().encode(input) : input;
  let binary = "";
  for (const b of bytes) binary += String.fromCharCode(b);
  return btoa(binary).replace(/\+/g, "-").replace(/\//g, "_").replace(/=+$/, "");
}

async function getGoogleAccessToken(sa: { client_email: string; private_key: string }): Promise<string> {
  const now = Math.floor(Date.now() / 1000);
  const header = base64UrlEncode(JSON.stringify({ alg: "RS256", typ: "JWT" }));
  const claimSet = base64UrlEncode(
    JSON.stringify({
      iss: sa.client_email,
      scope: "https://www.googleapis.com/auth/firebase.messaging https://www.googleapis.com/auth/datastore",
      aud: "https://oauth2.googleapis.com/token",
      exp: now + 3600,
      iat: now,
    }),
  );

  const pem = sa.private_key
    .replace("-----BEGIN PRIVATE KEY-----", "")
    .replace("-----END PRIVATE KEY-----", "")
    .replace(/\s+/g, "");
  const der = Uint8Array.from(atob(pem), (c) => c.charCodeAt(0));
  const key = await crypto.subtle.importKey(
    "pkcs8",
    der.buffer,
    { name: "RSASSA-PKCS1-v1_5", hash: "SHA-256" },
    false,
    ["sign"],
  );
  const sig = await crypto.subtle.sign("RSASSA-PKCS1-v1_5", key, new TextEncoder().encode(`${header}.${claimSet}`));
  const jwt = `${header}.${claimSet}.${base64UrlEncode(new Uint8Array(sig))}`;

  const res = await fetch("https://oauth2.googleapis.com/token", {
    method: "POST",
    headers: { "Content-Type": "application/x-www-form-urlencoded" },
    body: new URLSearchParams({
      grant_type: "urn:ietf:params:oauth:grant-type:jwt-bearer",
      assertion: jwt,
    }),
  });
  if (!res.ok) throw new Error(`OAuth2 token hatası: ${await res.text()}`);
  return (await res.json()).access_token;
}

function readStr(fields: Record<string, any> | undefined, key: string, def = ""): string {
  return fields?.[key]?.stringValue ?? def;
}

function readBool(fields: Record<string, any> | undefined, key: string, def = true): boolean {
  return typeof fields?.[key]?.booleanValue === "boolean" ? fields[key].booleanValue : def;
}

function readInt(fields: Record<string, any> | undefined, key: string, def: number): number {
  const v = fields?.[key]?.integerValue;
  return v !== undefined ? Number(v) : def;
}

function isMutedForUser(prefFields: Record<string, any> | undefined, tur: string, rutinId: string): boolean {
  if (!prefFields) return false;
  if (tur === "sohbetMesaji" && !readBool(prefFields, "kanalSohbetAcik", true)) return true;
  if ((tur === "kanitPaylasimi" || tur === "tepki") && !readBool(prefFields, "kanalKanitAcik", true)) return true;
  if (tur === "yarisDuyurusu" && !readBool(prefFields, "kanalYarisAcik", true)) return true;
  if (tur === "seriUyarisi" && !readBool(prefFields, "kanalSeriAcik", true)) return true;

  const sessizMap = prefFields.sessizRutinler?.mapValue?.fields;
  const kayit = sessizMap?.[rutinId]?.stringValue;
  if (kayit === "suresiz") return true;
  if (kayit) {
    const bitis = Date.parse(kayit);
    if (!Number.isNaN(bitis) && Date.now() < bitis) return true;
  }

  if (readBool(prefFields, "geceSessizligiAcik", true)) {
    const bas = readInt(prefFields, "geceBaslangicSaati", 22);
    const bit = readInt(prefFields, "geceBitisSaati", 8);
    // Türkiye UTC+3 yaklaşık sunucu saati kontrolü
    const saat = (new Date().getUTCHours() + 3) % 24;
    if (bas > bit ? (saat >= bas || saat < bit) : (saat >= bas && saat < bit)) {
      return true;
    }
  }
  return false;
}

serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: corsHeaders });

  try {
    const rawSa = Deno.env.get("FIREBASE_SERVICE_ACCOUNT_JSON");
    if (!rawSa) {
      return new Response(JSON.stringify({ error: "FIREBASE_SERVICE_ACCOUNT_JSON eksik." }), {
        status: 500,
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      });
    }

    const sa = JSON.parse(rawSa);
    const body = await req.json();
    const tur = String(body.tur ?? "sohbetMesaji");
    const rutinId = String(body.rutinId ?? "");
    const rutinAdi = String(body.rutinAdi ?? "Toplu Rutin");
    const gonderenId = String(body.gonderenId ?? "");
    const gonderenAdi = String(body.gonderenAdi ?? "Üye");
    const icerik = String(body.icerik ?? "");
    const hedefSekme = String(body.hedefSekme ?? "sohbet");

    if (!rutinId || !icerik) {
      return new Response(JSON.stringify({ error: "rutinId ve icerik zorunludur." }), {
        status: 400,
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      });
    }

    let baslik = rutinAdi;
    if (tur === "kanitPaylasimi") baslik = `📸 ${rutinAdi}`;
    if (tur === "tepki") baslik = `🔥 ${rutinAdi}`;
    if (tur === "yarisDuyurusu") baslik = `🏆 ${rutinAdi}`;

    const token = await getGoogleAccessToken(sa);
    const fsBase = `https://firestore.googleapis.com/v1/projects/${sa.project_id}/databases/(default)/documents`;
    const authHeader = { Authorization: `Bearer ${token}`, "Content-Type": "application/json" };

    // 1. Rutin üyelerini çek
    const uyelerRes = await fetch(`${fsBase}/toplu_rutinler/${encodeURIComponent(rutinId)}/uyeler?pageSize=200`, {
      headers: authHeader,
    });
    const uyelerJson = uyelerRes.ok ? await uyelerRes.json() : { documents: [] };
    const uyeDokumanlari: any[] = uyelerJson.documents ?? [];

    let gonderilenPush = 0;
    let silinenToken = 0;
    const simdiIso = new Date().toISOString();

    for (const uyeDoc of uyeDokumanlari) {
      const uid = String(uyeDoc.name.split("/").pop() ?? "");
      if (!uid || uid === gonderenId) continue;

      // 2. Alıcının bildirim tercihlerini oku
      const prefRes = await fetch(`${fsBase}/kullanicilar/${encodeURIComponent(uid)}/bildirim_tercihleri/genel`, {
        headers: authHeader,
      });
      const prefFields = prefRes.ok ? (await prefRes.json()).fields : undefined;
      if (isMutedForUser(prefFields, tur, rutinId)) continue;

      // 3. Uygulama içi bildirim kutusuna yaz
      await fetch(`${fsBase}/kullanicilar/${encodeURIComponent(uid)}/bildirim_kutusu`, {
        method: "POST",
        headers: authHeader,
        body: JSON.stringify({
          fields: {
            tur: { stringValue: tur },
            rutinId: { stringValue: rutinId },
            rutinAdi: { stringValue: rutinAdi },
            gonderenId: { stringValue: gonderenId },
            gonderenAdi: { stringValue: gonderenAdi },
            baslik: { stringValue: baslik },
            icerik: { stringValue: icerik },
            hedefSekme: { stringValue: hedefSekme },
            tarih: { stringValue: simdiIso },
            okunduMu: { booleanValue: false },
          },
        }),
      });

      // 4. Alıcının kayıtlı tüm cihaz token'larını çek
      const cihazRes = await fetch(`${fsBase}/kullanicilar/${encodeURIComponent(uid)}/cihazlar?pageSize=20`, {
        headers: authHeader,
      });
      const cihazDocs: any[] = cihazRes.ok ? (await cihazRes.json()).documents ?? [] : [];

      for (const cihazDoc of cihazDocs) {
        const fcmToken = readStr(cihazDoc.fields, "fcmToken");
        if (!fcmToken) continue;

        const fcmRes = await fetch(`https://fcm.googleapis.com/v1/projects/${sa.project_id}/messages:send`, {
          method: "POST",
          headers: authHeader,
          body: JSON.stringify({
            message: {
              token: fcmToken,
              android: { priority: "HIGH" },
              data: {
                tur,
                rutinId,
                rutinAdi,
                gonderenId,
                gonderenAdi,
                baslik,
                icerik,
                hedefSekme,
                tarih: simdiIso,
              },
            },
          }),
        });

        if (fcmRes.ok) {
          gonderilenPush++;
        } else {
          const errText = await fcmRes.text();
          // 5. Ölü / geçersiz token'ı otomatik sil
          if (errText.includes("UNREGISTERED") || errText.includes("NOT_FOUND")) {
            await fetch(`https://firestore.googleapis.com/v1/${cihazDoc.name}`, {
              method: "DELETE",
              headers: authHeader,
            });
            silinenToken++;
          }
        }
      }
    }

    return new Response(
      JSON.stringify({ ok: true, gonderilenPush, silinenToken }),
      { status: 200, headers: { ...corsHeaders, "Content-Type": "application/json" } },
    );
  } catch (err) {
    return new Response(JSON.stringify({ error: String(err) }), {
      status: 500,
      headers: { ...corsHeaders, "Content-Type": "application/json" },
    });
  }
});
