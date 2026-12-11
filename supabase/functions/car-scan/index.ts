// AutoWave Scan: AI looks at photos of a car and says where the problem likely is.
//   POST { "photos": [base64 JPEG, up to 4], "note"?: "squeaks when braking", "language": "English", "audience": "driver" | "mechanic" }
//   -> { readable, summary, vehicle?, drive: "yes"|"caution"|"no",
//        findings: [{ part, issue, severity, confidence, cause, check, photo, box: [ymin,xmin,ymax,xmax] on 0-1000 }],
//        advice, service }
// It is a visual aid, not a diagnosis. Secret: GEMINI_API_KEY.
import { callerClient, cors, json } from "../_shared/http.ts";
import { askGeminiJson, geminiConfigured, tooMany } from "../_shared/gemini.ts";

const LANGUAGES = ["English", "Nigerian Pidgin", "Yoruba", "Hausa", "Igbo", "French", "Swahili", "Arabic", "Portuguese", "Amharic", "Zulu"];
const SERVICES = ["General repair", "Engine repair", "Battery & electrics", "Brakes", "Tyres & vulcanising", "Towing", "AC & cooling", "Diagnostics", "Oil change"];
const HOURLY_LIMIT = 15;
const MAX_PHOTOS = 4;
const MAX_PHOTO_CHARS = 3_000_000; // about 2.2 MB of image each

function systemPrompt(language: string, audience: string) {
  const who = audience === "mechanic"
    ? "The reader is a professional mechanic: use proper part names and say which tests or tools to use to confirm."
    : "The reader is a driver with no mechanical training: use plain words, say what the part does, and avoid jargon.";
  return `You are the AutoWave Scan assistant. You look at photos of a vehicle and point out visible faults or warning signs, and say where they are.
${who}
Write all text in ${language} (keep part names like "battery" in English if unsure).

Return ONLY one JSON object:
{
 "readable": boolean,          // false if the photos do not show a vehicle or are too dark/blurry to judge
 "vehicle": string,            // e.g. "Silver Toyota Corolla, about 2010", or "" if unsure
 "summary": string,            // at most 35 words: the main thing you found
 "drive": "yes" | "caution" | "no",   // is it safe to keep driving
 "findings": [ {               // 0 to 5, most important first
   "part": string,             // e.g. "Front-left tyre"
   "issue": string,            // what looks wrong, at most 20 words
   "severity": "low" | "medium" | "high",
   "confidence": integer 0-100,
   "cause": string,            // likely cause, at most 30 words
   "check": string,            // what to check or do next, at most 30 words
   "photo": integer,           // 0-based index of the photo where it is visible
   "box": [ymin, xmin, ymax, xmax]  // tight box around it in that photo, each 0-1000; omit if it cannot be pinpointed
 } ],
 "advice": string,             // at most 45 words: what to do now
 "service": one of ${JSON.stringify(SERVICES)} or ""
}

Rules:
- Only report what you can actually see or what the driver's note strongly suggests. Never invent a fault. If the car looks fine, return no findings and say so.
- Lower the confidence when the view is partial. You cannot hear, smell, or measure anything: say a mechanic must confirm.
- Brakes, steering, fuel leaks, smoke, burning smells, badly worn or bulging tyres, or any fault that makes driving risky: severity "high" and drive "no" or "caution".
- Never give steps that are dangerous for a non-mechanic (high-voltage systems, hot engines, fuel, lifting the car, opening the radiator cap).
- Do not identify people, read number plates aloud, or comment on anything except the vehicle.`;
}

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: cors });
  if (req.method !== "POST") return json({ error: "method not allowed" }, 405);
  if (!geminiConfigured()) return json({ error: "The car scanner isn't configured yet" }, 503);
  const caller = await callerClient(req);
  if (!caller) return json({ error: "unauthorized" }, 401);
  if (tooMany(`scan:${caller.uid}`, HOURLY_LIMIT)) {
    return json({ error: "You've run a lot of scans this hour. Take a short break and try again soon." }, 429);
  }

  let b: { photos?: unknown; note?: string; language?: string; audience?: string };
  try { b = await req.json(); } catch { return json({ error: "invalid json" }, 400); }
  const photos = (Array.isArray(b.photos) ? b.photos : [])
    .filter((p): p is string => typeof p === "string" && p.length > 100 && p.length <= MAX_PHOTO_CHARS)
    .slice(0, MAX_PHOTOS);
  if (photos.length === 0) return json({ error: "Take at least one photo of the car first." }, 400);
  const language = LANGUAGES.includes(b.language ?? "") ? b.language! : "English";
  const audience = b.audience === "mechanic" ? "mechanic" : "driver";
  const note = String(b.note ?? "").trim().slice(0, 400);

  const parts: unknown[] = [];
  photos.forEach((data, i) => {
    parts.push({ text: `Photo ${i}:` });
    parts.push({ inlineData: { mimeType: "image/jpeg", data } });
  });
  parts.push({ text: note ? `The driver says: "${note}". Now analyse the photos.` : "Now analyse the photos." });

  try {
    const out = await askGeminiJson(systemPrompt(language, audience), parts, { temperature: 0.2, maxOutputTokens: 2500 });
    const findings = (Array.isArray(out?.findings) ? out.findings : []).slice(0, 5);
    return json({
      readable: out?.readable !== false,
      vehicle: typeof out?.vehicle === "string" ? out.vehicle : "",
      summary: typeof out?.summary === "string" ? out.summary : "",
      drive: ["yes", "caution", "no"].includes(out?.drive) ? out.drive : "caution",
      findings,
      advice: typeof out?.advice === "string" ? out.advice : "",
      service: SERVICES.includes(out?.service) ? out.service : "",
    });
  } catch (_e) {
    return json({ error: "The scanner is busy right now. Try again in a moment." }, 502);
  }
});
