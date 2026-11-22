-- Dynamic exam categories, recurring schedule rules, and rule-generated exam links.

CREATE TABLE IF NOT EXISTS public.exam_categories (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  slug varchar(50) UNIQUE NOT NULL,
  name varchar(120) NOT NULL,
  placement varchar(20) NOT NULL DEFAULT 'catalog' CHECK (placement IN ('home_hero', 'arena', 'catalog', 'hidden')),
  is_ranked boolean NOT NULL DEFAULT true,
  max_attempts smallint NOT NULL DEFAULT 1 CHECK (max_attempts BETWEEN 0 AND 100), -- 0 = unlimited
  sort_order int NOT NULL DEFAULT 100,
  is_active boolean NOT NULL DEFAULT true,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

INSERT INTO public.exam_categories (slug, name, placement, is_ranked, max_attempts, sort_order) VALUES
  ('daily_live', 'Daily Live Test', 'arena', true, 1, 10),
  ('model_test', 'Model Test', 'catalog', true, 1, 20),
  ('uni_exam', 'Past Papers', 'catalog', false, 0, 30),
  ('section_exam', 'Section Exam', 'catalog', false, 0, 40)
ON CONFLICT (slug) DO NOTHING;

CREATE TABLE IF NOT EXISTS public.exam_schedule_rules (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  name varchar(160) NOT NULL,
  category_slug varchar(50) NOT NULL REFERENCES public.exam_categories(slug) ON UPDATE CASCADE,
  target_university_id uuid REFERENCES public.universities(id) ON DELETE CASCADE,
  track varchar(50) NOT NULL DEFAULT 'private_uni',
  title_template varchar(200) NOT NULL,          -- supports {date} and {university}
  recurrence varchar(10) NOT NULL CHECK (recurrence IN ('daily', 'weekly')),
  days_of_week smallint[],                        -- 0=Sun..6=Sat, required for weekly
  window_start time NOT NULL,
  window_end time NOT NULL,
  timezone varchar(64) NOT NULL DEFAULT 'Asia/Dhaka',
  duration_minutes int NOT NULL CHECK (duration_minutes BETWEEN 1 AND 300),
  total_marks double precision NOT NULL CHECK (total_marks > 0 AND total_marks <= 2000),
  negative_mark double precision NOT NULL DEFAULT 0.25 CHECK (negative_mark >= 0 AND negative_mark <= 100),
  question_count smallint NOT NULL DEFAULT 20 CHECK (question_count BETWEEN 1 AND 200),
  section_quotas jsonb,                           -- optional [{subjectSlug,count,name?}]; sum must equal question_count
  generate_days_ahead smallint NOT NULL DEFAULT 7 CHECK (generate_days_ahead BETWEEN 1 AND 30),
  is_active boolean NOT NULL DEFAULT true,
  created_by_email text,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  CHECK (window_end > window_start),
  CHECK (recurrence <> 'weekly' OR (days_of_week IS NOT NULL AND cardinality(days_of_week) > 0))
);

CREATE INDEX IF NOT EXISTS idx_exam_schedule_rules_active
  ON public.exam_schedule_rules (is_active, category_slug, target_university_id);

ALTER TABLE public.exams
  ADD COLUMN IF NOT EXISTS schedule_rule_id uuid REFERENCES public.exam_schedule_rules(id) ON DELETE SET NULL;

ALTER TABLE public.exams
  ADD COLUMN IF NOT EXISTS occurrence_date date;

CREATE UNIQUE INDEX IF NOT EXISTS uq_exams_rule_occurrence
  ON public.exams(schedule_rule_id, occurrence_date)
  WHERE schedule_rule_id IS NOT NULL;

CREATE INDEX IF NOT EXISTS idx_exams_live_window
  ON public.exams(target_university_id, starts_at, ends_at)
  WHERE is_active = true AND is_draft = false;

-- Row-Level Security & least-privilege API grants
ALTER TABLE public.exam_categories ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.exam_schedule_rules ENABLE ROW LEVEL SECURITY;

REVOKE ALL ON public.exam_schedule_rules FROM PUBLIC;

DO $$
BEGIN
  IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'prep404_api_role') THEN
    GRANT SELECT, INSERT, UPDATE, DELETE ON public.exam_categories, public.exam_schedule_rules TO prep404_api_role;
  END IF;
  IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'anon') THEN
    REVOKE ALL ON public.exam_schedule_rules FROM anon;
    GRANT SELECT ON public.exam_categories TO anon;
  END IF;
  IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'authenticated') THEN
    REVOKE ALL ON public.exam_schedule_rules FROM authenticated;
    GRANT SELECT ON public.exam_categories TO authenticated;
  END IF;
END $$;

DROP POLICY IF EXISTS "Active exam categories are viewable by everyone" ON public.exam_categories;
CREATE POLICY "Active exam categories are viewable by everyone"
  ON public.exam_categories FOR SELECT
  USING (is_active = true);
