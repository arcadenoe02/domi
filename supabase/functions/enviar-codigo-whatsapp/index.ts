// Domi · Envía el código de verificación por WhatsApp (Meta WhatsApp Cloud API).
// Secretos necesarios en Supabase (Edge Functions > Secrets):
//   WHATSAPP_TOKEN            token permanente del usuario de sistema de Meta
//   WHATSAPP_PHONE_NUMBER_ID  id del número de Domi en WhatsApp Business
//   WHATSAPP_PLANTILLA        nombre de la plantilla de autenticación aprobada (p. ej. codigo_domi)
// SUPABASE_URL, SUPABASE_ANON_KEY y SUPABASE_SERVICE_ROLE_KEY los pone Supabase.
import { createClient } from "npm:@supabase/supabase-js@2";

const cors = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
};

const responder = (cuerpo: unknown, status = 200) =>
  new Response(JSON.stringify(cuerpo), { status, headers: { ...cors, "Content-Type": "application/json" } });

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: cors });

  // 1. ¿Quién lo pide? (sesión del usuario)
  const usuario = createClient(Deno.env.get("SUPABASE_URL")!, Deno.env.get("SUPABASE_ANON_KEY")!, {
    global: { headers: { Authorization: req.headers.get("Authorization") ?? "" } },
  });
  const { data: { user } } = await usuario.auth.getUser();
  if (!user) return responder({ error: "Inicia sesión primero" }, 401);

  // 2. Crear el código (solo el servidor puede, con service_role).
  const admin = createClient(Deno.env.get("SUPABASE_URL")!, Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!);
  const { data, error } = await admin.rpc("crear_codigo_whatsapp", { p_perfil: user.id });
  if (error) return responder({ error: error.message }, 400);
  const { codigo, telefono } = data[0];

  // Número colombiano en formato internacional: 57 + 10 dígitos.
  const digitos = String(telefono).replace(/\D/g, "");
  const para = digitos.length === 10 ? `57${digitos}` : digitos;

  // 3. Enviar la plantilla de autenticación con el código.
  const r = await fetch(
    `https://graph.facebook.com/v23.0/${Deno.env.get("WHATSAPP_PHONE_NUMBER_ID")}/messages`,
    {
      method: "POST",
      headers: {
        Authorization: `Bearer ${Deno.env.get("WHATSAPP_TOKEN")}`,
        "Content-Type": "application/json",
      },
      body: JSON.stringify({
        messaging_product: "whatsapp",
        to: para,
        type: "template",
        template: {
          name: Deno.env.get("WHATSAPP_PLANTILLA") ?? "codigo_domi",
          language: { code: "es" },
          components: [
            { type: "body", parameters: [{ type: "text", text: codigo }] },
            { type: "button", sub_type: "url", index: "0", parameters: [{ type: "text", text: codigo }] },
          ],
        },
      }),
    },
  );
  if (!r.ok) {
    console.error("WhatsApp:", await r.text());
    return responder({ error: "No pudimos enviar el WhatsApp. Revisa el número e intenta de nuevo." }, 502);
  }
  return responder({ enviado: true });
});
