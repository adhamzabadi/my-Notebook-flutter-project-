-- My Courses Notebook | Phase 2
-- Fresh Supabase project. Create the private note-attachments bucket in Storage.

BEGIN;

CREATE TABLE public.courses (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    created_at timestamptz NOT NULL DEFAULT now(),
    user_id uuid NOT NULL DEFAULT auth.uid() REFERENCES auth.users(id) ON DELETE CASCADE,
    name text NOT NULL,
    code text NOT NULL,
    instructor text NOT NULL,
    description text
);

CREATE TABLE public.notes (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    created_at timestamptz NOT NULL DEFAULT now(),
    course_id uuid NOT NULL REFERENCES public.courses(id) ON DELETE CASCADE,
    title text NOT NULL,
    content text NOT NULL,
    category text NOT NULL,
    event_date date,
    is_bookmarked boolean NOT NULL DEFAULT false,
    attachment_path text
);

ALTER TABLE public.courses ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.notes ENABLE ROW LEVEL SECURITY;

REVOKE ALL PRIVILEGES ON TABLE public.courses, public.notes
FROM PUBLIC, anon, authenticated, service_role;

GRANT SELECT, INSERT, UPDATE, DELETE ON TABLE public.courses, public.notes
TO authenticated;

CREATE POLICY courses_owner ON public.courses
FOR ALL TO authenticated
USING (user_id = (SELECT auth.uid()))
WITH CHECK (user_id = (SELECT auth.uid()));

CREATE POLICY notes_owner ON public.notes
FOR ALL TO authenticated
USING (
    EXISTS (
        SELECT 1 FROM public.courses c
        WHERE c.id = notes.course_id
          AND c.user_id = (SELECT auth.uid())
    )
)
WITH CHECK (
    EXISTS (
        SELECT 1 FROM public.courses c
        WHERE c.id = notes.course_id
          AND c.user_id = (SELECT auth.uid())
    )
);

CREATE POLICY "Upload own note images 10ed3rp_0" ON storage.objects
FOR INSERT TO authenticated
WITH CHECK (
    bucket_id = 'note-attachments'
    AND (storage.foldername(name))[1] = (SELECT auth.uid()::text)
);

CREATE POLICY "Read own note images 10ed3rp_0" ON storage.objects
FOR SELECT TO authenticated
USING (
    bucket_id = 'note-attachments'
    AND (storage.foldername(name))[1] = (SELECT auth.uid()::text)
    AND owner_id = (SELECT auth.uid()::text)
);

CREATE POLICY "Delete own note images 10ed3rp_0" ON storage.objects
FOR DELETE TO authenticated
USING (
    bucket_id = 'note-attachments'
    AND (storage.foldername(name))[1] = (SELECT auth.uid()::text)
    AND owner_id = (SELECT auth.uid()::text)
);

COMMIT;
