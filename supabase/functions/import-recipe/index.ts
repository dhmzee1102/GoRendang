import "jsr:@supabase/functions-js/edge-runtime.d.ts";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

// Gemini is sometimes overloaded (503) or rate limited (429). Those are
// temporary, so retry and then fall back to the next model before giving up.
const GEMINI_MODELS = ["gemini-2.5-flash", "gemini-2.5-flash-lite", "gemini-2.0-flash"];
const ATTEMPTS_PER_MODEL = 2;
const RETRY_DELAY_MS = 1000;
const REQUEST_TIMEOUT_MS = 20_000;
// Fetching the recipe page itself, before Gemini is called.
const SOURCE_TIMEOUT_MS = 8_000;
// The whole request (page fetch + Gemini) must finish within this, so we
// answer before the app gives up at 120s.
const TOTAL_BUDGET_MS = 90_000;
// Not worth starting another Gemini attempt with less time left than this.
const MIN_ATTEMPT_MS = 5_000;
// Overloaded upstream: worth retrying the same model.
const RETRYABLE_STATUSES = new Set([500, 502, 503, 504]);
// Credentials/permission problems: no other model will work either.
const FATAL_STATUSES = new Set([401, 403]);

function sleep(ms: number) {
  return new Promise((resolve) => setTimeout(resolve, ms));
}

type GeminiResult =
  | { ok: true; rawJson: string }
  | { ok: false; busy: boolean; detail: string };

async function callGemini(
  prompt: string,
  apiKey: string,
  deadline: number
): Promise<GeminiResult> {
  let lastDetail = "";
  // True if any model was overloaded/unreachable, i.e. trying later may work.
  let sawTemporary = false;

  for (const model of GEMINI_MODELS) {
    for (let attempt = 1; attempt <= ATTEMPTS_PER_MODEL; attempt++) {
      const remaining = deadline - Date.now();
      if (remaining < MIN_ATTEMPT_MS) {
        return { ok: false, busy: sawTemporary, detail: lastDetail };
      }

      let res: Response;
      try {
        res = await fetch(
          `https://generativelanguage.googleapis.com/v1beta/models/${model}:generateContent`,
          {
            method: "POST",
            headers: { "Content-Type": "application/json", "x-goog-api-key": apiKey },
            body: JSON.stringify({
              contents: [{ parts: [{ text: prompt }] }],
              generationConfig: { responseMimeType: "application/json" },
            }),
            signal: AbortSignal.timeout(Math.min(REQUEST_TIMEOUT_MS, remaining)),
          }
        );
      } catch (err) {
        // Network error or timeout. Only the error name is kept: the message
        // can contain the request URL.
        lastDetail = `${model}: ${err instanceof Error ? err.name : "fetch failed"}`;
        sawTemporary = true;
        if (attempt < ATTEMPTS_PER_MODEL) await sleep(RETRY_DELAY_MS * attempt);
        continue;
      }

      if (res.ok) {
        const data = await res.json();
        const rawJson = data?.candidates?.[0]?.content?.parts?.[0]?.text;
        if (rawJson) return { ok: true, rawJson };
        lastDetail = `${model}: empty response`;
        break; // e.g. blocked by a safety filter: try the next model
      }

      lastDetail = `${model} (${res.status}): ${await res.text()}`;
      // A bad key will not get better with another model or another try.
      if (FATAL_STATUSES.has(res.status)) return { ok: false, busy: false, detail: lastDetail };
      if (res.status === 429) {
        // Rate limits last longer than a retry delay: move on to the next model.
        sawTemporary = true;
        break;
      }
      if (!RETRYABLE_STATUSES.has(res.status)) break; // e.g. a model that was retired
      sawTemporary = true;
      if (attempt < ATTEMPTS_PER_MODEL) await sleep(RETRY_DELAY_MS * attempt);
    }
  }
  return { ok: false, busy: sawTemporary, detail: lastDetail };
}

function jsonResponse(body: unknown, status = 200) {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...corsHeaders, "Content-Type": "application/json" },
  });
}

function detectPlatform(url: string): "tiktok" | "instagram" | "web" {
  const lower = url.toLowerCase();
  if (lower.includes("tiktok.com")) return "tiktok";
  if (lower.includes("instagram.com")) return "instagram";
  return "web";
}

function extractMeta(html: string, property: string): string {
  const regex = new RegExp(
    `<meta[^>]+(?:property|name)=["']${property}["'][^>]+content=["']([^"']+)["']`,
    "i"
  );
  const match = html.match(regex);
  return match ? match[1] : "";
}

