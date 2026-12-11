// Shared Gemini helper for AutoWave Edge Functions that need structured (JSON)
// answers: the quiz and the car scanner.
// Secret: GEMINI_API_KEY. Optional: GEMINI_MODEL to pin a model.
import { env } from "./http.ts";

const GEMINI_KEY = env("GEMINI_API_KEY");
const MODELS = [env("GEMINI_MODEL"), "gemini-flash-latest", "gemini-3.5-flash", "gemini-2.5-flash"].filter(Boolean);

export const geminiConfigured = () => GEMINI_KEY !== "";

/** Asks Gemini for a JSON object and returns it parsed. Tries each model in turn. */
export async function askGeminiJson(
  system: string,
  parts: unknown[],
  opts: { temperature?: number; maxOutputTokens?: number } = {},
): Promise<any> {
  let lastErr = "";
  for (const model of MODELS) {
    const r = await fetch(`https://generativelanguage.googleapis.com/v1beta/models/${model}:generateContent`, {
      method: "POST",
      headers: { "Content-Type": "application/json", "x-goog-api-key": GEMINI_KEY },
      body: JSON.stringify({
        systemInstruction: { parts: [{ text: system }] },
        contents: [{ role: "user", parts }],
        generationConfig: {
          temperature: opts.temperature ?? 0.4,
          maxOutputTokens: opts.maxOutputTokens ?? 2000,
          responseMimeType: "application/json",
        },
      }),
    });
    const j = await r.json().catch(() => ({}));
    if (r.ok) {
      const text = (j?.candidates?.[0]?.content?.parts ?? [])
        .filter((p: any) => typeof p.text === "string" && !p.thought)
        .map((p: any) => p.text)
        .join("")
        .trim();
      try {
        // Models sometimes wrap JSON in a code fence even when told not to.
        return JSON.parse(text.replace(/^```(?:json)?\s*|\s*```$/g, ""));
      } catch {
        lastErr = "not json";
        continue;
      }
    }
    lastErr = j?.error?.message ?? String(r.status);
    if (![404, 429, 500, 503].includes(r.status)) break;
  }
  throw new Error(lastErr);
}

/** Cheap per-instance limiter so one account can't run up the AI bill. */
const hits = new Map<string, number[]>();
export function tooMany(key: string, limit: number, windowMs = 3600_000): boolean {
  const now = Date.now();
  const recent = (hits.get(key) ?? []).filter((t) => now - t < windowMs);
  if (recent.length >= limit) {
    hits.set(key, recent);
    return true;
  }
  recent.push(now);
  hits.set(key, recent);
  return false;
}
