import "jsr:@supabase/functions-js/edge-runtime.d.ts";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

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
        `https://www.tiktok.com/oembed?url=${encodeURIComponent(url)}`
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
      return new Response(JSON.stringify({ error: "Missing 'url' in request body" }), {
        status: 400,
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      });
    }

    const geminiKey = Deno.env.get("GEMINI_API_KEY");
    if (!geminiKey) {
      return new Response(
        JSON.stringify({ error: "GEMINI_API_KEY secret is not configured in Supabase" }),
        {
          status: 500,
          headers: { ...corsHeaders, "Content-Type": "application/json" },
        }
      );
    }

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

    const geminiRes = await fetch(
      `https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent?key=${geminiKey}`,
      {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({
          contents: [{ parts: [{ text: prompt }] }],
          generationConfig: {
            responseMimeType: "application/json",
          },
        }),
      }
    );

    if (!geminiRes.ok) {
      const errText = await geminiRes.text();
      return new Response(
        JSON.stringify({ error: `Gemini API error: ${errText}` }),
        {
          status: 502,
          headers: { ...corsHeaders, "Content-Type": "application/json" },
        }
      );
    }

    const geminiData = await geminiRes.json();
    const rawJson = geminiData?.candidates?.[0]?.content?.parts?.[0]?.text;
    if (!rawJson) {
      return new Response(
        JSON.stringify({ error: "Empty response from Gemini" }),
        {
          status: 502,
          headers: { ...corsHeaders, "Content-Type": "application/json" },
        }
      );
    }

    const recipe = JSON.parse(rawJson);
    return new Response(JSON.stringify({ recipe, platform }), {
      headers: { ...corsHeaders, "Content-Type": "application/json" },
    });
  } catch (err) {
    return new Response(
      JSON.stringify({ error: err instanceof Error ? err.message : String(err) }),
      {
        status: 500,
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      }
    );
  }
});