function stripHtml(html: string): string {
  return html
    .replace(/<script[\s\S]*?<\/script>/gi, " ")
    .replace(/<style[\s\S]*?<\/style>/gi, " ")
    .replace(/<[^>]+>/g, " ")
    .replace(/\s+/g, " ")
    .trim()
    .slice(0, 12000);
}

async function fetchSourceContent(url: string, platform: string) {
  let text = "";
  let imageUrl = "";

  if (platform === "tiktok") {
    try {
      const oembedRes = await fetch(
        `https://www.tiktok.com/oembed?url=${encodeURIComponent(url)}`,
        { signal: AbortSignal.timeout(SOURCE_TIMEOUT_MS) }
      );
      if (oembedRes.ok) {
        const data = await oembedRes.json();
        text += `Title/Caption: ${data.title ?? ""}\nAuthor: ${data.author_name ?? ""}\n`;
        imageUrl = data.thumbnail_url ?? "";
      }
    } catch {
      // fallback to HTML fetch below
    }
  }

  try {
    const res = await fetch(url, {
      headers: {
        "User-Agent":
          "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36",
      },
      signal: AbortSignal.timeout(SOURCE_TIMEOUT_MS),
    });
    if (res.ok) {
      const html = await res.text();
      const ogTitle = extractMeta(html, "og:title");
      const ogDesc = extractMeta(html, "og:description");
      const ogImage = extractMeta(html, "og:image");
      if (!imageUrl && ogImage) imageUrl = ogImage;
      if (ogTitle || ogDesc) {
        text += `OG Title: ${ogTitle}\nOG Description: ${ogDesc}\n`;
      }
      if (platform === "web") {
        text += `\nPage Content:\n${stripHtml(html)}`;
      }
    }
  } catch {
    // ignore fetch errors if oEmbed already succeeded
  }

  return { text: text.trim(), imageUrl };
}

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }

  try {
    const { url } = await req.json();
    if (!url || typeof url !== "string") {
      return jsonResponse({ error: "Missing 'url' in request body", code: "bad_request" }, 400);
    }

    const geminiKey = Deno.env.get("GEMINI_API_KEY");
    if (!geminiKey) {
      console.error("GEMINI_API_KEY secret is not configured in Supabase");
      return jsonResponse({ error: "Internal error", code: "internal" }, 500);
    }

    const deadline = Date.now() + TOTAL_BUDGET_MS;
    const platform = detectPlatform(url);
    const { text, imageUrl } = await fetchSourceContent(url, platform);

    const prompt = `You are a culinary AI for Cooked!, a Malaysian & global home-cooking app.
Extract or generate a complete, structured recipe from the following ${platform} link and content.
If the content is only a short caption or title, infer realistic, authentic ingredients and clear step-by-step instructions.

Source URL: ${url}
Extracted Content:
${text || "(No text extracted; infer from URL slug if possible)"}

Return ONLY valid JSON with this exact structure:
{
  "name": "Recipe Title",
  "calories": 450,
  "duration": 30,
  "rating": 4.8,
  "reviews": 1,
  "image_url": "${imageUrl || "assets/nasi_goreng.jpeg"}",
  "category": "Main",
  "cuisine": "Malaysian",
  "difficulty": "Easy",
  "ingredients": [
    { "name": "Ingredient name", "quantity": "200g", "icon": "🍲" }
  ],
  "steps": [
    "Step 1 instruction...",
    "Step 2 instruction..."
  ]
}`;

    const gemini = await callGemini(prompt, geminiKey, deadline);
    if (!gemini.ok) {
      console.error("Gemini failed:", gemini.detail);
      // `code` lets the app show a friendly message; `busy` means "try again".
      return jsonResponse(
        {
          error: gemini.busy
            ? "The AI service is busy right now. Please try again in a minute."
            : "The AI service could not read this recipe.",
          code: gemini.busy ? "ai_busy" : "ai_failed",
        },
        gemini.busy ? 503 : 502
      );
    }

    let recipe;
    try {
      recipe = JSON.parse(gemini.rawJson);
    } catch {
      console.error("Gemini returned invalid JSON");
      return jsonResponse(
        { error: "The AI service could not read this recipe.", code: "ai_failed" },
        502
      );
    }
    return jsonResponse({ recipe, platform });
  } catch (err) {
    // Log the real error here only: it can contain URLs or other internals.
    console.error("import-recipe failed:", err);
    return jsonResponse({ error: "Internal error", code: "internal" }, 500);
  }
});
