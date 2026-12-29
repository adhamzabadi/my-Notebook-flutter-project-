# My Courses Notebook

A Flutter app where university students keep a personal notebook for each course:
lecture notes, important dates, announcements, resources and general notes.
Data is stored in Supabase, and an AI assistant (Google Gemini) can answer
questions about the notes and summarize or organize a note.

## Features

- Log in and log out with Supabase Auth (the session is kept between app starts)
- Add, edit and delete courses (name, code, instructor, description)
- Add, edit and delete notes, with 5 types: Lecture note, Important date,
  Announcement, Resource, General note
- Search notes, filter by type and show bookmarked notes only
- Important Dates page: dated notes from all courses, in date order
- AI Assistant: ask questions about one course or all courses, with links to the
  source notes
- AI Summarize / Organize a note: the result is shown for review, and the note
  only changes if the user presses "Replace note"

## Requirements

- Flutter SDK (Dart 3.13 or newer)
- A free [Supabase](https://supabase.com) project
- A free Gemini API key from [Google AI Studio](https://aistudio.google.com)

## Setup

### 1. Create the database

1. In your Supabase project, open **SQL Editor**.
2. Paste the contents of [`database.sql`](database.sql) and press **Run**.

This creates the `courses` and `notes` tables and turns on Row Level Security (RLS),
so every user can only read and change their own courses and notes.

The relationships are shown in [`ERD.png`](ERD.png): one user has many courses,
and one course has many notes. Deleting a course also deletes its notes.

### 2. Create user accounts

The app has no register page. Accounts are created in the dashboard:

1. Open **Authentication → Users → Add user → Create new user**.
2. Enter an email and a password (at least 6 characters).
3. Tick **Auto Confirm User**, so the account can log in right away.

Create at least two accounts to check that each user only sees their own data.

### 3. Connect the app to your Supabase project

1. In Supabase, open **Project Settings** and copy the **Project URL** and the
   **publishable key** (under the API settings).
2. Put them in [`lib/main.dart`](lib/main.dart), in `Supabase.initialize(url: ..., publishableKey: ...)`.

The publishable key is safe to have in the app: RLS decides what each user can access.
Never put the `service_role` / secret key in the app.

### 4. Set up the AI (Edge Functions)

The app never calls Gemini directly. It calls two Supabase Edge Functions, and they
call Gemini, so the Gemini key stays secret on Supabase:

```
Flutter app  →  Supabase Edge Function  →  Gemini  →  Flutter app
```

**Add the Gemini key as a secret**

1. Open **Edge Functions → Secrets**.
2. Add a secret named exactly `GEMINI_API_KEY`, with your Gemini key as the value.
3. Optional: add `GEMINI_MODEL` to use a different Gemini model. The default is
   `gemini-3.5-flash-lite`.

**Deploy the two functions**

For each function in the table, open **Edge Functions → Deploy a new function → Via Editor**,
use exactly the name shown, paste the code from the file, and press **Deploy**.

| Function name | Code | Used for |
|---|---|---|
| `summarize-note` | [`supabase/functions/summarize-note/index.ts`](supabase/functions/summarize-note/index.ts) | Summarize / Organize a note |
| `ask-notebook` | [`supabase/functions/ask-notebook/index.ts`](supabase/functions/ask-notebook/index.ts) | AI Assistant questions |

If you have the [Supabase CLI](https://supabase.com/docs/guides/cli), you can deploy them with
`supabase functions deploy summarize-note` and `supabase functions deploy ask-notebook` instead.

Both functions check the logged-in user and read notes as that user, so RLS still applies.
They send at most 50 notes (1000 characters each) to Gemini, to stay inside the free quota.

### 5. Run the app

```
flutter pub get
flutter run
```

Log in with one of the accounts from step 2.

## Troubleshooting

| Message in the app | Fix |
|---|---|
| "The AI key is not set up." | The secret must be named exactly `GEMINI_API_KEY` (step 4). Deploy the function again after adding it. |
| "Please log in again." or a 401 error | Log out and in again. If it still happens, turn off **Verify JWT** in the function's settings. The function checks the user itself. |
| "The AI service failed." | Open the function's **Logs** tab in Supabase to see Gemini's error. If the model name is no longer available, set `GEMINI_MODEL` to a current free model from Google AI Studio. |
| "Too many AI requests." | The free Gemini quota per minute was reached. Wait a minute and try again. |

## Project structure

```
lib/
  main.dart                    Starts Supabase and opens Login or My Courses
  forms.dart                   Shared helpers: note types, messages, delete dialog, validator
  ai_service.dart              Calls the two AI Edge Functions
  models/
    course.dart                Course class
    note.dart                  Note class
  pages/
    login_page.dart            Login
    courses_page.dart          My Courses (add, edit, delete, logout)
    add_course_page.dart       Add / Edit Course form
    course_details_page.dart   Notes of a course, with search and filters
    add_note_page.dart         Add / Edit Note form
    note_details_page.dart     Note details, bookmark, AI summarize / organize
    important_dates_page.dart  Important dates from all courses
    ai_assistant_page.dart     Ask your notebook
supabase/functions/            Code of the two Edge Functions
database.sql                   Tables and RLS policies
```

## Privacy

Use sample, non-sensitive notes when testing the AI: note content is sent to
Google's Gemini API to generate the answers.
