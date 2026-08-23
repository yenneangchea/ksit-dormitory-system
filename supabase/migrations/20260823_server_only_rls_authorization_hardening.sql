-- Server-only authorization hardening for the KSIT Dormitory public schema.
-- Review and apply to production only after confirming all browser data access uses the Express API.
BEGIN;

REVOKE ALL PRIVILEGES ON ALL TABLES IN SCHEMA public FROM anon, authenticated;
REVOKE ALL PRIVILEGES ON ALL SEQUENCES IN SCHEMA public FROM anon, authenticated;
ALTER DEFAULT PRIVILEGES IN SCHEMA public REVOKE ALL ON TABLES FROM anon, authenticated;
ALTER DEFAULT PRIVILEGES IN SCHEMA public REVOKE ALL ON SEQUENCES FROM anon, authenticated;

DO $$
DECLARE
  table_name text;
  policy_exists boolean;
BEGIN
  FOREACH table_name IN ARRAY ARRAY[
    'academic_major_audit_logs', 'academic_majors', 'academic_profiles', 'attendances',
    'buildings', 'maintenance_requests', 'news_posts', 'password_reset_requests',
    'phone_verification_codes', 'room_applications', 'room_assignments', 'rooms',
    'site_settings', 'student_bills', 'users', 'utility_bills'
  ]
  LOOP
    SELECT EXISTS (
      SELECT 1 FROM pg_policies
      WHERE schemaname = 'public' AND tablename = table_name
        AND policyname = 'ksit_service_role_server_access'
    ) INTO policy_exists;
    IF NOT policy_exists THEN
      EXECUTE format(
        'CREATE POLICY ksit_service_role_server_access ON public.%I FOR ALL TO service_role USING (true) WITH CHECK (true)',
        table_name
      );
    END IF;
  END LOOP;
END $$;

DO $$
BEGIN
  IF EXISTS (
    SELECT 1 FROM pg_proc p JOIN pg_namespace n ON n.oid = p.pronamespace
    WHERE n.nspname = 'public' AND p.proname = 'is_storage_staff' AND p.pronargs = 0
  ) THEN
    REVOKE EXECUTE ON FUNCTION public.is_storage_staff() FROM PUBLIC, anon, authenticated;
  END IF;
END $$;

ALTER FUNCTION public.update_room_occupancy() SET search_path = public, pg_temp;
COMMIT;
