/**
 * Unicorn — Gemini API Proxy
 * Cloudflare Worker that holds the Gemini key server-side.
 *
 * Secrets (set via wrangler secret put):
 *   GEMINI_API_KEY  — your Google AI API key
 *   APP_TOKEN       — a random secret shared with the iOS app
 *
 * Request format from iOS app:
 *   POST /gemini/{model}
 *   Header: X-App-Token: <APP_TOKEN>
 *   Body:   Gemini generateContent JSON payload
 */

const GEMINI_BASE = "https://generativelanguage.googleapis.com/v1beta/models";
const ALLOWED_MODELS = [
  "gemini-3-flash-preview",
  "gemini-2.5-flash",
  "gemini-2.0-flash",
];

export default {
  async fetch(request, env) {
    // ── CORS preflight ──────────────────────────────────────────────
    if (request.method === "OPTIONS") {
      return corsResponse(new Response(null, { status: 204 }));
    }

    // ── Auth: check app token ───────────────────────────────────────
    const token = request.headers.get("X-App-Token");
    if (!token || token !== env.APP_TOKEN) {
      return corsResponse(new Response("Unauthorized", { status: 401 }));
    }

    // ── Route: POST /gemini/{model} ─────────────────────────────────
    const url = new URL(request.url);
    const parts = url.pathname.split("/").filter(Boolean); // ["gemini", "{model}"]

    if (request.method !== "POST" || parts[0] !== "gemini" || !parts[1]) {
      return corsResponse(new Response("Not Found", { status: 404 }));
    }

    const model = parts[1];
    if (!ALLOWED_MODELS.includes(model)) {
      return corsResponse(
        new Response(`Model '${model}' not allowed`, { status: 400 })
      );
    }

    // ── Forward to Gemini ───────────────────────────────────────────
    const geminiURL = `${GEMINI_BASE}/${model}:generateContent?key=${env.GEMINI_API_KEY}`;

    let body;
    try {
      body = await request.text();
    } catch {
      return corsResponse(new Response("Bad request body", { status: 400 }));
    }

    const upstream = await fetch(geminiURL, {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body,
    });

    const responseText = await upstream.text();
    return corsResponse(
      new Response(responseText, {
        status: upstream.status,
        headers: { "Content-Type": "application/json" },
      })
    );
  },
};

function corsResponse(response) {
  const r = new Response(response.body, response);
  r.headers.set("Access-Control-Allow-Origin", "*");
  r.headers.set("Access-Control-Allow-Methods", "POST, OPTIONS");
  r.headers.set("Access-Control-Allow-Headers", "Content-Type, X-App-Token");
  return r;
}
