/**
 * Unicorn — Gemini Proxy
 * Vercel Serverless Function: /api/gemini
 *
 * Environment variables (set in Vercel dashboard):
 *   GEMINI_API_KEY  — your Google AI API key
 *   APP_TOKEN       — shared secret with the iOS app
 */

const GEMINI_BASE = "https://generativelanguage.googleapis.com/v1beta/models";
const ALLOWED_MODELS = [
  "gemini-3-flash-preview",
  "gemini-2.5-flash",
  "gemini-2.0-flash",
];

export default async function handler(req, res) {
  // CORS
  res.setHeader("Access-Control-Allow-Origin", "*");
  res.setHeader("Access-Control-Allow-Methods", "POST, OPTIONS");
  res.setHeader("Access-Control-Allow-Headers", "Content-Type, X-App-Token");

  if (req.method === "OPTIONS") return res.status(204).end();
  if (req.method !== "POST") return res.status(405).json({ error: "Method not allowed" });

  // Auth
  const token = req.headers["x-app-token"];
  if (!token || token !== process.env.APP_TOKEN) {
    return res.status(401).json({ error: "Unauthorized" });
  }

  // Model from query param: /api/gemini?model=gemini-3-flash-preview
  const model = req.query.model;
  if (!model || !ALLOWED_MODELS.includes(model)) {
    return res.status(400).json({ error: `Model '${model}' not allowed` });
  }

  const geminiURL = `${GEMINI_BASE}/${model}:generateContent?key=${process.env.GEMINI_API_KEY}`;

  try {
    const upstream = await fetch(geminiURL, {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify(req.body),
    });

    const data = await upstream.json();
    return res.status(upstream.status).json(data);
  } catch (err) {
    return res.status(500).json({ error: "Upstream fetch failed", detail: err.message });
  }
}
