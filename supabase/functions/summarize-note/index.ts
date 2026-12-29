// Edge Function: summarize-note
// Flutter -> this function -> Gemini -> back to Flutter.
// The Gemini key is a Supabase secret, so it is never in the app.
//
// Request body:  { "note_id": "<uuid>", "mode": "summarize" | "organize" }
// Response:      { "result": "<text from Gemini>" }

import { createClient } from "npm:@supabase/supabase-js@2";

// Free Gemini model. Change it with the GEMINI_MODEL secret, no code change needed.
const DEFAULT_MODEL = "gemini-3.5-flash-lite";

// Keep requests small to stay inside the free quota.
const MAX_CHARS = 8000;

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

const instructions = {
  summarize:
    "Summarize the student's note below in a few short bullet points. " +
    "Use only the information in the note. Do not add facts, dates or " +
    "details that are not written in it. Reply in the same language as the note.",
  organize:
    "Rewrite the student's note below so it is clear and well organized, " +
    "using short headings and bullet points. Keep every piece of information, " +
    "and do not add anything that is not in the note. Reply in the same " +
    "language as the note. Use plain text, not Markdown symbols like ** or #.",
};

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: corsHeaders });

  try {
    // 1. Who is asking? The Flutter app sends the logged-in user's token.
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

    // 2. What to do?
    const { note_id, mode } = await req.json();
    if (typeof note_id !== "string" || !(mode in instructions)) {
      return reply(400, { error: "Invalid request." });
    }

    // 3. Read the note AS THIS USER, so RLS only allows their own notes.
    const { data: note } = await supabase
      .from("notes")
      .select("title, content")
      .eq("id", note_id)
      .maybeSingle();
    if (!note) return reply(404, { error: "Note not found." });

    // 4. Ask Gemini.
    const apiKey = Deno.env.get("GEMINI_API_KEY");
    if (!apiKey) return reply(500, { error: "The AI key is not set up." });
    const model = Deno.env.get("GEMINI_MODEL") ?? DEFAULT_MODEL;
    const noteText = `Title: ${note.title}\n\n${note.content}`.slice(0, MAX_CHARS);

    const gemini = await fetch(
      `https://generativelanguage.googleapis.com/v1beta/models/${model}:generateContent`,
      {
        method: "POST",
        headers: { "Content-Type": "application/json", "x-goog-api-key": apiKey },
        body: JSON.stringify({
          systemInstruction: {
            parts: [{ text: instructions[mode as keyof typeof instructions] }],
          },
          contents: [{ role: "user", parts: [{ text: noteText }] }],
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

    // 5. Send the text back to Flutter.
    const data = await gemini.json();
    const result = (data.candidates?.[0]?.content?.parts ?? [])
      .map((part: { text?: string }) => part.text ?? "")
      .join("")
      .trim();
    if (!result) return reply(502, { error: "The AI returned an empty answer." });

    return reply(200, { result });
  } catch (e) {
    console.error(e);
    return reply(500, { error: "Something went wrong. Please try again." });
  }
});
