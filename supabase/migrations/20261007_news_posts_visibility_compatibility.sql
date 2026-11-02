-- Compatibility repair for deployments that created news_posts before visibility was added.
-- Safe to run repeatedly; existing visibility values are reconciled from is_visible.

BEGIN;

ALTER TABLE public.news_posts
  ADD COLUMN IF NOT EXISTS visibility TEXT;

UPDATE public.news_posts
SET visibility = CASE WHEN COALESCE(is_visible, TRUE) THEN 'public' ELSE 'private' END
WHERE visibility IS NULL
   OR visibility NOT IN ('public', 'private');

ALTER TABLE public.news_posts
  ALTER COLUMN visibility SET DEFAULT 'public';

ALTER TABLE public.news_posts
  DROP CONSTRAINT IF EXISTS news_posts_visibility_check;

ALTER TABLE public.news_posts
  ADD CONSTRAINT news_posts_visibility_check
  CHECK (visibility IN ('public', 'private'));

DROP POLICY IF EXISTS "Public read published news posts" ON public.news_posts;
CREATE POLICY "Public read published news posts"
  ON public.news_posts
  FOR SELECT
  TO anon, authenticated
  USING (COALESCE(is_visible, TRUE) = TRUE AND visibility = 'public');

COMMIT;
