// Edge Function: ask-notebook
// Answers a question using ONLY the logged-in user's notes.
//
// Request body:  { "question": "...", "course_id": "<uuid>" or null, "today": "YYYY-MM-DD" }
// Response:      { "answer": "...", "sources": [ <note rows used in the answer> ] }

import { createClient } from "npm:@supabase/supabase-js@2";

const DEFAULT_MODEL = "gemini-3.5-flash-lite";

// Limits that keep each request small (free quota).
const MAX_NOTES = 50;
const MAX_NOTE_CHARS = 1000;
const MAX_QUESTION_CHARS = 500;

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers":
    "authorization, x-client-info, apikey, content-type",
};

function reply(status: number, body: Record<string, unknown>) {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...corsHeaders, "Content-Type": "application/json" },
  });
}

const rules = `You answer a university student's questions about their own course notebook.
Rules:
- Use ONLY the notes given below. Never use outside knowledge.
- Never invent dates, names or course details.
- If the notes do not contain the answer, say clearly that you could not find it in their notes.
- "Today" is given so you can understand words like "next week" or "last lecture".
- Keep the answer short and clear, in the same language as the question. Plain text, no Markdown.
- Reply with JSON only, in exactly this form:
  {"answer": "your answer", "source_ids": ["id of each note you used"]}
- Use an empty list for source_ids if no note was used.`;

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: corsHeaders });

  try {
    // 1. Who is asking?
    const authHeader = req.headers.get("Authorization") ?? "";
    const supabase = createClient(
      Deno.env.get("SUPABASE_URL")!,
      Deno.env.get("SUPABASE_ANON_KEY")!,
      { global: { headers: { Authorization: authHeader } } },
    );
    const token = authHeader.replace("Bearer ", "");
    const { data: userData, error: userError } = await supabase.auth.getUser(token);
    if (userError || !userData.user) {
      return reply(401, { error: "Please log in again." });
    }

    // 2. Read the request.
    const { question, course_id, today } = await req.json();
    if (typeof question !== "string" || question.trim() === "") {
      return reply(400, { error: "Please write a question." });
    }
    const todayText = typeof today === "string" && /^\d{4}-\d{2}-\d{2}$/.test(today)
      ? today
      : new Date().toISOString().split("T")[0];

    // 3. Read the notes AS THIS USER (RLS), only the selected course if given.
    let query = supabase
      .from("notes")
      .select("*, courses(name)")
      .order("created_at", { ascending: false })
      .limit(MAX_NOTES);
    if (typeof course_id === "string") query = query.eq("course_id", course_id);
    const { data: notes, error: notesError } = await query;
    if (notesError) return reply(500, { error: "Could not read your notes." });

    if (!notes || notes.length === 0) {
      return reply(200, {
        answer: "You don't have any notes here yet, so I can't answer this.",
        sources: [],
      });
    }

    // 4. Build the notebook text for Gemini.
    const notebook = notes.map((n) =>
      [
        `[id: ${n.id}]`,
        `Course: ${n.courses?.name ?? ""}`,
        `Type: ${n.category}`,
        `Title: ${n.title}`,
        `Written on: ${String(n.created_at).split("T")[0]}`,
        n.event_date ? `Event date: ${n.event_date}` : "",
        `Content: ${String(n.content).slice(0, MAX_NOTE_CHARS)}`,
      ].filter(Boolean).join("\n")
    ).join("\n\n");

    const prompt = `Today: ${todayText}\n\nNOTES:\n${notebook}\n\n` +
      `QUESTION: ${question.slice(0, MAX_QUESTION_CHARS)}`;

    // 5. Ask Gemini.
    const apiKey = Deno.env.get("GEMINI_API_KEY");
    if (!apiKey) return reply(500, { error: "The AI key is not set up." });
    const model = Deno.env.get("GEMINI_MODEL") ?? DEFAULT_MODEL;

    const gemini = await fetch(
      `https://generativelanguage.googleapis.com/v1beta/models/${model}:generateContent`,
      {
        method: "POST",
        headers: { "Content-Type": "application/json", "x-goog-api-key": apiKey },
        body: JSON.stringify({
          systemInstruction: { parts: [{ text: rules }] },
          contents: [{ role: "user", parts: [{ text: prompt }] }],
        }),
      },
    );

    if (gemini.status === 429) {
      return reply(429, { error: "Too many AI requests. Try again in a minute." });
    }
    if (!gemini.ok) {
      console.error("Gemini error", gemini.status, await gemini.text());
      return reply(502, { error: "The AI service failed. Please try again." });
    }

    const data = await gemini.json();
    const text: string = (data.candidates?.[0]?.content?.parts ?? [])
      .map((part: { text?: string }) => part.text ?? "")
      .join("")
      .trim();

    // 6. Read Gemini's JSON. If it is not valid JSON, show the text with no sources.
    let answer = text;
    let sourceIds: string[] = [];
    try {
      const json = JSON.parse(text.slice(text.indexOf("{"), text.lastIndexOf("}") + 1));
      if (typeof json.answer === "string") answer = json.answer;
      if (Array.isArray(json.source_ids)) sourceIds = json.source_ids.map(String);
    } catch (_) {
      // keep the plain text
    }
    if (!answer) return reply(502, { error: "The AI returned an empty answer." });

    // 7. Only keep sources that are real notes of this user (no invented ids).
    const sources = notes
      .filter((n) => sourceIds.includes(n.id))
      .map(({ courses: _courses, ...note }) => note);

    return reply(200, { answer, sources });
  } catch (e) {
    console.error(e);
    return reply(500, { error: "Something went wrong. Please try again." });
  }
});
