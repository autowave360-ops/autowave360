// AutoLearn quiz: a short multiple-choice quiz made fresh by AI.
//   POST { "topic": "Batteries & EVs", "level": "11-14", "language": "English", "count": 5 }
//   -> { "questions": [{ "question", "options": [4 strings], "answerIndex": 0-3, "explanation" }] }
// Secret: GEMINI_API_KEY.
import { callerClient, cors, json } from "../_shared/http.ts";
import { askGeminiJson, geminiConfigured, tooMany } from "../_shared/gemini.ts";

const LEVELS: Record<string, string> = {
  "7-10": "a child aged 7 to 10: very short sentences, everyday comparisons, no jargon",
  "11-14": "a learner aged 11 to 14: clear wording, at most two technical words per question",
  "15-18": "a secondary-school student aged 15 to 18: correct technical terms and simple reasoning",
  "adult": "an adult driver or vehicle owner: practical and direct",
};
const LANGUAGES = ["English", "Nigerian Pidgin", "Yoruba", "Hausa", "Igbo", "French", "Swahili", "Arabic", "Portuguese", "Amharic", "Zulu"];
const HOURLY_LIMIT = 20;

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: cors });
  if (req.method !== "POST") return json({ error: "method not allowed" }, 405);
  if (!geminiConfigured()) return json({ error: "AutoLearn isn't configured yet" }, 503);
  const caller = await callerClient(req);
  if (!caller) return json({ error: "unauthorized" }, 401);
  if (tooMany(`quiz:${caller.uid}`, HOURLY_LIMIT)) {
    return json({ error: "That's a lot of quizzes for one hour. Take a short break and try again soon." }, 429);
  }

  let b: { topic?: string; level?: string; language?: string; count?: number };
  try { b = await req.json(); } catch { return json({ error: "invalid json" }, 400); }
  const topic = String(b.topic ?? "").trim().slice(0, 60) || "cars, batteries, engines and the environment";
  const level = LEVELS[b.level ?? ""] ? b.level! : "11-14";
  const language = LANGUAGES.includes(b.language ?? "") ? b.language! : "English";
  const count = Math.min(Math.max(Number(b.count) || 5, 3), 8);

  const system = `You write quizzes for AutoLearn, the learning companion inside the AutoWave app, for African learners and drivers.
Write for ${LEVELS[level]}. Write in ${language}; keep widely used technical terms like "battery" in English.
Return ONLY a JSON object: {"questions":[{"question": string, "options": [exactly 4 short strings], "answerIndex": 0-3, "explanation": string of at most 40 words}]}.
Rules: exactly ${count} questions on "${topic}"; one clearly correct option; wrong options plausible but clearly wrong to someone who knows the topic;
vary where the correct option sits; use everyday African examples where natural; nothing dangerous to try; no personal information.`;

  try {
    const out = await askGeminiJson(system, [{ text: `Make the quiz now. Topic: ${topic}.` }], { temperature: 0.8, maxOutputTokens: 2500 });
    const questions = (Array.isArray(out?.questions) ? out.questions : [])
      .filter((q: any) =>
        typeof q?.question === "string" && Array.isArray(q?.options) && q.options.length === 4 &&
        Number.isInteger(q?.answerIndex) && q.answerIndex >= 0 && q.answerIndex < 4
      )
      .slice(0, count);
    if (questions.length === 0) return json({ error: "AutoLearn couldn't make a quiz this time. Try again." }, 502);
    return json({ questions });
  } catch (_e) {
    return json({ error: "AutoLearn is busy right now. Try again in a moment." }, 502);
  }
});
